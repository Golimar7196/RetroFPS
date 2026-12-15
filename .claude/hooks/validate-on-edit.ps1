<#
.SYNOPSIS
    PostToolUse hook: after Claude edits a Godot file, validate the whole project.

.DESCRIPTION
    Reads the hook JSON from stdin. Acts only when the edited file is .gd, .tscn, .tres or project.godot.
    Validates the whole project (about 2 seconds) so that breakage in dependent scripts is caught too,
    e.g. renaming a method in a base class that subclasses still call.
    Exit 0 = silent pass. Exit 2 = report is sent back to Claude on stderr so it fixes the problem.
#>
$ErrorActionPreference = 'Stop'
try {
    $payload = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $filePath = [string]$payload.tool_input.file_path
} catch {
    exit 0
}
if (-not $filePath) { exit 0 }

$name = [System.IO.Path]::GetFileName($filePath)
$ext = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
if ($ext -notin @('.gd', '.tscn', '.tres') -and $name -ne 'project.godot') { exit 0 }

$output = & (Join-Path $PSScriptRoot '..\tools\validate.ps1') 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
if ($code -eq 0) { exit 0 }

$header = if ($code -eq 3) {
    "Godot validation could not run after editing $name. Tell the user; do not treat the work as validated."
} else {
    "Godot validation FAILED after editing $name. Fix these errors before continuing (they may be in files that depend on it):"
}
[Console]::Error.WriteLine($header)
$output | Select-Object -First 60 | ForEach-Object { [Console]::Error.WriteLine($_) }
exit 2
