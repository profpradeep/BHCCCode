[CmdletBinding()]
param([string]$HatchPath)

$ErrorActionPreference = 'Stop'
$arguments = @((Join-Path $PSScriptRoot 'build.mjs'))
if ($HatchPath) { $arguments += @('--hatch-path', $HatchPath) }
& node @arguments
if ($LASTEXITCODE -ne 0) { throw "BHCC Code build failed (exit $LASTEXITCODE)." }
