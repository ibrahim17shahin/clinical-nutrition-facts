$bytes = [System.IO.File]::ReadAllBytes('lib/services/pdf_service.dart')
# Find Arabic character ranges (0x0600-0x06FF)
$arabicCount = 0
for ($i = 0; $i -lt $bytes.Length - 1; $i++) {
    # Check for UTF-8 Arabic sequence (0xD8 0xXX-0xBF or 0xD9 0x80-0x8F etc.)
    if ($bytes[$i] -eq 0xD8 -or $bytes[$i] -eq 0xD9) {
        $arabicCount++
    }
}
Write-Output ("Potential Arabic UTF-8 byte sequences found: " + $arabicCount)

# Check for replacement characters or mojibake
$replacementCount = 0
for ($i = 0; $i -lt $bytes.Length; $i++) {
    if ($bytes[$i] -eq 0xEF -and $i + 2 -lt $bytes.Length -and $bytes[$i+1] -eq 0xBF -and $bytes[$i+2] -eq 0xBD) {
        $replacementCount++
    }
}
Write-Output ("Replacement chars (U+FFFD) found: " + $replacementCount)
