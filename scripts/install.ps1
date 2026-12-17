<#
.SYNOPSIS
  Install the live agent rules from committed main and point every agent tool at them.
.DESCRIPTION
  Reads AGENTS.md, rules/*.md, and the helper scripts from a git ref (default main) of this
  repository, never from the working tree, so branch checkouts and unmerged edits never go live.
  Writes:
    <home>\.agents\                                      AGENTS.md, Test-ShellSyntax.ps1, install.ps1, thorn_report.py, INSTALLED
    <home>\.claude\CLAUDE.md                             user-level @imports of the lean core and workspace rules (Claude Code)
    <home>\.codex\AGENTS.md                              generated copy of core + workspace rules (Codex has no imports)
    <home>\.gemini\GEMINI.md                             lean core only (Antigravity loads workspace rules cumulatively)
    <home>\.gemini\config\rules\ai-agent-guides-*.md     situational modules (trigger: model_decision or manual)
    <home>\.cursor\rules\ai-agent-guides.mdc             lean core (alwaysApply: true)
    <home>\.cursor\rules\ai-agent-guides-workspace.mdc   workspace rules (alwaysApply: false + description, if workspace file exists)
    <home>\.cursor\rules\ai-agent-guides-*.mdc           situational modules (alwaysApply: false)
  and points the Claude Code PreToolUse and Cursor beforeShellExecution hooks at the installed
  checker. A tool whose folder does not exist is skipped. Changed files are backed up once a day
  as <file>.bak-yyyyMMdd.
.EXAMPLE
  .\scripts\install.ps1 -WhatIf
.EXAMPLE
  .\scripts\install.ps1 -Verify
.EXAMPLE
  .\scripts\install.ps1 -GitHook -DailyTask -WeeklyReport
.NOTES
  Exit codes: 0 = installed or verified, 1 = drift found (-Verify), 3 = error.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Repo,
    [string]$Ref = 'main',
    [string]$HomeDir = $env:USERPROFILE,
    [string]$Workspace,
    [switch]$Verify,
    [switch]$Quiet,
    [switch]$GitHook,
    [switch]$DailyTask,
    [switch]$WeeklyReport,
    [switch]$CursorWorkspaceAlwaysApply
)
$ErrorActionPreference = 'Stop'
$Utf8NoBom = New-Object Text.UTF8Encoding($false)
$script:Drift = New-Object System.Collections.Generic.List[string]
$script:Changed = 0
$HookMarker = 'ai_agent_guides: re-install the live agent rules'

function Invoke-GitText([string[]]$GitArgs) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = 'git'
    $psi.Arguments = ($GitArgs | ForEach-Object { if ($_ -match '[\s"]') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $Utf8NoBom
    $p = [Diagnostics.Process]::Start($psi)
    $errTask = $p.StandardError.ReadToEndAsync()
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    if ($p.ExitCode -ne 0) { throw "git $($psi.Arguments) failed: $($errTask.Result.Trim())" }
    return $out
}

function Resolve-RepoRoot {
    $start = $Repo
    if (-not $start) {
        $parent = Split-Path -Parent $PSScriptRoot
        if (Test-Path -LiteralPath (Join-Path $parent '.git')) { $start = $parent }
    }
    if (-not $start) {
        $stamp = Join-Path $PSScriptRoot 'INSTALLED'
        if (Test-Path -LiteralPath $stamp) {
            $line = Get-Content -LiteralPath $stamp | Where-Object { $_ -like 'repo=*' } | Select-Object -First 1
            if ($line) { $start = $line.Substring(5) }
        }
    }
    if (-not $start) { throw 'Cannot find the ai_agent_guides repository; pass -Repo.' }
    # The main checkout, even when run from a linked worktree, so tasks and stamps never name a worktree.
    $common = (Invoke-GitText @('-C', $start, 'rev-parse', '--path-format=absolute', '--git-common-dir')).Trim()
    return (Split-Path -Parent ($common -replace '/', '\'))
}

function Get-RefText([string]$Path, [bool]$Optional = $false) {
    try { return (Invoke-GitText @('-C', $RepoRoot, 'show', "${Ref}:$Path")) }
    catch { if ($Optional) { return $null } else { throw } }
}

function Format-YamlScalar([string]$Value) {
    if ($Value -match '[:#\[\]{}&*!|>\x27"%@`]' -or $Value -match '^\s|\s$') {
        return '"' + ($Value -replace '\\', '\\' -replace '"', '\"') + '"'
    }
    return $Value
}

function Get-RuleModules {
    try { $listing = Invoke-GitText @('-C', $RepoRoot, 'ls-tree', '--name-only', "${Ref}:rules") }
    catch { return @() }
    $names = @($listing -split "`r?`n" | Where-Object { $_ -like '*.md' } | Sort-Object)
    $result = New-Object System.Collections.Generic.List[object]
    foreach ($file in $names) {
        $raw = (Get-RefText "rules/$file") -replace "`r`n", "`n"
        $fm = [regex]::Match($raw, '(?s)\A---\n(.*?)\n---\n?(.*)\z')
        if (-not $fm.Success) { throw "rules/${file}: missing YAML frontmatter" }
        $meta = New-Object 'System.Collections.Generic.Dictionary[string,string]'
        foreach ($line in ($fm.Groups[1].Value -split "`n")) {
            if (-not $line.Trim()) { continue }
            $kv = [regex]::Match($line, '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(.*)$')
            if (-not $kv.Success) { throw "rules/${file}: invalid frontmatter line '$line'" }
            $val = $kv.Groups[2].Value.Trim()
            if (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'"))) {
                if ($val.Length -ge 2) { $val = $val.Substring(1, $val.Length - 2) }
            }
            $meta[$kv.Groups[1].Value] = $val
        }
        $trigger = if ($meta.ContainsKey('trigger')) { $meta['trigger'] } else { '' }
        if ($trigger -cnotin @('model_decision', 'manual')) {
            throw "rules/${file}: trigger must be exact snake_case 'model_decision' or 'manual' (got '$trigger')"
        }
        $desc = if ($meta.ContainsKey('description')) { $meta['description'] } else { '' }
        if (-not $desc) { throw "rules/${file}: frontmatter missing 'description'" }
        $body = $fm.Groups[2].Value.Trim()
        if (-not $body) { throw "rules/${file}: body is empty" }
        $result.Add([pscustomobject]@{
            File        = $file
            Stem        = [IO.Path]::GetFileNameWithoutExtension($file)
            Trigger     = $trigger
            Description = $desc
            Body        = $body
        })
    }
    return $result
}

function Get-LinkTarget([string]$Path) {
    # A symlink here would make every write land in the file it points to (once, a repo's working tree).
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return [string](@($item.Target) -join ',') }
    return $null
}

function Write-Target([string]$Path, [string]$Content, [string]$Label) {
    $link = Get-LinkTarget $Path
    $current = if (Test-Path -LiteralPath $Path) { [IO.File]::ReadAllText($Path) } else { $null }
    if ($current -ceq $Content -and $null -eq $link) {
        if (-not $Quiet) { Write-Output "ok      $Label" }
        return
    }
    if ($Verify) {
        if ($null -ne $link) { $script:Drift.Add("$Label is a link to $link, not a generated copy ($Path)") }
        else { $script:Drift.Add("$Label differs from $Ref ($Path)") }
        return
    }
    if ($PSCmdlet.ShouldProcess($Path, "write $Label")) {
        $dir = Split-Path -Parent $Path
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        if ($null -ne $current) {
            $bak = "$Path.bak-$(Get-Date -Format yyyyMMdd)"
            if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $Path -Destination $bak }
        }
        if ($null -ne $link) {
            [IO.File]::Delete($Path)  # removes the link itself; the file it points to is untouched
            Write-Output "unlinked $Label (was a link to $link)"
        }
        [IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
        $script:Changed++
        Write-Output "wrote   $Label -> $Path"
    }
}

function Get-HookedSettings([string]$Text, [string]$Command, [string]$Kind) {
    # Repoint an existing Test-ShellSyntax hook in place (keeps the file's formatting); add one if absent.
    $rx = '(?<=-File \\")[^"]*?Test-ShellSyntax\.ps1'
    if ($Text -match $rx) { return [regex]::Replace($Text, $rx, $CheckerJsonPath) }
    $o = if ($Text.Trim()) { $Text | ConvertFrom-Json } else { New-Object psobject }
    if (-not $o.PSObject.Properties['hooks']) { $o | Add-Member -NotePropertyName hooks -NotePropertyValue (New-Object psobject) }
    if ($Kind -eq 'claude') {
        if (-not $o.hooks.PSObject.Properties['PreToolUse']) { $o.hooks | Add-Member -NotePropertyName PreToolUse -NotePropertyValue @() }
        $entry = [pscustomobject]@{ matcher = 'Bash|PowerShell'; hooks = @([pscustomobject]@{ type = 'command'; command = $Command; timeout = 10 }) }
        $o.hooks.PreToolUse = @($o.hooks.PreToolUse) + $entry
    } else {
        if (-not $o.PSObject.Properties['version']) { $o | Add-Member -NotePropertyName version -NotePropertyValue 1 }
        if (-not $o.hooks.PSObject.Properties['beforeShellExecution']) { $o.hooks | Add-Member -NotePropertyName beforeShellExecution -NotePropertyValue @() }
        $o.hooks.beforeShellExecution = @($o.hooks.beforeShellExecution) + [pscustomobject]@{ command = $Command }
    }
    return (($o | ConvertTo-Json -Depth 32) + "`n")
}

function Set-GitHook([string]$Name) {
    $hooksDir = Join-Path $RepoRoot '.git\hooks'
    $path = Join-Path $hooksDir $Name
    $body = "#!/bin/sh`n# $HookMarker when main moves (written by scripts/install.ps1).`n" +
        "[ `"`$(git rev-parse --abbrev-ref HEAD)`" = `"main`" ] || exit 0`n" +
        "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"`$(git rev-parse --show-toplevel)/scripts/install.ps1`" -Quiet ||" +
        " echo `"ai_agent_guides: rules install failed; run scripts/install.ps1 -Verify`" >&2`nexit 0`n"
    if ((Test-Path -LiteralPath $path) -and -not ([IO.File]::ReadAllText($path).Contains($HookMarker))) {
        Write-Warning "$path exists and is not ours; left unchanged."
        return
    }
    Write-Target $path $body "git $Name hook"
}

function Set-AgentTask([string]$Name, $Trigger, [string]$Exe, [string]$Arguments) {
    $existing = Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue
    $want = "$Exe $Arguments"
    $have = if ($existing) { ($existing.Actions | Select-Object -First 1 | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) } else { $null }
    if ($have -ceq $want) {
        if (-not $Quiet) { Write-Output "ok      task $Name" }
        return
    }
    if ($Verify) { $script:Drift.Add("scheduled task '$Name' missing or different"); return }
    if ($PSCmdlet.ShouldProcess($Name, 'register scheduled task')) {
        $action = New-ScheduledTaskAction -Execute $Exe -Argument $Arguments
        $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
        Register-ScheduledTask -TaskName $Name -Action $action -Trigger $Trigger -Settings $settings -Description 'ai_agent_guides scripts/install.ps1' -Force | Out-Null
        $script:Changed++
        Write-Output "task    $Name"
    }
}

try {
    $RepoRoot = Resolve-RepoRoot
    if (-not $Workspace) { $Workspace = Join-Path $HomeDir 'Desktop\Projects\AGENTS.md' }
    $sha = (Invoke-GitText @('-C', $RepoRoot, 'rev-parse', $Ref)).Trim()
    $version = (Get-RefText 'VERSION').Trim()
    $global = (Get-RefText 'AGENTS.md') -replace "`r`n", "`n"
    $modules = @(Get-RuleModules)
    $checker = Get-RefText 'scripts/Test-ShellSyntax.ps1'
    $installer = Get-RefText 'scripts/install.ps1' $true
    $report = Get-RefText 'scripts/thorn_report.py' $true
    $ws = $null
    if (Test-Path -LiteralPath $Workspace) {
        $ws = ([IO.File]::ReadAllText($Workspace) -replace "`r`n", "`n").Trim()
    }

    $agents = Join-Path $HomeDir '.agents'
    $globalPath = Join-Path $agents 'AGENTS.md'
    $checkerPath = Join-Path $agents 'Test-ShellSyntax.ps1'
    $CheckerJsonPath = $checkerPath -replace '\\', '/'
    $short = $sha.Substring(0, 7)

    Write-Target $globalPath $global 'global rules'
    Write-Target $checkerPath $checker 'shell checker'
    if ($installer) { Write-Target (Join-Path $agents 'install.ps1') $installer 'installer copy' }
    if ($report) { Write-Target (Join-Path $agents 'thorn_report.py') $report 'thorn report' }
    $stamp = "repo=$RepoRoot`nref=$Ref`nsha=$sha`nversion=$version`nworkspace=$(if ($ws) { $Workspace } else { 'none' })`n"
    Write-Target (Join-Path $agents 'INSTALLED') $stamp 'install stamp'

    $coreHeader = "<!-- Generated by ai_agent_guides scripts/install.ps1 from $Ref@$short (v$version). Do not edit here: change the repo's AGENTS.md, then re-run install. -->"
    $core = $coreHeader + "`n`n" + $global.Trim() + "`n"
    # Combined copy for tools without cumulative workspace loading or @imports (e.g. Codex).
    $bundleHeader = "<!-- Generated by ai_agent_guides scripts/install.ps1 from $Ref@$short (v$version). Do not edit here: change the repo's AGENTS.md or $Workspace, then re-run install. -->"
    $bundle = $bundleHeader + "`n`n" + $global.Trim() + "`n"
    if ($ws) { $bundle += "`n" + $ws + "`n" }

    if (Test-Path -LiteralPath (Join-Path $HomeDir '.claude')) {
        $imports = "@$($globalPath -replace '\\', '/')"
        if ($ws) { $imports += "`n@$($Workspace -replace '\\', '/')" }
        $claudeMd = "# Global agent rules`n`nGenerated by ai_agent_guides scripts/install.ps1; do not edit.`n`n$imports`n"
        Write-Target (Join-Path $HomeDir '.claude\CLAUDE.md') $claudeMd 'Claude CLAUDE.md'
        $settings = Join-Path $HomeDir '.claude\settings.json'
        $text = if (Test-Path -LiteralPath $settings) { [IO.File]::ReadAllText($settings) } else { '' }
        $cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$CheckerJsonPath`" -Hook"
        Write-Target $settings (Get-HookedSettings $text $cmd 'claude') 'Claude shell hook'
    }
    if (Test-Path -LiteralPath (Join-Path $HomeDir '.codex')) {
        Write-Target (Join-Path $HomeDir '.codex\AGENTS.md') $bundle 'Codex AGENTS.md'
    }
    if (Test-Path -LiteralPath (Join-Path $HomeDir '.gemini')) {
        # Core only: Antigravity's cumulative loader reads workspace AGENTS.md natively.
        Write-Target (Join-Path $HomeDir '.gemini\GEMINI.md') $core 'Gemini GEMINI.md'
        foreach ($m in $modules) {
            $modHeader = "<!-- Generated by ai_agent_guides scripts/install.ps1 from $Ref@$short (v$version). Do not edit here: change the repo's rules/$($m.File), then re-run install. -->"
            $descYaml = Format-YamlScalar $m.Description
            $agy = "---`ntrigger: $($m.Trigger)`ndescription: $descYaml`n---`n`n$modHeader`n`n$($m.Body)`n"
            Write-Target (Join-Path $HomeDir ".gemini\config\rules\ai-agent-guides-$($m.Stem).md") $agy "Antigravity rule $($m.Stem)"
        }
    }
    if (Test-Path -LiteralPath (Join-Path $HomeDir '.cursor')) {
        $mdc = "---`ndescription: Global agent rules from ai_agent_guides (core)`nalwaysApply: true`n---`n`n$core"
        Write-Target (Join-Path $HomeDir '.cursor\rules\ai-agent-guides.mdc') $mdc 'Cursor core rule'
        if ($ws) {
            $wsHeader = "<!-- Generated by ai_agent_guides scripts/install.ps1 from $Ref@$short (v$version). Do not edit here: change $Workspace, then re-run install. -->"
            $wsAlways = if ($CursorWorkspaceAlwaysApply) { 'true' } else { 'false' }
            $wsDesc = Format-YamlScalar 'Machine-local workspace rules: admin commands, sync/mirror and worktree paths, local SDK/tool paths, blocker alerts, and startup scripts.'
            $wsMdc = "---`ndescription: $wsDesc`nalwaysApply: $wsAlways`n---`n`n$wsHeader`n`n$ws`n"
            Write-Target (Join-Path $HomeDir '.cursor\rules\ai-agent-guides-workspace.mdc') $wsMdc 'Cursor workspace rule'
        }
        foreach ($m in $modules) {
            $modHeader = "<!-- Generated by ai_agent_guides scripts/install.ps1 from $Ref@$short (v$version). Do not edit here: change the repo's rules/$($m.File), then re-run install. -->"
            if ($m.Trigger -ceq 'model_decision') {
                $descYaml = Format-YamlScalar $m.Description
                $modMdc = "---`ndescription: $descYaml`nalwaysApply: false`n---`n`n$modHeader`n`n$($m.Body)`n"
            } else {
                # Apply Manually in Cursor: omit description so it stays out of the always-on index.
                $modMdc = "---`nalwaysApply: false`n---`n`n$modHeader`n`n$($m.Body)`n"
            }
            Write-Target (Join-Path $HomeDir ".cursor\rules\ai-agent-guides-$($m.Stem).mdc") $modMdc "Cursor rule $($m.Stem)"
        }
        $hooks = Join-Path $HomeDir '.cursor\hooks.json'
        $text = if (Test-Path -LiteralPath $hooks) { [IO.File]::ReadAllText($hooks) } else { '' }
        $cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$CheckerJsonPath`" -CursorHook"
        Write-Target $hooks (Get-HookedSettings $text $cmd 'cursor') 'Cursor shell hook'
    }
    # Grok CLI (~/.grok/) is intentionally not managed here; if added later, install only $core
    # (never rules/*.md into ~/.grok/ or .grok/rules/), because Grok TUI strips frontmatter and
    # loads every .md file in full on every session.

    if ($GitHook) { Set-GitHook 'post-merge'; Set-GitHook 'post-commit' }
    $installedInstaller = Join-Path $agents 'install.ps1'
    if ($DailyTask) {
        $args1 = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$installedInstaller`" -Repo `"$RepoRoot`" -Quiet"
        Set-AgentTask 'ai_agent_guides rules install' (New-ScheduledTaskTrigger -Daily -At '05:43') 'powershell.exe' $args1
    }
    if ($WeeklyReport) {
        $py = (Get-Command python -ErrorAction Stop).Source
        $pyw = Join-Path (Split-Path -Parent $py) 'pythonw.exe'
        if (Test-Path -LiteralPath $pyw) { $py = $pyw }
        $args2 = "`"$(Join-Path $agents 'thorn_report.py')`" --out `"$(Join-Path $agents 'reports')`""
        Set-AgentTask 'ai_agent_guides thorn report' (New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday -At '06:07') $py $args2
    }

    # Merged on GitHub but not pulled here: say so; installing from a stale main is not drift.
    try {
        $behind = (Invoke-GitText @('-C', $RepoRoot, 'rev-list', '--count', "$Ref..origin/$Ref")).Trim()
        if ($behind -ne '0') { Write-Output "note    origin/$Ref is $behind commit(s) ahead of $Ref; pull to install them." }
    } catch { }

    if ($Verify) {
        if ($script:Drift.Count -gt 0) {
            Write-Output "DRIFT: installed rules do not match $Ref@$short (v$version):"
            $script:Drift | ForEach-Object { Write-Output "  - $_" }
            Write-Output 'Fix: run scripts/install.ps1'
            exit 1
        }
        Write-Output "OK: installed rules match $Ref@$short (v$version)"
        exit 0
    }
    if (-not $Quiet -or $script:Changed -gt 0) { Write-Output "Installed $Ref@$short (v$version); $($script:Changed) change(s)." }
    exit 0
} catch {
    Write-Error $_.Exception.Message
    exit 3
}
