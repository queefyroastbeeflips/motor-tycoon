# Opens the one shared Studio window (Motor Tycoon TEST). Never starts a second Studio.
# Run: powershell -ExecutionPolicy Bypass -File tools\open_studio.ps1
$running = @(Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue)
if ($running.Count -gt 0) {
    Write-Output "Studio is already running ($($running.Count) process(es)). Use that window. Not opening another."
    $running | ForEach-Object { Write-Output "  pid $($_.Id): $($_.MainWindowTitle)" }
    if ($running.Count -gt 1) { Write-Output 'More than one is open: save and close the extras (see docs/STUDIO_LOCK.md).' }
    exit 1
}
$exe = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $exe) { Write-Output 'RobloxStudioBeta.exe not found.'; exit 2 }
Start-Process $exe.FullName -ArgumentList '-task', 'EditPlace', '-universeId', '10780541589', '-placeId', '104536036654705'
Write-Output 'Opening Motor Tycoon TEST.'
