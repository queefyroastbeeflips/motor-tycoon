# Restore and size the Roblox Studio window so Play has a real viewport (a minimized Studio reports a 1x1 viewport).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File tools\studio\window.ps1            (maximize)
#        powershell -NoProfile -ExecutionPolicy Bypass -File tools\studio\window.ps1 -Width 400 -Height 760   (phone-like window)
# Take the Studio lock first (docs/STUDIO_LOCK.md). Never closes, saves or publishes anything.
param([int]$Width = 0, [int]$Height = 0)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W {
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; } }
"@
$ps = Get-Process -Name RobloxStudioBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if (-not $ps) { "NO STUDIO WINDOW"; exit 0 }
foreach ($p in $ps) {
  $h = $p.MainWindowHandle
  if ([W]::IsIconic($h)) { [void][W]::ShowWindow($h, 9) }
  if ($Width -gt 0 -and $Height -gt 0) {
    [void][W]::ShowWindow($h, 9)                       # un-maximize first
    [void][W]::SetWindowPos($h, [IntPtr]::Zero, 20, 20, $Width, $Height, 0x0040)
  } else { [void][W]::ShowWindow($h, 3) }
  Start-Sleep -Milliseconds 700
  $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r)
  "Studio window '$($p.MainWindowTitle)' now $($r.Rt - $r.L)x$($r.B - $r.T)"
}
