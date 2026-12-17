# Allow/deny fixtures for Test-ShellSyntax.ps1. Runs the checker under Windows PowerShell 5.1.
$ErrorActionPreference = 'Stop'
$checker = Join-Path $PSScriptRoot 'Test-ShellSyntax.ps1'
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
if (-not (Test-Path -LiteralPath $ps)) { Write-Error "Windows PowerShell 5.1 not found: $ps"; exit 3 }
$utf8 = New-Object Text.UTF8Encoding($false)
$dir = Join-Path ([IO.Path]::GetTempPath()) ('syntax-fixtures-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
$failed = 0

function Save-Text([string]$Name, [string]$Text) {
    $path = Join-Path $dir $Name
    [IO.File]::WriteAllText($path, $Text, $utf8)
    return $path
}

function Invoke-Checker([string]$Label, [int]$Expect, [string[]]$ArgList) {
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File $checker @ArgList 2>&1 | Out-String
    $code = $LASTEXITCODE
    if ($code -ne $Expect) {
        $script:failed++
        Write-Output "FAIL $Label expected $Expect got $code"
        Write-Output $out
    } else {
        Write-Output "ok   $Label"
    }
}

function Invoke-Stdin([string]$Label, [int]$Expect, [string]$Json, [string]$Switch, [string]$MustContain, [string]$Engine = $ps) {
    $path = Save-Text ($Label.Replace(' ', '_') + '.json') $Json
    $out = Get-Content -Raw -LiteralPath $path | & $Engine -NoProfile -ExecutionPolicy Bypass -File $checker $Switch
    $code = $LASTEXITCODE
    $text = $out | Out-String
    $badCode = $code -ne $Expect
    $badBody = $MustContain -and ($text -notmatch [regex]::Escape($MustContain))
    if ($badCode -or $badBody) {
        $script:failed++
        Write-Output "FAIL $Label expected $Expect/$MustContain got $code"
        Write-Output $text
    } else {
        Write-Output "ok   $Label"
    }
}

try {
    $crlf = Join-Path $dir 'crlf.sh'
    $lf = Join-Path $dir 'lf.sh'
    [IO.File]::WriteAllText($crlf, "echo hi`r`n", $utf8)
    [IO.File]::WriteAllText($lf, "echo hi`n", $utf8)
    $missing = Join-Path $dir 'missing.sh'

    $cases = @(
        @{ N = 'allow python -c print(1)'; E = 0; S = 'powershell'; C = 'python -c "print(1)"' }
        @{ N = 'deny python -c escape'; E = 1; S = 'powershell'; C = "python -c `"print('\n')`"" }
        @{ N = 'allow bash -lc echo'; E = 0; S = 'bash'; C = 'bash -lc "echo hello"' }
        @{ N = 'deny wsl bash -c quote'; E = 1; S = 'bash'; C = "wsl.exe -d Ubuntu-24.04 -- bash -c `"echo 'hi'`"" }
        @{ N = 'allow cmd /c echo'; E = 0; S = 'powershell'; C = 'cmd /c echo hello' }
        @{ N = 'deny cmd /c backslash'; E = 1; S = 'powershell'; C = 'cmd /c "echo C:\temp"' }
        @{ N = 'allow ssh hostname'; E = 0; S = 'powershell'; C = 'ssh machine1 hostname' }
        @{ N = 'allow ssh EncodedCommand'; E = 0; S = 'powershell'; C = 'ssh machine1 powershell -NoProfile -EncodedCommand QQ==' }
        @{ N = 'deny ssh nested quote'; E = 1; S = 'powershell'; C = 'ssh machine1 "echo `"hi`""' }
        @{ N = 'allow wsl script path'; E = 0; S = 'powershell'; C = 'wsl.exe -d Ubuntu-24.04 -- bash /mnt/c/Users/x/file.sh' }
        @{ N = 'allow local EncodedCommand'; E = 0; S = 'powershell'; C = 'powershell -NoProfile -EncodedCommand QQ==' }
        @{ N = 'allow git commit -F'; E = 0; S = 'powershell'; C = 'git commit -F msg.txt' }
        @{ N = 'deny git commit nested quote'; E = 1; S = 'powershell'; C = 'git commit -m "say `"hello`""' }
        @{ N = 'allow gh body-file'; E = 0; S = 'powershell'; C = 'gh pr create --body-file pr.md' }
        @{ N = 'allow heredoc'; E = 0; S = 'bash'; C = "bash -s <<'EOF'`necho hello`nEOF`n" }
        @{ N = 'deny heredoc escape'; E = 1; S = 'bash'; C = "bash -s <<'EOF'`nprint('\n')`nEOF`n" }
        @{ N = 'deny heredoc windows path'; E = 1; S = 'bash'; C = "bash -s <<'EOF'`necho C:\temp`nEOF`n" }
        @{ N = 'deny crlf sh'; E = 1; S = 'powershell'; C = "bash '$crlf'" }
        @{ N = 'allow lf sh'; E = 0; S = 'powershell'; C = "bash '$lf'" }
        @{ N = 'allow missing sh'; E = 0; S = 'powershell'; C = "bash '$missing'" }
        @{ N = 'deny msys path'; E = 1; S = 'bash'; C = 'adb.exe shell cat /sdcard/Download/x.txt' }
        @{ N = 'allow msys opted out'; E = 0; S = 'bash'; C = 'MSYS_NO_PATHCONV=1 adb.exe shell cat /sdcard/Download/x.txt' }
    )

    foreach ($case in $cases) {
        $path = Save-Text (($case.N -replace '[^A-Za-z0-9]+', '_') + '.txt') $case.C
        Invoke-Checker $case.N $case.E @('-CommandFile', $path, '-Shell', $case.S)
    }

    $allowCmd = 'python -c "print(1)"'
    $denyCmd = "python -c `"print('\n')`""
    $cursorAllow = (@{ command = 'git status -sb' } | ConvertTo-Json -Compress)
    $cursorDeny = (@{ command = $denyCmd } | ConvertTo-Json -Compress)
    $hookAllow = (@{ tool_name = 'Bash'; tool_input = @{ command = $allowCmd } } | ConvertTo-Json -Compress -Depth 4)
    $hookDeny = (@{ tool_name = 'PowerShell'; tool_input = @{ command = $denyCmd } } | ConvertTo-Json -Compress -Depth 4)
    Invoke-Stdin 'cursor allow' 0 $cursorAllow '-CursorHook' '"permission":"allow"'
    Invoke-Stdin 'cursor deny' 0 $cursorDeny '-CursorHook' '"permission":"deny"'
    Invoke-Stdin 'hook allow' 0 $hookAllow '-Hook' ''
    Invoke-Stdin 'hook deny' 2 $hookDeny '-Hook' ''
    # pwsh decodes hook stdin differently (leading BOM); a hook that fails open there is silently off.
    $pwsh = Get-Command pwsh -ErrorAction SilentlyContinue
    if ($pwsh) {
        Invoke-Stdin 'pwsh hook allow' 0 $hookAllow '-Hook' '' $pwsh.Source
        Invoke-Stdin 'pwsh hook deny' 2 $hookDeny '-Hook' '' $pwsh.Source
        Invoke-Stdin 'pwsh cursor deny' 0 $cursorDeny '-CursorHook' '"permission":"deny"' $pwsh.Source
    } else {
        Write-Output 'skip pwsh hook cases (pwsh not on PATH)'
    }
} finally {
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
}

if ($failed -gt 0) { Write-Output "$failed failed"; exit 1 }
Write-Output 'all fixtures passed'
exit 0
