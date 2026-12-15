# Windows version of tools/setup_tools.sh: downloads luau, luau-lsp and the Roblox type file into .tools (default).
# Rojo, StyLua and selene come from Rokit (rokit install). Run from the repo root: powershell -ExecutionPolicy Bypass -File tools\setup_tools.ps1
param([string]$Dir = ".tools")
$ErrorActionPreference = "Stop"
$LSP = "1.70.1" # keep in step with tools/analyze_baseline.txt
New-Item -ItemType Directory -Force -Path $Dir | Out-Null
Set-Location $Dir
function Fetch($url, $out) { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $out }
Fetch "https://github.com/luau-lang/luau/releases/latest/download/luau-windows.zip" "luau.zip"
Fetch "https://github.com/JohnnyMorganz/luau-lsp/releases/download/$LSP/luau-lsp-win64.zip" "lsp.zip"
Fetch "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/$LSP/scripts/globalTypes.d.luau" "globalTypes.d.luau"
foreach ($z in "luau", "lsp") { Expand-Archive -Force -Path "$z.zip" -DestinationPath . ; Remove-Item "$z.zip" }
Get-ChildItem -Name *.exe
