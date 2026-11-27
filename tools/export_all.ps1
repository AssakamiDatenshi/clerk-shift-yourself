# Re-exports every art_src/**/*.aseprite to the PNG files the game uses (assets/sprites)
# and the game icon (art_src/icon -> assets/icon/clerk.png and clerk.ico).
#   powershell -ExecutionPolicy Bypass -File tools\export_all.ps1
#   ... -Only tiles/plant        only sources whose path contains this text
#   ... -Aseprite "C:\...\Aseprite.exe"
param(
	[string]$Aseprite = '',
	[string]$Only = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'aseprite\find_aseprite.ps1')

$root = Split-Path $PSScriptRoot -Parent
$exe = Find-Aseprite $Aseprite
Write-Host "Aseprite: $exe"
$params = @{ root = $root }
if ($Only) { $params['only'] = $Only }
Invoke-AsepriteScript -Exe $exe -Script (Join-Path $PSScriptRoot 'aseprite\export.lua') -Params $params -Done 'EXPORT OK'
