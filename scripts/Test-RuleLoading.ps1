<#
.SYNOPSIS
  Probe which rule layers (global, workspace, repo) each agent CLI actually has in context.
.DESCRIPTION
  Runs one cheap, tool-less turn per CLI from -Dir (a repo with its own AGENTS.md) and checks for two
  heading markers per layer: the first and last Markdown headings of the installed global AGENTS.md,
  the workspace AGENTS.md, and the repo AGENTS.md. Claude is judged from its transcript (lines the
  model did not write); the other CLIs from their reply, which must reproduce headings they cannot
  guess. Codex falls back to a static check of ~/.codex/AGENTS.md when it cannot run.
  Each probe costs a little quota and leaves a session whose first message starts with [rules-probe];
  thorn_report.py skips those.
.EXAMPLE
  .\Test-RuleLoading.ps1
.EXAMPLE
  .\Test-RuleLoading.ps1 -Tools claude -Dir C:\path\to\repo
.NOTES
  Exit codes: 0 = every tool that ran has every layer, 1 = a layer is missing, 3 = setup error.
#>
[CmdletBinding()]
param(
    [string]$Dir = (Join-Path $env:USERPROFILE 'Desktop\Projects\neon-relay'),
    [string]$HomeDir = $env:USERPROFILE,
    [string]$Workspace,
    [string[]]$Tools = @('claude', 'agy', 'cursor-agent', 'codex'),
    [int]$TimeoutSec = 180
)
$ErrorActionPreference = 'Stop'
if (-not $Workspace) { $Workspace = Join-Path $HomeDir 'Desktop\Projects\AGENTS.md' }
$Prompt = '[rules-probe] Do not use any tools and do not read any files. Reply only with every Markdown heading line (a line starting with #) that appears in the instructions, rules, or context files you were given before this message, verbatim, one per line. If there are none, reply NONE.'

function Read-Layer([string]$Path) { if (Test-Path -LiteralPath $Path) { [IO.File]::ReadAllText($Path) } else { '' } }

function ConvertTo-Norm([string]$Text) { (($Text.ToLowerInvariant() -replace '[`*#_]', '') -replace '\s+', ' ') }

# First and last headings of a layer, skipping any heading whose text also appears in another layer
# (the workspace file quotes the repo's "Before you say done", which would fake a partial hit).
function Get-Markers([string]$Text, [string[]]$Others) {
    $heads = @($Text -split "`r?`n" | Where-Object { $_ -match '^#{1,6}\s+\S' } | ForEach-Object { ($_ -replace '^#+\s+', '').Trim() })
    $heads = @($heads | Where-Object { $h = ConvertTo-Norm $_; -not @($Others | Where-Object { (ConvertTo-Norm $_).Contains($h) }).Count })
    if ($heads.Count -eq 0) { return @() }
    return @($heads[0], $heads[-1]) | Select-Object -Unique
}

function Test-Markers([string]$Text, [string[]]$Markers) {
    if (-not $Markers -or $Markers.Count -eq 0) { return 'n/a' }
    $n = ConvertTo-Norm $Text
    $hits = @($Markers | Where-Object { $n.Contains((ConvertTo-Norm $_)) }).Count
    if ($hits -eq $Markers.Count) { 'yes' } elseif ($hits -gt 0) { 'partial' } else { 'NO' }
}

function Invoke-Cli([string]$Exe, [string[]]$Argv) {
    $job = Start-Job -ScriptBlock {
        param($exe, $argv, $dir)
        Set-Location -LiteralPath $dir
        $out = & $exe @argv 2>&1 | Out-String
        "EXIT=$LASTEXITCODE`n$out"
    } -ArgumentList $Exe, $Argv, $Dir
    if (Wait-Job $job -Timeout $TimeoutSec) { $out = Receive-Job $job | Out-String } else { Stop-Job $job; $out = "EXIT=timeout`n" }
    Remove-Job $job -Force
    return $out
}

$files = [ordered]@{
    global    = Read-Layer (Join-Path $HomeDir '.agents\AGENTS.md')
    workspace = Read-Layer $Workspace
    repo      = Read-Layer (Join-Path $Dir 'AGENTS.md')
}
$layers = [ordered]@{}
foreach ($k in $files.Keys) { $layers[$k] = Get-Markers $files[$k] @($files.Keys | Where-Object { $_ -ne $k } | ForEach-Object { $files[$_] }) }
if ($layers.global.Count -eq 0) { Write-Error "No installed global rules at $HomeDir\.agents\AGENTS.md; run install.ps1 first."; exit 3 }
Write-Output "Probing from $Dir"
foreach ($k in $layers.Keys) { Write-Output ("  {0,-9} markers: {1}" -f $k, ($(if ($layers[$k].Count) { $layers[$k] -join ' | ' } else { '(no file)' }))) }

$rows = New-Object System.Collections.Generic.List[object]
foreach ($tool in $Tools) {
    $cmd = Get-Command $tool -ErrorAction SilentlyContinue
    if (-not $cmd) { $rows.Add([pscustomobject]@{ Tool = $tool; Global = '-'; Workspace = '-'; Repo = '-'; Note = 'not installed' }); continue }
    $text = $null; $note = ''; $row = $null
    switch ($tool) {
        'claude' {
            $raw = Invoke-Cli $cmd.Source @('-p', '--model', 'haiku', '--max-turns', '1', '--output-format', 'json', $Prompt)
            $json = ($raw -split "`n" | Where-Object { $_.TrimStart().StartsWith('{') } | Select-Object -Last 1)
            $sid = if ($json) { try { ($json | ConvertFrom-Json).session_id } catch { $null } } else { $null }
            $tx = if ($sid) { Get-ChildItem (Join-Path $HomeDir '.claude\projects') -Recurse -Filter "$sid.jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1 } else { $null }
            if ($tx) {
                $text = (Get-Content -LiteralPath $tx.FullName -Encoding UTF8 | Where-Object { $_ -notmatch '"type"\s*:\s*"assistant"' }) -join "`n"
                $note = "transcript $($sid.Substring(0, 8))"
            } else { $note = 'no transcript: ' + (($raw -replace '\s+', ' ').Trim() | ForEach-Object { $_.Substring(0, [Math]::Min(120, $_.Length)) }) }
        }
        'agy' {
            $text = Invoke-Cli $cmd.Source @('--mode', 'plan', '--print-timeout', "$($TimeoutSec - 10)s", '-p', $Prompt)
            $note = 'reply'
        }
        'cursor-agent' {
            $text = Invoke-Cli $cmd.Source @('-p', '--output-format', 'text', '--mode', 'ask', '--workspace', $Dir, '--sandbox', 'disabled', '--trust', $Prompt)
            $note = 'reply'
        }
        'codex' {
            $text = Invoke-Cli $cmd.Source @('exec', '--skip-git-repo-check', '--sandbox', 'read-only', $Prompt)
            $note = 'reply'
            if ($text -notmatch 'EXIT=0') {
                $text = $null
                $static = Join-Path $HomeDir '.codex\AGENTS.md'
                $st = if (Test-Path -LiteralPath $static) { [IO.File]::ReadAllText($static) } else { '' }
                $g = Test-Markers $st $layers.global; $w = Test-Markers $st $layers.workspace
                $row = [pscustomobject]@{ Tool = 'codex'; Global = "file:$g"; Workspace = "file:$w"; Repo = 'native'; Note = 'SKIP live probe (codex exec failed); static check of ~/.codex/AGENTS.md' }
            }
        }
        default { $note = 'unknown tool' }
    }
    # Not `continue` inside the switch: there it only leaves the switch, so a second row was added.
    if ($row) { $rows.Add($row); continue }
    if ($null -eq $text) { $rows.Add([pscustomobject]@{ Tool = $tool; Global = '?'; Workspace = '?'; Repo = '?'; Note = $note }); continue }
    if ($text -match 'EXIT=timeout') { $note = 'timeout' }
    $rows.Add([pscustomobject]@{
        Tool = $tool
        Global = Test-Markers $text $layers.global
        Workspace = Test-Markers $text $layers.workspace
        Repo = Test-Markers $text $layers.repo
        Note = $note
    })
}
$rows | Format-Table -AutoSize | Out-String -Width 200
$missing = @($rows | Where-Object { $_.Global -match 'NO|partial|\?' -or $_.Workspace -match 'NO|partial|\?' -or $_.Repo -match 'NO|partial|\?' })
if ($missing.Count -gt 0) { exit 1 }
exit 0
