[CmdletBinding()]
param([string]$HatchPath, [switch]$Latest)

$ErrorActionPreference = 'Stop'
$arguments = @((Join-Path $PSScriptRoot 'build.mjs'))
if ($HatchPath) { $arguments += @('--hatch-path', $HatchPath) }
if ($Latest) { $arguments += '--latest' }
& node @arguments
if ($LASTEXITCODE -ne 0) { throw "BHCC Code build failed (exit $LASTEXITCODE)." }
