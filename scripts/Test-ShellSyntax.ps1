<#
.SYNOPSIS
  Syntax pre-check for a PowerShell or bash command/script BEFORE running it. Never executes the code.
.EXAMPLE
  .\Test-ShellSyntax.ps1 -Command 'git pull && git push'          # PowerShell parser (default for -Command)
.EXAMPLE
  .\Test-ShellSyntax.ps1 -File .\run.ps1                          # .ps1 -> PowerShell, .sh -> bash -n
.EXAMPLE
  .\Test-ShellSyntax.ps1 -Shell bash -Command 'for i in 1 2; do echo $i; done'
.NOTES
  Exit codes: 0 = no syntax errors, 1 = syntax error(s), 3 = usage/internal error.
  -Hook: Claude Code PreToolUse mode (JSON on stdin). Exits 2 (blocks the tool call) ONLY on a definite
  parse error in a PowerShell or Bash tool command; every other situation exits 0 (fails open).
  PowerShell is parsed with the engine that runs this script (5.1 rejects && and ||; pwsh 7 accepts them).
#>
[CmdletBinding()]
param(
    [string]$Command,
    [string]$File,
    [ValidateSet('auto', 'powershell', 'bash')][string]$Shell = 'auto',
    [switch]$Hook
)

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

# ---------------- hook mode (fail open) ----------------
if ($Hook) {
    try {
        [Console]::InputEncoding = [Text.Encoding]::UTF8
        $raw = [Console]::In.ReadToEnd()
        # Claude Code prefers pwsh when installed; parse with the same engine to avoid false blocks on 7-only syntax.
        if ($PSVersionTable.PSVersion.Major -lt 7 -and (Get-Command pwsh -ErrorAction SilentlyContinue)) {
            $raw | & pwsh -NoProfile -File $PSCommandPath -Hook
            exit $LASTEXITCODE
        }
        $o = $raw | ConvertFrom-Json
        $cmd = [string]$o.tool_input.command
        if (-not $cmd.Trim()) { exit 0 }
        $errs = @()
        if ($o.tool_name -eq 'PowerShell') {
            $errs = @(Test-PsSyntax $cmd)
        } elseif ($o.tool_name -eq 'Bash') {
            $r = Test-BashSyntax $cmd $true $false
            # only a definite shell syntax error blocks; anything else is ignored
            $errs = @($r.Errors | Where-Object { $_ -match 'syntax error|unexpected EOF' })
        }
        if ($errs.Count -gt 0) {
            [Console]::Error.WriteLine("Blocked by Test-ShellSyntax (command NOT run). Fix the syntax or put the logic in a script file:`n" + ($errs -join "`n"))
            exit 2
        }
    } catch { }
    exit 0
}

# ---------------- CLI mode ----------------
try {
    if ($File) {
        if (-not (Test-Path -LiteralPath $File)) { Write-Error "File not found: $File"; exit 3 }
        $text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $File).Path)
        if ($Shell -eq 'auto') { $Shell = if ($File -match '\.sh$') { 'bash' } else { 'powershell' } }
    } elseif ($Command) {
        $text = $Command
        if ($Shell -eq 'auto') { $Shell = 'powershell' }
    } else {
        Write-Error 'Provide -Command or -File.'; exit 3
    }
    if ($Shell -eq 'bash') {
        $r = Test-BashSyntax $text $false $true
        if ($r.Skipped) { Write-Output $r.Skipped }
        $errs = @($r.Errors)
    } else {
        $errs = @(Test-PsSyntax $text)
    }
    if ($errs.Count -gt 0) { $errs | ForEach-Object { Write-Output "ERROR $_" }; exit 1 }
    Write-Output "OK ($Shell syntax)"
    exit 0
} catch { Write-Error $_.Exception.Message; exit 3 }
