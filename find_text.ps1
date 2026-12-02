Select-String -Pattern 'pw\.Text\(' -Path lib/services/pdf_service.dart | ForEach-Object {
    Write-Output ("Line {0}: {1}" -f $_.LineNumber, $_.Line.Trim())
}
