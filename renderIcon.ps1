# ==============================================================================
# Convert Icon to 64x64 Pure White (#FFFFFF) Alpha Silhouette for DisplayDash
#
# Quick Tuning Guide:
# - Badge background still shows faintly? -> Increase $BgTolerance (e.g. 15 -> 30)
# - Icon looks too dim / semi-transparent? -> Lower $FullWhiteRange (e.g. 95 -> 60)
# - Icon edges look too sharp / jagged?   -> Raise $FullWhiteRange (e.g. 95 -> 130)
# ==============================================================================

# --- Paths & Tuning Constants ---
$InputFile      = "$PSScriptRoot\Discord.png"
$OutputFile     = "$PSScriptRoot\81 Discord.png"
$IconSize       = 64
$BgSampleXY     = 8    # Pixel coordinate (X,Y) to sample badge background color
$BgTolerance    = 15   # Brightness buffer above background before pixels become visible
$FullWhiteRange = 95   # Brightness steps above cutoff needed to reach 100% opacity (255)
$MinAlpha       = 20   # Minimum input alpha to ignore transparent corners

Add-Type -AssemblyName System.Drawing
$raw = [System.Drawing.Bitmap]::FromFile($InputFile)
$src = New-Object System.Drawing.Bitmap($raw, $IconSize, $IconSize)
$out = New-Object System.Drawing.Bitmap($IconSize, $IconSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)

$bg           = $src.GetPixel($BgSampleXY, $BgSampleXY)
$bgBrightness = [int](($bg.R + $bg.G + $bg.B) / 3)
$cutoff       = $bgBrightness + $BgTolerance

for ($y = 0; $y -lt $IconSize; $y++) {
    for ($x = 0; $x -lt $IconSize; $x++) {
        $p = $src.GetPixel($x, $y)
        $bright = [int](($p.R + $p.G + $p.B) / 3)
        if ($p.A -ge $MinAlpha -and $bright -gt $cutoff) {
            $a = [math]::Min(255, [int](($bright - $cutoff) * 255 / $FullWhiteRange))
            $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($a, 255, 255, 255))
        }
    }
}
$out.Save($OutputFile, [System.Drawing.Imaging.ImageFormat]::Png)
$out.Dispose(); $src.Dispose(); $raw.Dispose()
