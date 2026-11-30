# Runs every headless check of the game one after another and prints a table: name, result, time.
#   powershell -ExecutionPolicy Bypass -File tools\check_all.ps1
#   ... -Only check_work                 one check (the import step runs first anyway)
#   ... -Only check_work,check_lunch     several
#   ... -Only floor                      every check whose name contains this text
#   ... -Godot "C:\...\Godot_v4.7.2-stable_win64_console.exe"     or the variable GODOT
#   ... -TimeoutMinutes 30               how long one check may run
# Exit code: 0 everything passed, 1 something failed, 2 nothing could be run.
# A check fails on a non-zero exit code, on a missing "OK" line (it did not reach its end, for
# example --quit-after ran out), on SCRIPT ERROR or on an unexpected ART MISSING in its output.
# Full output of every run: build\check_logs\<name>.log
param(
	[string[]]$Only = @(),
	[string]$Godot = '',
	[int]$TimeoutMinutes = 20
)
$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
if (-not $Godot) { $Godot = $env:GODOT }
if (-not $Godot) { $Godot = 'C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $Godot)) {
	Write-Host "Godot not found: $Godot (use -Godot <path>)"
	exit 2
}

# Frames before Godot quits by itself, the fixed frame rate (0: none) and the line a passed
# check prints. A new tests\check_<name>.tscn is picked up without an entry here: it must print
# "check_<name>: OK".
$known = [ordered]@{
	'test_runner'      = @{ frames = 100000;  fps = 0;  ok = '^TESTS: OK' }
	'playthrough'      = @{ frames = 2000000; fps = 30; ok = '^PLAYTHROUGH: OK' }
	'debug_run'        = @{ frames = 200000;  fps = 60; ok = '^DEBUG RUN: OK' }
	'check_art'        = @{ frames = 20000;   fps = 0;  ok = '^check_art: OK' }
	'check_cabinet'    = @{ frames = 4000;    fps = 0;  ok = '^check_cabinet: OK' }
	'check_characters' = @{ frames = 20000;   fps = 0;  ok = '^check_characters: OK' }
	'check_cutscene'   = @{ frames = 40000;   fps = 0;  ok = '^check_cutscene: OK' }
	'check_evening'    = @{ frames = 20000;   fps = 0;  ok = '^check_evening: OK' }
	'check_events'     = @{ frames = 20000;   fps = 0;  ok = '^check_events: OK' }
	'check_floorgen'   = @{ frames = 40000;   fps = 0;  ok = '^check_floorgen: OK' }
	'check_lunch'      = @{ frames = 60000;   fps = 0;  ok = '^LUNCH CHECK: OK' }
	'check_office'     = @{ frames = 20000;   fps = 0;  ok = '^check_office: OK' }
	'check_rules'      = @{ frames = 20000;   fps = 0;  ok = '^RULES: OK' }
	'check_street'     = @{ frames = 60000;   fps = 0;  ok = '^CHECK street: OK' }
	'check_ui_flow'    = @{ frames = 400000;  fps = 30; ok = '^PLAYTHROUGH: OK' }
	'check_work'       = @{ frames = 60000;   fps = 0;  ok = '^WORK CHECK: OK' }
}
# these need a window and are only named
$windowOnly = [ordered]@{
	'check_ui' = 'screenshots of the interface: -- <folder> <name> <lang> <shot>...'
}
# check_art asks for these pictures on purpose, they do not exist
$artExpected = @{
	'check_art' = 'hero/head_tired/|tiles/check_piece_2/|tiles/glass_8/|ui/check_nothing\.png'
}

$names = @('test_runner', 'playthrough', 'debug_run')
$names += Get-ChildItem (Join-Path $root 'tests') -Filter 'check_*.tscn' |
	ForEach-Object { $_.BaseName } | Sort-Object

# "powershell -File ... -Only a,b" passes one string
$wanted = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($wanted.Count -gt 0) {
	$chosen = @()
	foreach ($text in $wanted) {
		$found = @($names | Where-Object { $_ -eq $text })
		if ($found.Count -eq 0) { $found = @($names | Where-Object { $_ -like "*$text*" }) }
		if ($found.Count -eq 0) {
			Write-Host "No check is called '$text'. Checks: $($names -join ', ')"
			exit 2
		}
		$chosen += $found
	}
	$names = @($names | Where-Object { $chosen -contains $_ })
}

$logs = Join-Path $root 'build\check_logs'
New-Item -ItemType Directory -Force $logs | Out-Null
# Godot must not import what lies in build
$ignore = Join-Path $root 'build\.gdignore'
if (-not (Test-Path $ignore)) { New-Item -ItemType File $ignore | Out-Null }


function Invoke-Check([string]$name, [string]$arguments, [string]$okLine, [string]$artAllowed) {
	$out = Join-Path $logs "$name.out.tmp"
	$err = Join-Path $logs "$name.err.tmp"
	$log = Join-Path $logs "$name.log"
	$clock = [Diagnostics.Stopwatch]::StartNew()
	$process = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$root`" $arguments" `
		-WorkingDirectory $root -NoNewWindow -PassThru `
		-RedirectStandardOutput $out -RedirectStandardError $err
	$null = $process.Handle   # without this the exit code is lost
	$late = -not $process.WaitForExit($TimeoutMinutes * 60000)
	# the console exe starts the engine as a child: the whole tree goes
	if ($late) { & taskkill.exe /T /F /PID $process.Id | Out-Null }
	$process.WaitForExit()
	$clock.Stop()

	$lines = @(Get-Content -LiteralPath $out -Encoding UTF8) + @(Get-Content -LiteralPath $err -Encoding UTF8)
	Set-Content -LiteralPath $log -Value $lines -Encoding UTF8
	Remove-Item -LiteralPath $out, $err -Force

	$reasons = @()
	if ($late) { $reasons += "no end after $TimeoutMinutes min" }
	elseif ($process.ExitCode -ne 0) { $reasons += "exit code $($process.ExitCode)" }
	if ($okLine -and @($lines -match $okLine).Count -eq 0) { $reasons += 'no OK line' }
	$scripts = @($lines -match 'SCRIPT ERROR').Count
	if ($scripts -gt 0) { $reasons += "SCRIPT ERROR x$scripts" }
	$art = @($lines -match 'ART MISSING' | Where-Object { -not ($artAllowed -and $_ -match $artAllowed) }).Count
	if ($art -gt 0) { $reasons += "ART MISSING x$art" }

	if ($reasons.Count -gt 0) {
		$shown = @($lines | Select-String -Pattern 'SCRIPT ERROR|ART MISSING|^FAIL|check failed|FAILED' `
				-Context 0, 1 | Select-Object -First 15)
		foreach ($match in $shown) {
			Write-Host "    $($match.Line)"
			if ($match.Line -match 'SCRIPT ERROR') { Write-Host "    $($match.Context.PostContext)" }
		}
		if ($shown.Count -eq 0) { $lines | Select-Object -Last 8 | ForEach-Object { Write-Host "    $_" } }
		Write-Host "    full output: $log"
	}
	$result = 'OK'
	if ($reasons.Count -gt 0) { $result = 'FAILED: ' + ($reasons -join ', ') }
	$row = [pscustomobject]@{
		Name = $name
		Result = $result
		Time = '{0}:{1:00}' -f [int][Math]::Floor($clock.Elapsed.TotalMinutes), $clock.Elapsed.Seconds
	}
	Write-Host ('{0,-18} {1,6}  {2}' -f $row.Name, $row.Time, $row.Result)
	return $row
}


Write-Host "Godot: $Godot"
$began = [Diagnostics.Stopwatch]::StartNew()
$rows = @()
# new and changed files are imported first, otherwise a fresh clone cannot run anything
$rows += Invoke-Check 'import' '--import' '' ''
foreach ($name in $names) {
	if ($windowOnly.Contains($name)) {
		$rows += [pscustomobject]@{ Name = $name; Result = 'skipped: needs a window'; Time = '-' }
		continue
	}
	$check = $known[$name]
	if (-not $check) { $check = @{ frames = 60000; fps = 0; ok = "^$name`: OK" } }
	$arguments = "res://tests/$name.tscn"
	if ($check.fps -gt 0) { $arguments += " --fixed-fps $($check.fps)" }
	$arguments += " --quit-after $($check.frames)"
	$rows += Invoke-Check $name $arguments $check.ok $artExpected[$name]
}
$began.Stop()

Write-Host ''
Write-Host ('{0,-18} {1,6}  {2}' -f 'name', 'time', 'result')
Write-Host ('-' * 60)
foreach ($row in $rows) {
	Write-Host ('{0,-18} {1,6}  {2}' -f $row.Name, $row.Time, $row.Result)
}
foreach ($name in $names) {
	if ($windowOnly.Contains($name)) { Write-Host "Not run, needs a window: $name ($($windowOnly[$name]))" }
}
$failed = @($rows | Where-Object { $_.Result -like 'FAILED*' })
$total = '{0}:{1:00}' -f [int][Math]::Floor($began.Elapsed.TotalMinutes), $began.Elapsed.Seconds
if ($failed.Count -gt 0) {
	Write-Host "CHECK ALL: $($failed.Count) FAILED ($($failed.Name -join ', ')), $total"
	exit 1
}
if (@($rows | Where-Object { $_.Result -eq 'OK' }).Count -le 1) {
	Write-Host 'CHECK ALL: nothing was run (only the import step)'
	exit 2
}
Write-Host "CHECK ALL: OK, $total"
exit 0
