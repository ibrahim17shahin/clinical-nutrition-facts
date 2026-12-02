Get-ChildItem lib -Recurse -File -Filter *.dart | ForEach-Object {
    $c = [System.IO.File]::ReadAllText($_.FullName)
    if ($c.Contains('package:flutter/material.dart')) {
        $c = $c.Replace('package:flutter/material.dart', 'package:material_ui/material_ui.dart')
        [System.IO.File]::WriteAllText($_.FullName, $c)
        Write-Output ("REVERTED: " + $_.Name)
    }
}
