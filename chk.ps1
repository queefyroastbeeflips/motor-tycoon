$env:Path += ";$env:USERPROFILE\.rokit\bin"
Set-Location C:\Users\Parker\Documents\MotorTycoon
stylua src/server/Services/TowService.luau src/server/Services/SalvageService.luau src/server/Services/PlotService.luau src/server/Services/VehicleService.luau src/shared/Config/Machines.luau src/shared/Config/Shops.luau
"stylua done"
selene src 2>&1 | Select-Object -Last 25
rojo build -o $env:TEMP\chk.rbxlx 2>&1 | Select-Object -Last 3
git fetch origin 2>&1 | Out-Null
git log origin/main -3 --format='%h %s'
Get-Content docs\STUDIO_LOCK.md | Select-Object -First 1
