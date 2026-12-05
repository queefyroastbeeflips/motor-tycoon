# Flags risky code in downloaded resources (vendor\builtbybit). Read-only: it never runs or changes them.
# A clean result is NOT proof of safety. Read every file before taking anything from it. See docs\VENDOR.md.
# Usage: powershell -ExecutionPolicy Bypass -File tools\scan_vendor.ps1 [-Path <folder>]
param([string]$Path = (Join-Path $PSScriptRoot "..\vendor\builtbybit"))

if (-not (Test-Path -LiteralPath $Path)) { Write-Host "No folder at $Path"; exit 2 }

$textTypes = ".lua", ".luau", ".txt", ".json", ".md", ".rbxmx", ".rbxlx", ".xml", ".toml", ".yml"
$rules = [ordered]@{
    "require by asset id"      = 'require\s*\(\s*(\d|0x|tonumber)'
    "require of a computed value" = 'require\s*\(\s*[A-Za-z_]\w*\s*[\)\+\-\*]'
    "getfenv/setfenv"          = '\b(getfenv|setfenv)\b'
    "loadstring"               = '\bloadstring\b'
    "outside web calls"        = '\bHttpService\b|\b(HttpGet|PostAsync|RequestAsync|GetAsync)\s*\(\s*["'']https?:'
    "loads outside assets"     = '\b(InsertService|LoadAsset|LoadAssetVersion|LoadLocalAsset)\b'
    "purchases or teleports"   = '\b(MarketplaceService|TeleportService)\b'
    "cross-server or saves"    = '\b(MessagingService|DataStoreService|MemoryStoreService)\b'
    "kicks or bans"            = ':Kick\s*\(|BanAsync'
    "possible hidden text"     = 'string\.(char|reverse)|(\\x[0-9a-fA-F]{2}){4,}|(\\\d{2,3}){4,}'
    "text aimed at an AI"      = '(?i)(ignore (all |previous |prior )?instructions|\b(claude|chatgpt|assistant|ai agent)\b)'
}

$root = (Resolve-Path -LiteralPath $Path).Path
$files = @(Get-ChildItem -LiteralPath $root -Recurse -File -Force)
$hits = 0
$scanned = 0
$skipped = @()

foreach ($file in $files) {
    $name = $file.FullName.Substring($root.Length).TrimStart("\")
    if ($textTypes -notcontains $file.Extension.ToLower()) { $skipped += $name; continue }
    $scanned++
    $number = 0
    foreach ($line in (Get-Content -LiteralPath $file.FullName)) {
        $number++
        $found = @()
        foreach ($rule in $rules.Keys) { if ($line -match $rules[$rule]) { $found += $rule } }
        if ($line.Length -gt 1000) { $found += "very long line" }
        if ($found.Count -gt 0) {
            $hits++
            $show = $line.Trim()
            if ($show.Length -gt 120) { $show = $show.Substring(0, 120) + "..." }
            Write-Host ("FLAG {0}:{1} [{2}] {3}" -f $name, $number, ($found -join ", "), $show)
        }
    }
}

Write-Host ""
foreach ($name in $skipped) { Write-Host "NOT SCANNED (binary, archive or other type): $name" }
Write-Host ("{0} text files scanned, {1} flagged lines, {2} files not scanned." -f $scanned, $hits, $skipped.Count)
Write-Host "A clean result is not proof of safety."
if ($hits -gt 0 -or $skipped.Count -gt 0) { exit 1 }
exit 0
