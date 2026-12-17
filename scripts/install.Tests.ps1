# Tests for install.ps1 against a throwaway home folder and a temp clone. Run under Windows PowerShell 5.1.
$ErrorActionPreference = 'Stop'
$installer = Join-Path $PSScriptRoot 'install.ps1'
$repo = Split-Path -Parent $PSScriptRoot
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$utf8 = New-Object Text.UTF8Encoding($false)
$root = Join-Path ([IO.Path]::GetTempPath()) ('install-tests-' + [guid]::NewGuid().ToString('N'))
$script:failed = 0

function Assert-True([bool]$Cond, [string]$Label, [string]$Detail = '') {
    if ($Cond) { Write-Output "ok   $Label" } else { $script:failed++; Write-Output "FAIL $Label $Detail" }
}

function Invoke-Install([string[]]$Extra) {
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File $installer -Repo $clone -Ref HEAD -HomeDir $homeDir -Workspace $ws @Extra 2>&1 | Out-String
    return @{ Code = $LASTEXITCODE; Out = $out }
}

function Read-Text([string]$Path) { if (Test-Path -LiteralPath $Path) { [IO.File]::ReadAllText($Path) } else { '' } }

try {
    New-Item -ItemType Directory -Path $root | Out-Null
    $clone = Join-Path $root 'clone'
    # No 2>&1: under 5.1 with Stop, any stderr line (the detached-HEAD note in PR checkouts) throws.
    & git -c advice.detachedHead=false clone --quiet $repo $clone | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "git clone failed ($LASTEXITCODE)" }
    $committed = (& git -C $clone show HEAD:AGENTS.md | Out-String)
    $committedRules = @((& git -C $clone ls-tree --name-only HEAD:rules) | Where-Object { $_ -like '*.md' } | Sort-Object)
    # Uncommitted edits and untracked modules in the source tree must never be installed.
    [IO.File]::AppendAllText((Join-Path $clone 'AGENTS.md'), "`nUNCOMMITTED-EDIT-MARKER`n", $utf8)
    [IO.File]::AppendAllText((Join-Path $clone 'rules\windows-shell.md'), "`nUNCOMMITTED-MODULE-MARKER`n", $utf8)
    [IO.File]::WriteAllText((Join-Path $clone 'rules\uncommitted-extra.md'), "---`ntrigger: model_decision`ndescription: Extra`n---`n`nBody`n", $utf8)

    $homeDir = Join-Path $root 'home'
    foreach ($d in '.claude', '.codex', '.gemini', '.cursor', '.grok') { New-Item -ItemType Directory -Force -Path (Join-Path $homeDir $d) | Out-Null }
    $oldHook = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"C:/old/ai_agent_guides/scripts/Test-ShellSyntax.ps1\" -Hook'
    $settingsText = "{`n  `"keepMe`": 42,`n  `"hooks`": {`n    `"PreToolUse`": [`n      { `"matcher`": `"Bash|PowerShell`", `"hooks`": [ { `"type`": `"command`", `"command`": `"$oldHook`" } ] }`n    ]`n  }`n}`n"
    [IO.File]::WriteAllText((Join-Path $homeDir '.claude\settings.json'), $settingsText, $utf8)
    $oldCursor = 'powershell.exe -NoProfile -File \"C:\\old\\scripts\\Test-ShellSyntax.ps1\" -CursorHook'
    [IO.File]::WriteAllText((Join-Path $homeDir '.cursor\hooks.json'), "{ `"version`": 1, `"hooks`": { `"beforeShellExecution`": [ { `"command`": `"$oldCursor`" } ] } }`n", $utf8)
    $ws = Join-Path $root 'workspace\AGENTS.md'
    New-Item -ItemType Directory -Force -Path (Split-Path $ws) | Out-Null
    [IO.File]::WriteAllText($ws, "# Workspace Rules (test)`r`n`r`nWORKSPACE-MARKER line.`r`n", $utf8)

    # WhatIf writes nothing.
    $r = Invoke-Install @('-WhatIf')
    Assert-True (-not (Test-Path (Join-Path $homeDir '.agents'))) 'WhatIf writes nothing (.agents)' $r.Out
    Assert-True (-not (Test-Path (Join-Path $homeDir '.gemini\config\rules'))) 'WhatIf writes nothing (Antigravity rules)' $r.Out
    Assert-True (-not (Test-Path (Join-Path $homeDir '.cursor\rules'))) 'WhatIf writes nothing (Cursor rules)' $r.Out

    $r = Invoke-Install @()
    Assert-True ($r.Code -eq 0) 'install exits 0' $r.Out
    $agents = Join-Path $homeDir '.agents'
    $installedGlobal = Read-Text (Join-Path $agents 'AGENTS.md')
    Assert-True ($installedGlobal.Trim() -eq ($committed -replace "`r`n", "`n").Trim()) 'global rules come from the ref'
    Assert-True (-not $installedGlobal.Contains('UNCOMMITTED-EDIT-MARKER')) 'working-tree edits are not installed'
    Assert-True (Test-Path (Join-Path $agents 'Test-ShellSyntax.ps1')) 'checker installed'
    $sha = (& git -C $clone rev-parse HEAD | Out-String).Trim()
    Assert-True ((Read-Text (Join-Path $agents 'INSTALLED')).Contains("sha=$sha")) 'stamp records the sha'

    # Claude Code: imports lean core + workspace, hook repointed.
    $agentsFwd = $agents -replace '\\', '/'
    $claudeMd = Read-Text (Join-Path $homeDir '.claude\CLAUDE.md')
    Assert-True ($claudeMd.Contains("@$agentsFwd/AGENTS.md") -and $claudeMd.Contains("@$($ws -replace '\\', '/')")) 'CLAUDE.md imports global and workspace'
    $settings = Read-Text (Join-Path $homeDir '.claude\settings.json')
    Assert-True ($settings.Contains("$agentsFwd/Test-ShellSyntax.ps1") -and -not $settings.Contains('C:/old/')) 'Claude hook repointed'
    Assert-True ($settings.Contains('"keepMe": 42')) 'settings.json otherwise unchanged'
    $null = $settings | ConvertFrom-Json

    # Codex: keeps global + workspace bundle.
    $h1 = ($committed -split "`n" | Where-Object { $_ -like '# *' } | Select-Object -First 1).Trim()
    $codex = Read-Text (Join-Path $homeDir '.codex\AGENTS.md')
    Assert-True ($codex.Contains($h1) -and $codex.Contains('WORKSPACE-MARKER') -and -not $codex.Contains("`r")) '.codex\AGENTS.md has global + workspace, LF'

    # Antigravity: slim GEMINI.md (no workspace duplication) + ~/.gemini/config/rules/ai-agent-guides-*.md.
    $gemini = Read-Text (Join-Path $homeDir '.gemini\GEMINI.md')
    Assert-True ($gemini.Contains($h1) -and -not $gemini.Contains('WORKSPACE-MARKER') -and -not $gemini.Contains("`r")) '.gemini\GEMINI.md has core only (no workspace), LF'
    Assert-True (-not $gemini.Contains('PowerShell 5.1 is the default')) '.gemini\GEMINI.md omits Windows shell prose'
    $agyDir = Join-Path $homeDir '.gemini\config\rules'
    $agyFiles = @(Get-ChildItem -LiteralPath $agyDir -Filter '*.md' | Select-Object -ExpandProperty Name | Sort-Object)
    Assert-True ($agyFiles.Count -eq $committedRules.Count) "Antigravity installs exact committed module count ($($committedRules.Count))" ($agyFiles -join ', ')
    Assert-True (-not (Test-Path (Join-Path $agyDir 'ai-agent-guides-uncommitted-extra.md'))) 'Antigravity skips untracked working-tree module'
    foreach ($stem in 'windows-shell', 'git-workflow', 'multi-session') {
        $p = Join-Path $agyDir "ai-agent-guides-$stem.md"
        $t = Read-Text $p
        Assert-True ($t -cmatch "\A---\ntrigger: model_decision\ndescription: \S[^\n]*\n---") "Antigravity $stem has snake_case trigger: model_decision + description" $t
        Assert-True (-not $t.Contains("`r") -and -not $t.Contains('UNCOMMITTED-MODULE-MARKER')) "Antigravity $stem is LF and from ref"
    }
    $agyManual = Read-Text (Join-Path $agyDir 'ai-agent-guides-wrap-up-full.md')
    Assert-True ($agyManual -cmatch "\A---\ntrigger: manual\ndescription: \S[^\n]*\n---") 'Antigravity wrap-up-full has trigger: manual' $agyManual

    # Cursor: slim core alwaysApply: true + split module .mdc files + shell hook intact.
    $cursorDir = Join-Path $homeDir '.cursor\rules'
    $cursorCore = Read-Text (Join-Path $cursorDir 'ai-agent-guides.mdc')
    Assert-True ($cursorCore -cmatch "\A---\ndescription: \S[^\n]*\nalwaysApply: true\n---") 'Cursor core has alwaysApply: true' $cursorCore
    Assert-True ($cursorCore.Contains($h1) -and -not $cursorCore.Contains('WORKSPACE-MARKER') -and -not $cursorCore.Contains("`r")) 'Cursor core has lean core only (no workspace), LF'
    $cursorFiles = @(Get-ChildItem -LiteralPath $cursorDir -Filter '*.mdc' | Select-Object -ExpandProperty Name | Sort-Object)
    Assert-True ($cursorFiles.Count -eq ($committedRules.Count + 2)) "Cursor installs core + workspace + exact module count ($($committedRules.Count + 2))" ($cursorFiles -join ', ')
    $cursorWs = Read-Text (Join-Path $cursorDir 'ai-agent-guides-workspace.mdc')
    Assert-True ($cursorWs -cmatch "\A---\ndescription: \S[^\n]*\nalwaysApply: false\n---") 'Cursor workspace rule has description + alwaysApply: false' $cursorWs
    Assert-True ($cursorWs.Contains('WORKSPACE-MARKER') -and -not $cursorWs.Contains("`r")) 'Cursor workspace rule has workspace content, LF'
    foreach ($stem in 'windows-shell', 'git-workflow', 'multi-session') {
        $t = Read-Text (Join-Path $cursorDir "ai-agent-guides-$stem.mdc")
        Assert-True ($t -cmatch "\A---\ndescription: \S[^\n]*\nalwaysApply: false\n---") "Cursor $stem has description + alwaysApply: false" $t
        Assert-True (-not $t.Contains("`r") -and -not $t.Contains('UNCOMMITTED-MODULE-MARKER')) "Cursor $stem is LF and from ref"
    }
    $cursorManual = Read-Text (Join-Path $cursorDir 'ai-agent-guides-wrap-up-full.mdc')
    Assert-True ($cursorManual -cmatch "\A---\nalwaysApply: false\n---") 'Cursor wrap-up-full is Apply Manually (no description)' $cursorManual
    $cursorHooks = Read-Text (Join-Path $homeDir '.cursor\hooks.json')
    Assert-True ($cursorHooks.Contains("$agentsFwd/Test-ShellSyntax.ps1") -and $cursorHooks.Contains('-CursorHook')) 'Cursor hook repointed'

    # Grok CLI: never dump on-demand module .md files into ~/.grok/ or ~/.grok/rules/.
    $grokFiles = @(Get-ChildItem -LiteralPath (Join-Path $homeDir '.grok') -Recurse -File -ErrorAction SilentlyContinue)
    Assert-True ($grokFiles.Count -eq 0) 'Grok folder receives no dumped module files' ($grokFiles.FullName -join ', ')

    $r = Invoke-Install @('-Verify')
    Assert-True ($r.Code -eq 0 -and $r.Out.Contains('OK:')) 'Verify passes after install' $r.Out
    $r = Invoke-Install @()
    Assert-True ($r.Code -eq 0 -and $r.Out.Contains('0 change(s)')) 'second install is a no-op' $r.Out

    # Optional override: -CursorWorkspaceAlwaysApply sets alwaysApply: true on the workspace rule.
    $r = Invoke-Install @('-CursorWorkspaceAlwaysApply')
    $cursorWsAlways = Read-Text (Join-Path $cursorDir 'ai-agent-guides-workspace.mdc')
    Assert-True ($r.Code -eq 0 -and $cursorWsAlways -cmatch "\A---\ndescription: \S[^\n]*\nalwaysApply: true\n---") 'CursorWorkspaceAlwaysApply sets alwaysApply: true' $r.Out
    $r = Invoke-Install @()
    Assert-True ($r.Code -eq 0 -and (Read-Text (Join-Path $cursorDir 'ai-agent-guides-workspace.mdc')) -cmatch "alwaysApply: false") 'default install restores workspace alwaysApply: false' $r.Out

    [IO.File]::WriteAllText((Join-Path $homeDir '.codex\AGENTS.md'), 'hand edit', $utf8)
    [IO.File]::WriteAllText((Join-Path $agyDir 'ai-agent-guides-windows-shell.md'), 'hand edit', $utf8)
    $r = Invoke-Install @('-Verify')
    Assert-True ($r.Code -eq 1 -and $r.Out.Contains('Codex AGENTS.md') -and $r.Out.Contains('Antigravity rule windows-shell')) 'Verify reports drift on core and module' $r.Out
    $r = Invoke-Install @()
    Assert-True (@(Get-ChildItem (Join-Path $homeDir '.codex') -Filter 'AGENTS.md.bak-*').Count -eq 1) 'changed Codex file backed up'
    Assert-True (@(Get-ChildItem $agyDir -Filter 'ai-agent-guides-windows-shell.md.bak-*').Count -eq 1) 'changed Antigravity module backed up'
    Assert-True ((Invoke-Install @('-Verify')).Code -eq 0) 'install repairs drift'

    # A link at a target is drift even when its content matches, and install replaces the link instead of writing through it.
    $codexFile = Join-Path $homeDir '.codex\AGENTS.md'
    $linkTarget = Join-Path $root 'linked-target.md'
    [IO.File]::WriteAllText($linkTarget, (Read-Text $codexFile), $utf8)
    Remove-Item -LiteralPath $codexFile -Force
    $linked = $true
    try { New-Item -ItemType SymbolicLink -Path $codexFile -Target $linkTarget -ErrorAction Stop | Out-Null } catch { $linked = $false }
    if ($linked) {
        $r = Invoke-Install @('-Verify')
        Assert-True ($r.Code -eq 1 -and $r.Out.Contains('is a link to')) 'Verify reports a link with matching content' $r.Out
        [IO.File]::WriteAllText($linkTarget, "LINK-TARGET-CONTENT`n", $utf8)
        $r = Invoke-Install @()
        Assert-True ((Read-Text $linkTarget) -eq "LINK-TARGET-CONTENT`n") 'install never writes through a link' $r.Out
        Assert-True (-not ((Get-Item -LiteralPath $codexFile -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) 'link replaced by a real file'
        Assert-True ((Read-Text $codexFile).Contains('WORKSPACE-MARKER')) 'replacement is the generated bundle'
        Assert-True ((Invoke-Install @('-Verify')).Code -eq 0) 'Verify passes after unlinking'
    } else { Write-Output 'skip link cases (this account cannot create symlinks)' }

    # A fresh home: no hooks yet, and a tool that is not installed.
    $homeDir = Join-Path $root 'fresh'
    New-Item -ItemType Directory -Force -Path (Join-Path $homeDir '.claude') | Out-Null
    $r = Invoke-Install @()
    $fresh = Read-Text (Join-Path $homeDir '.claude\settings.json')
    $o = $fresh | ConvertFrom-Json
    Assert-True ($r.Code -eq 0 -and @($o.hooks.PreToolUse).Count -eq 1 -and $fresh.Contains('Test-ShellSyntax.ps1')) 'hook added when absent' $r.Out
    Assert-True (-not (Test-Path (Join-Path $homeDir '.cursor'))) 'missing tool folder is skipped'
    Assert-True (-not (Test-Path (Join-Path $homeDir '.gemini'))) 'missing .gemini folder is skipped'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}

if ($script:failed -gt 0) { Write-Output "$($script:failed) failed"; exit 1 }
Write-Output 'all install tests passed'
exit 0
