param([string]$OutDir = "data/input", [int]$Count = 160, [int]$Width = 256, [int]$Height = 256)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
for ($image = 0; $image -lt $Count; ++$image) {
    $pixels = New-Object byte[] ($Width * $Height)
    $phase = $image * 0.173
    $cx = $Width * (0.25 + 0.5 * (($image * 37 % 101) / 100.0))
    $cy = $Height * (0.25 + 0.5 * (($image * 61 % 97) / 96.0))
    $radius = [Math]::Min($Width, $Height) * (0.08 + 0.02 * ($image % 5))
    for ($y = 0; $y -lt $Height; ++$y) {
        for ($x = 0; $x -lt $Width; ++$x) {
            $wave = 70.0 * [Math]::Sin($x * 0.055 + $phase) + 55.0 * [Math]::Cos($y * 0.047 - $phase * 1.7)
            $checker = if (([Math]::Floor($x / (7 + $image % 5)) + [Math]::Floor($y / (9 + $image % 3))) % 2 -eq 0) { 25.0 } else { -25.0 }
            $dx = $x - $cx; $dy = $y - $cy
            $shape = if (($dx * $dx + $dy * $dy) -lt ($radius * $radius)) { 65.0 } else { 0.0 }
            $gradient = 0.25 * $x + 0.18 * $y + $image % 32
            $value = [int][Math]::Round(128 + $wave + $checker + $shape + $gradient)
            $pixels[$y * $Width + $x] = [byte][Math]::Max(0, [Math]::Min(255, $value))
        }
    }
    $name = "image_{0:D4}.pgm" -f $image
    $path = Join-Path $OutDir $name
    $header = $utf8.GetBytes("P5`n$Width $Height`n255`n")
    $stream = [System.IO.File]::Create($path)
    try { $stream.Write($header, 0, $header.Length); $stream.Write($pixels, 0, $pixels.Length) } finally { $stream.Dispose() }
}
Write-Output "Generated $Count deterministic ${Width}x${Height} PGM images in $OutDir"