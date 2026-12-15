# Starts the one Rojo server Studio syncs from (port 34880, this checkout). Safe to run any time:
# if something already listens on 34880 it does nothing. Studio's Rojo plugin has Auto Reconnect on,
# so after a Studio restart it connects to this server by itself.
$port = 34880
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) { Write-Output "rojo already serving on $port"; exit 0 }
$rojo = Get-ChildItem "$env:USERPROFILE\.rokit\tool-storage\rojo-rbx\rojo" -Recurse -Filter rojo.exe -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
if (-not $rojo) { Write-Output "rojo.exe not found"; exit 1 }
Start-Process -FilePath $rojo.FullName -ArgumentList "serve","default.project.json","--port","$port" -WorkingDirectory $repo -WindowStyle Hidden
Start-Sleep 4
if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) { Write-Output "rojo started on $port" } else { Write-Output "rojo failed to start"; exit 1 }
