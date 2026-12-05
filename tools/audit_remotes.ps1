# Remote audit (planner E2 follow-up). Lists every OnServerEvent handler that does not call RateLimit.allow
# within its first 8 lines, and every ProximityPrompt.Triggered connected without RateLimit.connectPrompt.
# A handler that only hands over to a function in the same file passes if that function calls RateLimit.allow
# within its first 8 lines.
# A running game cannot read script source, so this is a repo check instead of a Studio hook.
# Usage (from the repo root): powershell -File tools/audit_remotes.ps1    Exit code 1 when something is missing.
$problems = 0
Get-ChildItem src/server -Recurse -Filter *.luau | ForEach-Object {
	$lines = @(Get-Content $_.FullName)
	for ($i = 0; $i -lt $lines.Count; $i++) {
		if ($lines[$i] -match 'OnServerEvent') {
			$window = ($lines[$i..([Math]::Min($i + 8, $lines.Count - 1))]) -join "`n"
			$limited = $window -match 'RateLimit\.allow'
			if (-not $limited) {
				foreach ($call in [regex]::Matches($window, '\b([A-Z]\w+Service\.\w+)\(')) {
					$def = '^function ' + [regex]::Escape($call.Groups[1].Value) + '\('
					for ($j = 0; $j -lt $lines.Count; $j++) {
						if ($lines[$j] -match $def) {
							$body = ($lines[$j..([Math]::Min($j + 8, $lines.Count - 1))]) -join "`n"
							if ($body -match 'RateLimit\.allow') { $limited = $true }
						}
					}
				}
			}
			if (-not $limited) {
				Write-Output ("NO RATE LIMIT  {0}:{1}  {2}" -f $_.Name, ($i + 1), $lines[$i].Trim())
				$problems++
			}
		}
		if ($lines[$i] -match '\.Triggered:Connect' -and $_.Name -ne 'RateLimit.luau') {
			Write-Output ("RAW PROMPT     {0}:{1}  {2}" -f $_.Name, ($i + 1), $lines[$i].Trim())
			$problems++
		}
	}
}
if ($problems -eq 0) { Write-Output "Remote audit: OK (every remote and prompt is wrapped)" ; exit 0 }
Write-Output "Remote audit: $problems problem(s)"; exit 1
