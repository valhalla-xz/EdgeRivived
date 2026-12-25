# Developer check: patches files from an RTM Windows folder into a work folder, then runs test_patches.py on them.
param([Parameter(Mandatory)][string]$RtmWindows, [Parameter(Mandatory)][string]$Work, [Parameter(Mandatory)][string]$Python)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\src\Patch.ps1')
$spec = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\patches.json') -Raw | ConvertFrom-Json
foreach ($p in $spec.files.PSObject.Properties) {
    Convert-RtmFile (Join-Path $RtmWindows $p.Value.file) (Join-Path $Work $p.Name) $p.Value -HostOrdinals:($p.Name -eq 'eModel.dll')
    "patched $($p.Name)"
}
& $Python -I (Join-Path $PSScriptRoot 'test_patches.py') $Work $RtmWindows
exit $LASTEXITCODE
