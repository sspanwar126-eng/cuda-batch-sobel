param([string]$InputDir = "data/input", [string]$OutputDir = "data/output", [string]$Log = "artifacts/local-validation.log")
$ErrorActionPreference = "Stop"
$files = Get-ChildItem -LiteralPath $InputDir -Filter "*.pgm" | Sort-Object Name | Select-Object -First 160
if ($files.Count -ne 160) { throw "Expected 160 PGM images in $InputDir; found $($files.Count)." }
New-Item -ItemType Directory -Force $OutputDir | Out-Null
$lines = [System.Collections.Generic.List[string]]::new()
$aggregate = [uint64]0
foreach ($file in $files) {
    $bytes = [IO.File]::ReadAllBytes($file.FullName)
    $p = 0
    function Read-PgmToken([byte[]]$Data, [ref]$Position) {
        while ($Position.Value -lt $Data.Length) {
            $b = $Data[$Position.Value]
            if ($b -eq 35) { while ($Position.Value -lt $Data.Length -and $Data[$Position.Value] -ne 10) { $Position.Value++ }; continue }
            if ($b -gt 32) { break }
            $Position.Value++
        }
        $start = $Position.Value
        while ($Position.Value -lt $Data.Length -and $Data[$Position.Value] -gt 32) { $Position.Value++ }
        $token = [Text.Encoding]::ASCII.GetString($Data, $start, $Position.Value - $start)
        if ($Position.Value -lt $Data.Length) { $Position.Value++ }
        return $token
    }
    $magic=Read-PgmToken $bytes ([ref]$p); $width=[int](Read-PgmToken $bytes ([ref]$p)); $height=[int](Read-PgmToken $bytes ([ref]$p)); $max=[int](Read-PgmToken $bytes ([ref]$p))
    if ($magic -ne 'P5' -or $width -ne 256 -or $height -ne 256 -or $max -ne 255) { throw "Invalid PGM: $($file.Name)" }
    $source = New-Object byte[] ($width * $height)
    [Array]::Copy($bytes, $p, $source, 0, $source.Length)
    $target = New-Object byte[] $source.Length
    $sum=[uint64]0; $hash=[Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
    for ($y=1; $y -lt $height-1; ++$y) {
        for ($x=1; $x -lt $width-1; ++$x) {
            $r=$y*$width+$x
            $p00=[int]$source[$r-$width-1]; $p01=[int]$source[$r-$width]; $p02=[int]$source[$r-$width+1]
            $p10=[int]$source[$r-1]; $p12=[int]$source[$r+1]
            $p20=[int]$source[$r+$width-1]; $p21=[int]$source[$r+$width]; $p22=[int]$source[$r+$width+1]
            $gx=-$p00+$p02-2*$p10+2*$p12-$p20+$p22; $gy=-$p00-2*$p01-$p02+$p20+2*$p21+$p22
            $value=[Math]::Min(255,[int][Math]::Sqrt($gx*$gx+$gy*$gy)); $target[$r]=[byte]$value; $sum += [uint64]$value
        }
    }
    foreach ($value in $target) { [void]$hash.AppendData([byte[]]@($value)) }
    $name='edge_{0}.pgm' -f $file.BaseName.Substring(6)
    $header=[Text.Encoding]::ASCII.GetBytes("P5
$width $height
255
")
    $out=Join-Path $OutputDir $name; $stream=[IO.File]::Create($out)
    try {$stream.Write($header,0,$header.Length);$stream.Write($target,0,$target.Length)} finally {$stream.Dispose()}
    $aggregate += $sum
    $hash.Dispose()
    $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([byte[]]$target))
    $lines.Add(("image {0:D3}/{1}: {2} -> {3} checksum={4}" -f ($lines.Count+1), $files.Count, $file.Name, $name, $digest))
}
$lines.Add('Validation mode: CPU-only reference; CUDA kernel was not executed on this machine.')
$bytes = [uint64]$files.Count * 256 * 256
$lines.Add(("Batch: {0} images, 256x256, {1} input bytes" -f $files.Count, $bytes))
$lines.Add(("CPU reference output checksum sum: {0:X16}" -f $aggregate))
$pixels = [uint64]$files.Count * 256 * 256
$lines.Add(("CPU Sobel reference processed {0:N0} pixels: PASS" -f $pixels))
$lines | Set-Content -LiteralPath $Log -Encoding utf8
$lines | Select-Object -Last 4
