<#
.SYNOPSIS
  Syntax pre-check for a PowerShell or bash command/script BEFORE running it. Never executes the code.
.EXAMPLE
  .\Test-ShellSyntax.ps1 -Command 'git pull && git push'
.EXAMPLE
  .\Test-ShellSyntax.ps1 -File .\run.ps1
.EXAMPLE
  .\Test-ShellSyntax.ps1 -Shell bash -Command 'for i in 1 2; do echo $i; done'
.NOTES
  Exit codes: 0 = no syntax errors, 1 = syntax error(s), 3 = usage/internal error.
  -Hook: Claude Code PreToolUse (JSON on stdin). Exits 2 only on a definite parse or structural
  error in a PowerShell or Bash tool command; every other situation exits 0 (fails open).
  -CursorHook: Cursor beforeShellExecution. Prints {"permission":"allow"|"deny"} and always exits 0.
  PowerShell is parsed with the engine that runs this script (5.1 rejects && and ||; pwsh 7 accepts them).
  Nested-quote stripping is reported only when this process is Windows PowerShell 5.1.
#>
[CmdletBinding()]
param(
    [string]$Command,
    [string]$CommandFile,
    [string]$File,
    [ValidateSet('auto', 'powershell', 'bash')][string]$Shell = 'auto',
    [switch]$Hook,
    [switch]$CursorHook
)

$script:Fix = 'Put this in a script file and run the file.'

function Test-PsSyntax([string]$Text) {
    $tokens = $null; $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$tokens, [ref]$errs)
    foreach ($e in $errs) {
        $msg = "PowerShell $($PSVersionTable.PSVersion): line $($e.Extent.StartLineNumber) col $($e.Extent.StartColumnNumber): $($e.Message)"
        if ($e.Message -match "'&&'|'\|\|'" -and $PSVersionTable.PSVersion.Major -lt 7) {
            $msg += ' [hint: no && / || in PowerShell 5.1; use "; if ($?) { ... }" or separate calls]'
        }
        $msg
    }
}

function Get-BashExe([bool]$GitBashOnly) {
    foreach ($p in @("$env:ProgramFiles\Git\bin\bash.exe", "${env:ProgramFiles(x86)}\Git\bin\bash.exe", "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe")) {
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    }
    if ($GitBashOnly) { return $null }   # system32\bash.exe is WSL; do not spin it up from a hook
    $c = Get-Command bash -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    return $null
}

# Returns @{ Errors = string[]; Skipped = string } ; uses bash -n on a temp LF copy of the text.
function Test-BashSyntax([string]$Text, [bool]$GitBashOnly, [bool]$CheckCrlf) {
    $bash = Get-BashExe $GitBashOnly
    if (-not $bash) { return @{ Errors = @(); Skipped = 'bash not available; skipped bash -n' } }
    if ($CheckCrlf -and $Text.Contains("`r")) {
        return @{ Errors = @('bash: CRLF line endings found; bash scripts must use LF (convert before running)'); Skipped = $null }
    }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('syntaxcheck-' + [guid]::NewGuid().ToString('N') + '.sh')
    try {
        [IO.File]::WriteAllText($tmp, ($Text -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding($false)))
        $isWsl = $bash -match '(?i)\\system32\\bash\.exe$|\\windowsapps\\'
        if ($isWsl) {
            $wp = '/mnt/' + $tmp.Substring(0, 1).ToLower() + ($tmp.Substring(2) -replace '\\', '/')
            $out = & $bash -c "bash -n '$wp'" 2>&1
        } else {
            $out = & $bash -n ($tmp -replace '\\', '/') 2>&1
        }
        $code = $LASTEXITCODE
        $lines = @($out | ForEach-Object { "$_" } | Where-Object { $_ })
        if ($code -ne 0) {
            return @{ Errors = @($lines | ForEach-Object { 'bash: ' + ($_ -replace [regex]::Escape(($tmp -replace '\\', '/')), 'input') }); Skipped = $null; Code = $code }
        }
        return @{ Errors = @(); Skipped = $null }
    } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}

function Read-ShellArg([string]$Text, [ref]$Index) {
    $i = $Index.Value
    while ($i -lt $Text.Length -and [char]::IsWhiteSpace($Text[$i])) { $i++ }
    if ($i -ge $Text.Length) { $Index.Value = $i; return '' }
    $q = $Text[$i]
    if ($q -eq '"' -or $q -eq "'") {
        $i++
        $start = $i
        while ($i -lt $Text.Length) {
            if ($Text[$i] -eq $q) {
                $prev = if ($i -gt $start) { $Text[$i - 1] } else { [char]0 }
                if ($prev -eq '\' -or $prev -eq '`') { $i++; continue }
                break
            }
            $i++
        }
        $inner = $Text.Substring($start, [Math]::Max(0, $i - $start))
        if ($i -lt $Text.Length -and $Text[$i] -eq $q) { $i++ }
        $Index.Value = $i
        return $inner
    }
    $start = $i
    while ($i -lt $Text.Length -and -not [char]::IsWhiteSpace($Text[$i])) { $i++ }
    $Index.Value = $i
    return $Text.Substring($start, $i - $start)
}

function Test-RiskyPayload([string]$Payload) {
    if (-not $Payload) { return $false }
    if ($Payload.Contains("'")) { return $true }
    if ($Payload.Contains('"')) { return $true }
    if ($Payload.Contains('\')) { return $true }
    if ($Payload.Contains("`n")) { return $true }
    if ($Payload.Contains("`r")) { return $true }
    return $false
}

function Get-InlinePayloads([string]$Text) {
    $list = New-Object System.Collections.Generic.List[string]
    $rx = [regex]'(?i)(?<![A-Za-z0-9_])(bash|python3?|pwsh|powershell|wsl)(\.exe)?\b'
    foreach ($m in $rx.Matches($Text)) {
        $i = $m.Index + $m.Length
        $name = $m.Groups[1].Value
        $saw = $false
        while ($i -lt $Text.Length) {
            while ($i -lt $Text.Length -and [char]::IsWhiteSpace($Text[$i])) { $i++ }
            if ($i -ge $Text.Length -or $Text[$i] -ne '-') { break }
            $start = $i
            while ($i -lt $Text.Length -and -not [char]::IsWhiteSpace($Text[$i])) { $i++ }
            $flag = $Text.Substring($start, $i - $start)
            $isC = $flag -match '(?i)^(-c|--command|-Command)$'
            if (-not $isC -and $name -match '(?i)^bash$' -and $flag -match '(?i)^-[A-Za-z]*c[A-Za-z]*$') { $isC = $true }
            if ($isC) { $saw = $true; break }
            if ($flag -match '(?i)^(-d|--distribution|--user|--cd|-u)$') {
                $null = Read-ShellArg $Text ([ref]$i)
            }
        }
        if ($saw) {
            $payload = Read-ShellArg $Text ([ref]$i)
            if ($payload) { $list.Add($payload) }
        }
    }
    $cmdRx = [regex]'(?i)(?<![A-Za-z0-9_])cmd(\.exe)?\s+/c\b'
    foreach ($m in $cmdRx.Matches($Text)) {
        $i = $m.Index + $m.Length
        $payload = Read-ShellArg $Text ([ref]$i)
        if ($payload) { $list.Add($payload) }
    }
    return $list
}

function Get-SshRemotes([string]$Text) {
    $list = New-Object System.Collections.Generic.List[string]
    $rx = [regex]'(?i)(?<![A-Za-z0-9_])ssh(\.exe)?\b'
    foreach ($m in $rx.Matches($Text)) {
        $i = $m.Index + $m.Length
        $hostSeen = $false
        while ($i -lt $Text.Length) {
            while ($i -lt $Text.Length -and [char]::IsWhiteSpace($Text[$i])) { $i++ }
            if ($i -ge $Text.Length) { break }
            if (-not $hostSeen -and $Text[$i] -eq '-') {
                $start = $i
                while ($i -lt $Text.Length -and -not [char]::IsWhiteSpace($Text[$i])) { $i++ }
                $flag = $Text.Substring($start, $i - $start)
                if ($flag -match '(?i)^-(b|c|D|E|F|I|i|J|L|l|m|O|o|p|Q|R|S|W|w)$') {
                    $null = Read-ShellArg $Text ([ref]$i)
                }
                continue
            }
            if (-not $hostSeen) {
                $null = Read-ShellArg $Text ([ref]$i)
                $hostSeen = $true
                continue
            }
            $remote = $Text.Substring($i).Trim()
            if ($remote) { $list.Add($remote) }
            break
        }
    }
    return $list
}

function Get-HeredocBodies([string]$Text) {
    $list = New-Object System.Collections.Generic.List[string]
    $rx = [regex]"<<\s*-?\s*['`"]?([A-Za-z0-9_]+)['`"]?"
    foreach ($m in $rx.Matches($Text)) {
        $delim = $m.Groups[1].Value
        $after = $m.Index + $m.Length
        $nl = $Text.IndexOf("`n", $after)
        if ($nl -lt 0) { continue }
        $tail = $Text.Substring($nl + 1)
        $end = [regex]::Match($tail, ('(?m)^' + [regex]::Escape($delim) + '\s*$'))
        $body = if ($end.Success) { $tail.Substring(0, $end.Index) } else { $tail }
        $list.Add($body)
    }
    return $list
}

function Test-RiskyHeredoc([string]$Body) {
    if (-not $Body) { return $false }
    if ($Body.Contains('\n') -or $Body.Contains('\r') -or $Body.Contains('\0') -or $Body.Contains('\\')) { return $true }
    if ($Body -match '[A-Za-z]:\\') { return $true }
    return $false
}

function Convert-ToWindowsPath([string]$Path) {
    if ($Path -match '^(?i)/mnt/([a-zA-Z])/(.*)$') {
        return ($Matches[1].ToUpper() + ':\' + ($Matches[2] -replace '/', '\'))
    }
    if ($Path -match '^(?i)/([a-zA-Z])/(.*)$') {
        return ($Matches[1].ToUpper() + ':\' + ($Matches[2] -replace '/', '\'))
    }
    return $Path
}

function Get-ShellScriptPaths([string]$Text) {
    if ($Text -notmatch '(?i)(?<![A-Za-z0-9_])(bash|sh|wsl)(\.exe)?\b') { return @() }
    $rx = [regex]'((?:/mnt/[a-zA-Z]/|/[a-zA-Z]/)[^\s"'';|&]+\.sh|[A-Za-z]:\\[^\s"'';|&]+\.sh)'
    $paths = New-Object System.Collections.Generic.List[string]
    foreach ($m in $rx.Matches($Text)) { $paths.Add($m.Groups[1].Value) }
    return $paths
}

function Test-FileHasCr([string]$Path) {
    $win = Convert-ToWindowsPath $Path
    if (-not (Test-Path -LiteralPath $win)) { return $false }
    $bytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $win).Path)
    foreach ($b in $bytes) { if ($b -eq 13) { return $true } }
    return $false
}

function Test-MsysRewrite([string]$Text, [string]$ShellKind) {
    if ($Text -match '(?i)MSYS_NO_PATHCONV') { return $false }
    $inBash = ($ShellKind -eq 'bash') -or ($Text -match '(?i)(?<![A-Za-z0-9_])bash(\.exe)?\b')
    if (-not $inBash) { return $false }
    $hasWinExe = $Text -match '(?i)(?<![A-Za-z0-9_])(?!wsl(?:\.exe)?\b)[A-Za-z0-9_.-]+\.exe\b'
    if (-not $hasWinExe) { return $false }
    return $Text -match '(?i)(?:^|[\s"''=])/(?:sdcard|usr|bin|etc|home|tmp|data|system)(?:/|\s|"|''|$)'
}

function Test-NativeNestedQuote([string]$Text) {
    if ($Text -notmatch '(?i)(?<![A-Za-z0-9_])(git|gh|adb|ssh)(\.exe)?\b') { return $false }
    if ($Text.Contains('`"')) { return $true }
    if ($Text.Contains('\"')) { return $true }
    return $false
}

function Get-StructuralErrors([string]$Text, [string]$ShellKind, [bool]$IncludeNativeQuotes) {
    $errs = New-Object System.Collections.Generic.List[string]
    foreach ($p in (Get-InlinePayloads $Text)) {
        if (Test-RiskyPayload $p) {
            $errs.Add("nested inline shell payload contains a quote, backslash, or newline. $($script:Fix)")
            break
        }
    }
    foreach ($r in (Get-SshRemotes $Text)) {
        if ($r -match '(?i)EncodedCommand') { continue }
        if (Test-RiskyPayload $r) {
            $errs.Add("inline ssh command contains a quote, backslash, or newline. $($script:Fix)")
            break
        }
    }
    if ($IncludeNativeQuotes -and (Test-NativeNestedQuote $Text)) {
        $errs.Add("PowerShell 5.1 strips nested double quotes on git/gh/adb/ssh. $($script:Fix)")
    }
    foreach ($b in (Get-HeredocBodies $Text)) {
        if (Test-RiskyHeredoc $b) {
            $errs.Add("Git Bash heredoc body contains an escape or a Windows path. $($script:Fix)")
            break
        }
    }
    foreach ($p in (Get-ShellScriptPaths $Text)) {
        if (Test-FileHasCr $p) {
            $errs.Add("CRLF in $p (Windows checkout). Run it from a Linux checkout. $($script:Fix)")
            break
        }
    }
    if (Test-MsysRewrite $Text $ShellKind) {
        $errs.Add("Git Bash will rewrite this Unix path. Set MSYS_NO_PATHCONV=1. $($script:Fix)")
    }
    foreach ($e in $errs) { $e }
}

function Get-CheckErrors([string]$Text, [string]$ShellKind, [bool]$IncludeNativeQuotes, [bool]$GitBashOnly) {
    $errs = New-Object System.Collections.Generic.List[string]
    if ($ShellKind -eq 'bash') {
        $r = Test-BashSyntax $Text $GitBashOnly $(-not $GitBashOnly)
        foreach ($e in @($r.Errors)) { if ($e) { $errs.Add([string]$e) } }
        if ($GitBashOnly) {
            # Hook: only a definite bash parse error blocks; structural checks still apply.
            $kept = New-Object System.Collections.Generic.List[string]
            foreach ($e in $errs) { if ($e -match 'syntax error|unexpected EOF|CRLF') { $kept.Add($e) } }
            $errs = $kept
        }
    } else {
        foreach ($e in @(Test-PsSyntax $Text)) { if ($e) { $errs.Add([string]$e) } }
    }
    foreach ($e in @(Get-StructuralErrors $Text $ShellKind $IncludeNativeQuotes)) { if ($e) { $errs.Add([string]$e) } }
    foreach ($e in $errs) { $e }
}

# Hook stdin as text. Under pwsh, input decoded as Encoding.UTF8 arrived with a leading U+FEFF, so
# ConvertFrom-Json threw and the hook failed open on every PC with pwsh. Read BOM-less and strip one.
function Read-HookInput {
    try { [Console]::InputEncoding = New-Object Text.UTF8Encoding($false) } catch { }
    return ([Console]::In.ReadToEnd()).TrimStart([char]0xFEFF)
}

# ---------------- Cursor hook (always exit 0, fail open) ----------------
if ($CursorHook) {
    try {
        $raw = Read-HookInput
        $o = $raw | ConvertFrom-Json
        $cmd = [string]$o.command
        if (-not $cmd -and $o.tool_input) { $cmd = [string]$o.tool_input.command }
        if (-not $cmd.Trim()) { Write-Output '{"permission":"allow"}'; exit 0 }
        $errs = @(Get-CheckErrors $cmd 'powershell' ($PSVersionTable.PSVersion.Major -lt 7) $false)
        if ($errs.Count -gt 0) {
            $msg = 'Blocked by Test-ShellSyntax (command NOT run). ' + ($errs -join ' ')
            Write-Output ((@{ permission = 'deny'; agent_message = $msg } | ConvertTo-Json -Compress))
        } else {
            Write-Output '{"permission":"allow"}'
        }
    } catch {
        Write-Output '{"permission":"allow"}'
    }
    exit 0
}

# ---------------- Claude hook (fail open) ----------------
if ($Hook) {
    try {
        $raw = Read-HookInput
        # Claude Code prefers pwsh when installed; parse with the same engine to avoid false blocks on 7-only syntax.
        if ($PSVersionTable.PSVersion.Major -lt 7 -and (Get-Command pwsh -ErrorAction SilentlyContinue)) {
            $OutputEncoding = New-Object Text.UTF8Encoding($false)   # 5.1 pipes ASCII by default
            $raw | & pwsh -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hook
            exit $LASTEXITCODE
        }
        $o = $raw | ConvertFrom-Json
        $cmd = [string]$o.tool_input.command
        if (-not $cmd.Trim()) { exit 0 }
        $errs = @()
        if ($o.tool_name -eq 'PowerShell') {
            $errs = @(Get-CheckErrors $cmd 'powershell' ($PSVersionTable.PSVersion.Major -lt 7) $false)
        } elseif ($o.tool_name -eq 'Bash') {
            $errs = @(Get-CheckErrors $cmd 'bash' $false $true)
        }
        if ($errs.Count -gt 0) {
            [Console]::Error.WriteLine("Blocked by Test-ShellSyntax (command NOT run). $($script:Fix)`n" + ($errs -join "`n"))
            exit 2
        }
    } catch { }
    exit 0
}

# ---------------- CLI mode ----------------
try {
    if ($CommandFile) {
        if (-not (Test-Path -LiteralPath $CommandFile)) { Write-Error "File not found: $CommandFile"; exit 3 }
        $text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $CommandFile).Path)
        if ($Shell -eq 'auto') { $Shell = 'powershell' }
    } elseif ($File) {
        if (-not (Test-Path -LiteralPath $File)) { Write-Error "File not found: $File"; exit 3 }
        $text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).Path)
        if ($Shell -eq 'auto') { $Shell = if ($File -match '\.sh$') { 'bash' } else { 'powershell' } }
    } elseif ($Command) {
        $text = $Command
        if ($Shell -eq 'auto') { $Shell = 'powershell' }
    } else {
        Write-Error 'Provide -Command, -CommandFile, or -File.'; exit 3
    }
    $includeNative = ($Shell -ne 'bash' -and $PSVersionTable.PSVersion.Major -lt 7)
    $errs = @(Get-CheckErrors $text $Shell $includeNative $false)
    if ($errs.Count -gt 0) { $errs | ForEach-Object { Write-Output "ERROR $_" }; exit 1 }
    Write-Output "OK ($Shell syntax)"
    exit 0
} catch { Write-Error $_.Exception.Message; exit 3 }
