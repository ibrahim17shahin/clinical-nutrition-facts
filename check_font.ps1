Add-Type -AssemblyName System.Drawing
$f = 'lib/assets/fonts/NotoNaskhArabic-Regular.ttf'
try {
    $font = New-Object System.Drawing.FontFamily((Resolve-Path $f).Path)
    Write-Output "Font family loads OK: $($font.Name)"
} catch {
    Write-Output ("Font load error: " + $_.Exception.Message)
}
