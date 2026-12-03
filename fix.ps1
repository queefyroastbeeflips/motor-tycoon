$f = 'C:\Users\Parker\Documents\MotorTycoon\src\server\Services\PlotService.luau'
$t = [IO.File]::ReadAllText($f)
$s = $t.IndexOf('local function buildMachineModel')
$e = $t.IndexOf('-- Validates and performs a placement')
$body = $t.Substring($s, $e - $s).Replace('MACHINE_HEIGHT', 'height')
$body = $body.Replace('local height = if placed.machineId == "DismantleBay" then 1 else height', 'local height = if placed.machineId == "DismantleBay" then 1 else MACHINE_HEIGHT')
$t = $t.Substring(0, $s) + $body + $t.Substring($e)
[IO.File]::WriteAllText($f, $t)
Select-String -Path $f -Pattern 'MACHINE_HEIGHT' | % { $_.LineNumber.ToString() + ' ' + $_.Line.Trim() }
