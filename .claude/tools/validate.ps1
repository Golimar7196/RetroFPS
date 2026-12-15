<#
.SYNOPSIS
    Runs the headless Godot project validator (validate_project.gd) and prints a condensed report.

.DESCRIPTION
    Shared by the PostToolUse hook and the /godot-validate skill.
    Godot executable resolution order:
      1. $env:GODOT_BIN
      2. "env.GODOT_BIN" in .claude/settings.local.json (personal, not committed)
    GODOT_BIN should point to the *console* build (Godot_v4.x-stable_win64_console.exe),
    otherwise no output is captured on Windows.

.PARAMETER Targets
    Optional res:// paths to check. With none, the whole project is validated.

.OUTPUTS
    Exit 0 = all passed, 1 = validation failures, 3 = validator could not run (configuration problem).
#>
param([string[]]$Targets = @())

$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$validator = Join-Path $PSScriptRoot 'validate_project.gd'

$godot = $env:GODOT_BIN
if (-not $godot) {
    $localSettings = Join-Path $projectRoot '.claude\settings.local.json'
    if (Test-Path $localSettings) {
        try { $godot = (Get-Content $localSettings -Raw | ConvertFrom-Json).env.GODOT_BIN } catch { }
    }
}
if (-not $godot -or -not (Test-Path $godot)) {
    Write-Output "VALIDATOR NOT RUN: GODOT_BIN is not set or does not exist ('$godot')."
    Write-Output "Set env.GODOT_BIN in .claude/settings.local.json to the Godot 4.7 *_console.exe path."
    exit 3
}

$godotArgs = @('--headless', '--path', $projectRoot, '--script', $validator)
if ($Targets.Count -gt 0) { $godotArgs += '--'; $godotArgs += $Targets }

# Merge stderr into stdout without PowerShell 5.1 wrapping native stderr as error records.
$ErrorActionPreference = 'Continue'
$raw = & $godot @godotArgs 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE

# Keep error lines with their "at:" location, drop banner/backtrace noise that points into the validator.
$report = New-Object System.Collections.Generic.List[string]
$keepNextAt = $false
foreach ($line in $raw) {
    $trim = $line.Trim()
    if ($trim -match '^(SCRIPT ERROR|ERROR|WARNING|VALIDATION )') {
        $report.Add($trim); $keepNextAt = $true; continue
    }
    if ($keepNextAt -and $trim -match '^at: ' -and $trim -notmatch 'validate_project\.gd') {
        $report.Add("    $trim")
    }
    $keepNextAt = $false
}
if ($report.Count -eq 0) { $report.Add("VALIDATOR PRODUCED NO REPORT (Godot exit code $code). Raw output:"); $raw | ForEach-Object { $report.Add($_) } }
$report | Select-Object -Unique | ForEach-Object { Write-Output $_ }

if ($code -eq 0) { exit 0 }
if ($report -match '^VALIDATION SUMMARY') { exit 1 }
exit 3
