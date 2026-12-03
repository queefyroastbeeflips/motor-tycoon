# Uploads one model file (.glb/.gltf/.fbx) to Roblox through the Open Cloud Assets API.
# Usage: powershell -File tools\upload_model.ps1 -File C:\path\TowTruck.glb -Name "TowTruck" -UserId 123456
# The API key is read from the ROBLOX_API_KEY environment variable. It is never written to a file or the repo.
param(
  [Parameter(Mandatory=$true)][string]$File,
  [Parameter(Mandatory=$true)][string]$Name,
  [Parameter(Mandatory=$true)][string]$UserId,
  [string]$Type = "Model"
)
if (-not $env:ROBLOX_API_KEY) { Write-Error "Set ROBLOX_API_KEY first (setx ROBLOX_API_KEY <key>, then open a new terminal)."; exit 1 }
$req = '{"assetType":"' + $Type + '","displayName":"' + $Name + '","description":"Motor Tycoon vehicle part (own work)","creationContext":{"creator":{"userId":"' + $UserId + '"}}}'
$out = & curl.exe -sS -X POST "https://apis.roblox.com/assets/v1/assets" -H ("x-api-key: " + $env:ROBLOX_API_KEY) -F ("request=" + $req) -F ("fileContent=@" + $File)
Write-Output $out
$op = ($out | ConvertFrom-Json).path
if (-not $op) { exit 2 }
for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 3
  $r = & curl.exe -sS "https://apis.roblox.com/assets/v1/$op" -H ("x-api-key: " + $env:ROBLOX_API_KEY) | ConvertFrom-Json
  if ($r.done) { Write-Output ($r | ConvertTo-Json -Depth 6); exit 0 }
}
Write-Output "Still processing; check later with GET /assets/v1/$op"
