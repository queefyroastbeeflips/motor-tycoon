Set-Location C:\Users\Parker\Documents\MotorTycoon
$t = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm')
$c = Get-Content docs\STUDIO_LOCK.md
$c[0] = "owner: build, since: $t UTC"
Set-Content docs\STUDIO_LOCK.md $c
git add docs/STUDIO_LOCK.md
Set-Content $env:TEMP\m.txt "Studio lock: build (VR playtest)`n`nCo-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
git -c user.name=Claude -c user.email=noreply@anthropic.com commit -F $env:TEMP\m.txt
git push origin main 2>&1 | Select-Object -Last 2
