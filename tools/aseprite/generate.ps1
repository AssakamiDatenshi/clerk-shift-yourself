# Runs the art generators tools/aseprite/make_*.lua. Existing .aseprite sources are kept
# (they may have been edited by hand); -Force draws them again and loses such edits.
#   powershell -ExecutionPolicy Bypass -File tools\aseprite\generate.ps1 -Name office
#   ... -Name office -Only tiles/plant -Force
# Then export: tools\export_all.ps1
param(
	[string]$Name = '',
	[string]$Only = '',
	[switch]$Force,
	[string]$Aseprite = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'find_aseprite.ps1')

$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$exe = Find-Aseprite $Aseprite
$scripts = @(Get-ChildItem -Path $PSScriptRoot -Filter "make_$Name*.lua" | Sort-Object Name)
if ($scripts.Count -eq 0) { throw "No generator make_$Name*.lua in $PSScriptRoot." }
if ($Force -and -not $Name -and -not $Only) {
	throw 'Refusing to redraw every source: give -Name or -Only together with -Force.'
}
foreach ($script in $scripts) {
	$params = @{ root = $root }
	if ($Only) { $params['only'] = $Only }
	if ($Force) { $params['force'] = '1' }
	Write-Host $script.Name
	Invoke-AsepriteScript -Exe $exe -Script $script.FullName -Params $params -Done 'GENERATOR OK'
}
