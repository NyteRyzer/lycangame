# on_windows.ps1 <BLOODMOON.exe> <folder to write in>
# Opens the finished game on Windows for the first time, plays it with real key presses, and
# prints how long everything took, pictures of the screen, and whether it closed by itself.
param([string]$App, [string]$Out)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace Win -Name Keys -MemberDefinition '[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.IntPtr extra);'
# The key itself and its place on the keyboard. The game goes by the place, as a real keyboard gives it.
$places = @{ enter = @(0x0D, 0x1C); e = @(0x45, 0x12); w = @(0x57, 0x11); two = @(0x32, 0x03); three = @(0x33, 0x04) }
$log = "$Out/app.log"
$script:n = 0

function Send-Picture([string]$title) {
	$script:n++
	try {
		$size = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
		$full = New-Object System.Drawing.Bitmap $size.Width, $size.Height
		[System.Drawing.Graphics]::FromImage($full).CopyFromScreen(0, 0, 0, 0, $full.Size)
		$small = New-Object System.Drawing.Bitmap $full, 800, ([int](800 * $size.Height / $size.Width))
		$bytes = New-Object System.IO.MemoryStream
		$small.Save($bytes, [System.Drawing.Imaging.ImageFormat]::Jpeg)
		$text = [Convert]::ToBase64String($bytes.ToArray())
		for ($i = 0; $i * 3000 -lt $text.Length; $i++) {
			Write-Output ("IMG {0}_{1} {2} {3}" -f $script:n, $title, $i, $text.Substring($i * 3000, [Math]::Min(3000, $text.Length - $i * 3000)))
		}
	} catch { Write-Output "no picture of ${title}: $_" }
}

function Wait-For([string]$what, [int]$until) {
	while (-not $game.HasExited -and $clock.Elapsed.TotalSeconds -lt $until) {
		if (Select-String -Path $log -Pattern "$what on screen" -Quiet) { Write-Output "SEEN: $what"; return }
		Start-Sleep -Milliseconds 500
	}
	Write-Output ("NOT SEEN: {0} by {1:n0} s" -f $what, $clock.Elapsed.TotalSeconds)
}

function Push-Key([string]$key, [int]$milliseconds = 400) {
	$vk, $scan = $places[$key]
	[Win.Keys]::keybd_event($vk, $scan, 0, [IntPtr]::Zero)
	Start-Sleep -Milliseconds $milliseconds
	[Win.Keys]::keybd_event($vk, $scan, 2, [IntPtr]::Zero)
}

$clock = [System.Diagnostics.Stopwatch]::StartNew()
$game = Start-Process $App -ArgumentList "--resolution", "800x450" -RedirectStandardOutput $log -RedirectStandardError "$Out/errors.log" -PassThru
$null = $game.Handle  # or its exit code is lost
Wait-For "Menu" 240
Start-Sleep 3; Send-Picture "menu"
(New-Object -ComObject WScript.Shell).AppActivate($game.Id) | Out-Null
Start-Sleep 1; Push-Key "enter"; Start-Sleep 15; Send-Picture "loading"
Wait-For "AshfordBlock" 1000
Start-Sleep 5; Send-Picture "ashford"
if (-not $game.HasExited) {
	1..14 | ForEach-Object { Push-Key "e"; Start-Sleep 1 }
	Send-Picture "free"; Push-Key "w" 4000; Push-Key "two"; Start-Sleep 20; Send-Picture "hybrid"
	Push-Key "three"; Start-Sleep 20; Send-Picture "wolf"
}
if ($game.HasExited) { Write-Output "IT CLOSED BY ITSELF, exit $($game.ExitCode)" }
else { Write-Output ("STILL OPEN after {0:n0} s" -f $clock.Elapsed.TotalSeconds); $game.Kill(); $game.WaitForExit() }
Get-Content $log, "$Out/errors.log" -ErrorAction SilentlyContinue | Where-Object { $_ } | Select-Object -First 80
if (-not (Select-String -Path $log -Pattern "AshfordBlock on screen" -Quiet)) { exit 1 }
