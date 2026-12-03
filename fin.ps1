Set-Location C:\Users\Parker\Documents\MotorTycoon
$c = Get-Content docs\STUDIO_LOCK.md
$c[0] = "owner: none"
Set-Content docs\STUDIO_LOCK.md $c
git apply --cached p.patch
git add src/server/Services/TowService.luau src/server/Services/SalvageService.luau src/server/Services/PlotService.luau src/server/Services/VehicleService.luau src/shared/Config/Machines.luau src/shared/Config/Shops.luau docs/HANDOFF.md docs/STUDIO_LOCK.md
Set-Content $env:TEMP\m3.txt "W2: tow truck hooks wrecks, Dismantle Bay strips at +25 percent`n`nCo-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
git -c user.name=Claude -c user.email=noreply@anthropic.com commit -F $env:TEMP\m3.txt
git push origin main 2>&1 | Select-Object -Last 3
if ($LASTEXITCODE -ne 0) { git pull --rebase --autostash origin main 2>&1 | Select-Object -Last 2; git push origin main 2>&1 | Select-Object -Last 3 }
git status --short
