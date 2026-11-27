# Finds Aseprite: the -Aseprite parameter, the ASEPRITE environment variable, PATH, the usual
# install folders and the Steam libraries. Dot-source this file and call Find-Aseprite.

function Find-Aseprite {
	param([string]$Explicit)

	foreach ($given in @($Explicit, $env:ASEPRITE)) {
		if ($given) {
			$path = $given
			if (Test-Path -LiteralPath $path -PathType Container) { $path = Join-Path $path 'Aseprite.exe' }
			if (Test-Path -LiteralPath $path -PathType Leaf) { return (Resolve-Path -LiteralPath $path).Path }
			throw "Aseprite not found at '$given' (-Aseprite or the ASEPRITE environment variable)."
		}
	}
	$command = Get-Command 'aseprite' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($command) { return $command.Source }

	$candidates = @()
	foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path "$env:LOCALAPPDATA" 'Programs'))) {
		if ($base) { $candidates += (Join-Path $base 'Aseprite\Aseprite.exe') }
	}
	# Steam: the folder of the client and every library it lists
	$steam = @()
	$key = Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
	if ($key -and $key.SteamPath) { $steam += $key.SteamPath }
	foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
		if ($base) { $steam += (Join-Path $base 'Steam') }
	}
	foreach ($folder in @($steam)) {
		$list = Join-Path $folder 'steamapps\libraryfolders.vdf'
		if (Test-Path -LiteralPath $list) {
			foreach ($match in [regex]::Matches((Get-Content -LiteralPath $list -Raw), '"path"\s+"([^"]+)"')) {
				$steam += $match.Groups[1].Value.Replace('\\', '\')
			}
		}
	}
	foreach ($drive in (Get-PSDrive -PSProvider FileSystem)) {
		$steam += (Join-Path $drive.Root 'Steam'), (Join-Path $drive.Root 'SteamLibrary')
	}
	foreach ($folder in $steam) {
		$candidates += (Join-Path $folder 'steamapps\common\Aseprite\Aseprite.exe')
	}
	foreach ($path in $candidates) {
		if (Test-Path -LiteralPath $path -PathType Leaf -ErrorAction SilentlyContinue) { return $path }
	}
	throw ("Aseprite was not found. Give its path: -Aseprite 'C:\...\Aseprite.exe', or set the " +
		"ASEPRITE environment variable, or add it to PATH.")
}

# Runs a Lua script of tools/aseprite in batch mode, prints its output and fails unless the
# last line starts with $Done (Aseprite exits with 0 even after a script error).
function Invoke-AsepriteScript {
	param([string]$Exe, [string]$Script, [hashtable]$Params, [string]$Done)

	$arguments = @('-b')
	foreach ($name in ($Params.Keys | Sort-Object)) {
		$arguments += '--script-param', ("{0}={1}" -f $name, $Params[$name])
	}
	$arguments += '--script', $Script
	$ok = $false
	# piping the output makes PowerShell wait for Aseprite to finish
	& $Exe @arguments | ForEach-Object {
		Write-Host $_
		if ("$_".StartsWith($Done)) { $ok = $true }
	}
	if (-not $ok -or $LASTEXITCODE -ne 0) { throw "$(Split-Path $Script -Leaf) failed (see the lines above)." }
}
