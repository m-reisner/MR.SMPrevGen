using namespace SkiaSharp

#./New-SocialPreview.ps1 `
#  -Title 'MR.SonyTV' `
#  -Version 'v1.2.3' `
#  -Description 'PowerShell Module for Sony BRAVIA TVs' `
#  -Tags @('PowerShell','Module','Sony','Bravia','TV','Modul','Remote Control') `
#  -OutFile "$PWD/.github/social-preview.png"

[CmdletBinding()]
param(
    # ---- Content ----
    [Parameter()]
    [string]$Title = 'MR.SonyTV',

    [Parameter()]
    [string]$Version = 'v1.0.0',

    [Parameter()]
    [string]$Description = 'PowerShell Module for Sony BRAVIA TVs',

    [Parameter()]
    [string[]]$Tags = @('PowerShell',
                        'Module',
                        'Sony',
                        'Bravia',
                        'TV',
                        'Modul',
                        'Remote-Control',
                        'Windows',
                        'Linux',
                        'macOS'),

    # ---- Output / Layout ----
    [Parameter()]
    [string]$OutFile = (Join-Path (Get-Location) 'social-preview.png'),

    [Parameter()]
    [int]$Width = 1280,

    [Parameter()]
    [int]$Height = 640
)

Clear-Host
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# -----------------------------
# Load SkiaSharp assemblies
# -----------------------------
$lib = Join-Path $PSScriptRoot 'assets/lib'

$skiaDll = Join-Path $lib 'SkiaSharp.dll'
if (-not (Test-Path -LiteralPath $skiaDll)) {
    throw "Fehlende DLL: $skiaDll`nLege SkiaSharp.dll (und die native libSkiaSharp.*) unter '$lib' ab."
}

# Ensure native library can be found (macOS/Linux)
# macOS: libSkiaSharp.dylib
# Linux: libSkiaSharp.so
# Windows: libSkiaSharp.dll is typically handled via runtime packs, but PATH also helps.
$nativePath = $lib

# Prepend nativePath to common loader environment vars
if ($IsMacOS) {
    $suffix = ''
    if ($env:DYLD_LIBRARY_PATH) { $suffix = ":$($env:DYLD_LIBRARY_PATH)" }
    $env:DYLD_LIBRARY_PATH = "$nativePath$suffix"
}
elseif ($IsLinux) {
    $suffix = ''
    if ($env:LD_LIBRARY_PATH) { $suffix = ":$($env:LD_LIBRARY_PATH)" }
    $env:LD_LIBRARY_PATH = "$nativePath$suffix"
}

$env:PATH = ($nativePath + [IO.Path]::PathSeparator + $env:PATH)

Add-Type -Path $skiaDll

# -----------------------------
# Helpers
# -----------------------------
function New-SKColor {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Hex
    )
    return [SkiaSharp.SKColor]::Parse($Hex)
}

function Get-TextWidth {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Text,
        [Parameter(Mandatory)][SkiaSharp.SKPaint]$Paint
    )
    return $Paint.MeasureText($Text)
}

function Get-WrappedLines {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Text,
        [Parameter(Mandatory)][SkiaSharp.SKPaint]$Paint,
        [Parameter(Mandatory)][float]$MaxWidth
    )

    $words = $Text -split '\s+'
    $lines = New-Object System.Collections.Generic.List[string]

    $current = ''
    foreach ($w in $words) {
        $test = if ($current) { "$current $w" } else { $w }
        if ((Get-TextWidth -Text $test -Paint $Paint) -le $MaxWidth) {
            $current = $test
        }
        else {
            if ($current) { $null = $lines.Add($current) }
            $current = $w
        }
    }
    if ($current) { $null = $lines.Add($current) }

    return $lines.ToArray()
}

function Write-RoundedRectangle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][SkiaSharp.SKCanvas]$Canvas,
        [Parameter(Mandatory)][SkiaSharp.SKRect]$Rect,
        [Parameter(Mandatory)][float]$Radius,
        [Parameter(Mandatory)][SkiaSharp.SKPaint]$Paint
    )
    $Canvas.DrawRoundRect($Rect, $Radius, $Radius, $Paint)
}

function Write-GradientBackground {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][SkiaSharp.SKCanvas]$Canvas,
        [Parameter(Mandatory)][int]$W,
        [Parameter(Mandatory)][int]$H,
        [Parameter(Mandatory)][SkiaSharp.SKColor]$TopColor,
        [Parameter(Mandatory)][SkiaSharp.SKColor]$BottomColor
    )

    $shader = [SkiaSharp.SKShader]::CreateLinearGradient(
        [SkiaSharp.SKPoint]::new(0, 0),
        [SkiaSharp.SKPoint]::new(0, $H),
        @($TopColor, $BottomColor),
        $null,
        [SkiaSharp.SKShaderTileMode]::Clamp
    )

    $p = [SkiaSharp.SKPaint]::new()
    $p.Shader = $shader
    $Canvas.DrawRect([SkiaSharp.SKRect]::new(0, 0, $W, $H), $p)

    $p.Dispose()
    $shader.Dispose()
}

# -----------------------------
# Style / Layout
# -----------------------------
# Safe margins
$safeLeft  = 120
$safeRight = 120
$safeTop   = 90
$safeBottom = 70

# Colors
$bgTop    = New-SKColor '#0B1220'
$bgBottom = New-SKColor '#1E3A8A'
$cTitle   = New-SKColor '#FFFFFF'
$cSub     = New-SKColor '#C7D2FE'
$cTagTxt  = New-SKColor '#E5F3FF'
$cAccent  = New-SKColor '#38BDF8'
$cAccent2 = New-SKColor '#22D3EE'
$cMuted   = New-SKColor '#94A3B8'

# Typography
# Note: Font family availability differs on macOS/Windows. We use default typeface.
$paintTitle = [SkiaSharp.SKPaint]::new()
$paintTitle.IsAntialias = $true
$paintTitle.Color = $cTitle
$paintTitle.TextSize = 72
$paintTitle.IsStroke = $false

$paintSub = [SkiaSharp.SKPaint]::new()
$paintSub.IsAntialias = $true
$paintSub.Color = $cSub
$paintSub.TextSize = 40

$paintDesc = [SkiaSharp.SKPaint]::new()
$paintDesc.IsAntialias = $true
$paintDesc.Color = $cMuted
$paintDesc.TextSize = 32

$paintTag = [SkiaSharp.SKPaint]::new()
$paintTag.IsAntialias = $true
$paintTag.Color = $cTagTxt
$paintTag.TextSize = 30

$paintStroke = [SkiaSharp.SKPaint]::new()
$paintStroke.IsAntialias = $true
$paintStroke.Style = [SkiaSharp.SKPaintStyle]::Stroke
$paintStroke.StrokeWidth = 3
$paintStroke.Color = $cAccent

$paintStroke2 = [SkiaSharp.SKPaint]::new()
$paintStroke2.IsAntialias = $true
$paintStroke2.Style = [SkiaSharp.SKPaintStyle]::Stroke
$paintStroke2.StrokeWidth = 2
$paintStroke2.Color = $cAccent2

$paintFillAccent = [SkiaSharp.SKPaint]::new()
$paintFillAccent.IsAntialias = $true
$paintFillAccent.Style = [SkiaSharp.SKPaintStyle]::Fill
$paintFillAccent.Color = $cAccent

# -----------------------------
# Render
# -----------------------------
$bitmap = [SkiaSharp.SKBitmap]::new($Width, $Height)
$canvas = [SkiaSharp.SKCanvas]::new($bitmap)

try {
    # Background gradient
    Write-GradientBackground -Canvas $canvas -W $Width -H $Height -TopColor $bgTop -BottomColor $bgBottom

    # Left icon block (TV outline)
    $tvX = $safeLeft
    $tvY = 230
    $tvW = 260
    $tvH = 170

    $outer = [SkiaSharp.SKRect]::new($tvX, $tvY, $tvX + $tvW, $tvY + $tvH)
    Write-RoundedRectangle -Canvas $canvas -Rect $outer -Radius 22 -Paint $paintStroke

    $inner = [SkiaSharp.SKRect]::new($tvX + 20, $tvY + 20, $tvX + $tvW - 20, $tvY + $tvH - 45)
    Write-RoundedRectangle -Canvas $canvas -Rect $inner -Radius 10 -Paint $paintStroke2

    # Stand
    $stand = [SkiaSharp.SKRect]::new($tvX + 110, $tvY + $tvH - 32, $tvX + 150, $tvY + $tvH - 10)
    $canvas.DrawRect($stand, $paintFillAccent)

    # "PS >" text inside icon
    $psText = 'PS >'
    $psX = $tvX + 78
    $psY = $tvY + 92
    $canvas.DrawText($psText, $psX, $psY, $paintSub)

    # Text block start
    $textX = $tvX + $tvW + 80
    #$maxTextWidth = $Width - $safeRight - $textX

    # Title
    $titleY = $safeTop + 74
    $canvas.DrawText($Title, $textX, $titleY, $paintTitle)

    # Version badge (top-right within safe area)
if ($Version) {
    $verPadX = 18
    $verH = 44

    $verPaint = [SkiaSharp.SKPaint]::new()
    $verPaint.IsAntialias = $true
    $verPaint.Color = $cTagTxt
    $verPaint.TextSize = 28
    $verPaint.IsStroke = $false

    $verW = [Math]::Ceiling((Get-TextWidth -Text $Version -Paint $verPaint) + ($verPadX * 2))
    $verRight = $Width - $safeRight
    $verLeft  = $verRight - $verW
    $verTop   = $safeTop
    $verRect  = [SkiaSharp.SKRect]::new($verLeft, $verTop, $verRight, $verTop + $verH)

    Write-RoundedRectangle -Canvas $canvas -Rect $verRect -Radius 18 -Paint $paintStroke
    $canvas.DrawText($Version, $verLeft + $verPadX, $verTop + 31, $verPaint)

    $verPaint.Dispose()
}

    # Subtitle
    $subY = $titleY + 70
    if ($Description) {
        $canvas.DrawText($Description, $textX, $subY, $paintSub)
    }

    # Long description (wrapped, optional)
    # If you want a second paragraph style, set $LongDescription and draw it here.
    # For now, we reuse $Description only once (subtitle).

    # Tags as pills (wrapped)
    $pillH = 44
    $pillPadX = 14
    $pillPadW = 28
    $pillGapX = 12
    $pillGapY = 12

    $x = $textX
    $y = $subY + 40
    $maxX = $Width - $safeRight

    foreach ($t in $Tags) {
        if (-not $t) { continue }

        $w = [Math]::Ceiling((Get-TextWidth -Text $t -Paint $paintTag) + $pillPadW)

        if (($x + $w) -gt $maxX) {
            $x = $textX
            $y += ($pillH + $pillGapY)
        }

        # Stop if we would run out of safe bottom space
        if (($y + $pillH) -gt ($Height - $safeBottom)) { break }

        $r = [SkiaSharp.SKRect]::new($x, $y, $x + $w, $y + $pillH)
        Write-RoundedRectangle -Canvas $canvas -Rect $r -Radius 18 -Paint $paintStroke
        $canvas.DrawText($t, $x + $pillPadX, $y + 31, $paintTag)

        $x += ($w + $pillGapX)
    }

    # Save
    $outDir = Split-Path -Parent $OutFile
    if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
        $null = New-Item -ItemType Directory -Path $outDir -Force
    }

    $image = [SkiaSharp.SKImage]::FromBitmap($bitmap)
    $data  = $image.Encode([SkiaSharp.SKEncodedImageFormat]::Png, 100)
    [System.IO.File]::WriteAllBytes($OutFile, $data.ToArray())

    $data.Dispose()
    $image.Dispose()

    Write-Host "OK: $OutFile"
}
finally {
    $canvas.Dispose()
    $bitmap.Dispose()

    $paintTitle.Dispose()
    $paintSub.Dispose()
    $paintDesc.Dispose()
    $paintTag.Dispose()
    $paintStroke.Dispose()
    $paintStroke2.Dispose()
    $paintFillAccent.Dispose()
}