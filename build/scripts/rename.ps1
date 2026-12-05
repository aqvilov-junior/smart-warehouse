$ErrorActionPreference = 'Stop'
$root = 'C:\repo\WMS'
$spec = [System.IO.File]::ReadAllText((Join-Path $root 'build\meta\rename.json'), [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$path = Join-Path $root $spec.file
$text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8)
$updated = [regex]::Replace($text, $spec.pattern, $spec.replacement)
if ($updated -eq $text) { Write-Host 'no changes'; exit 1 }
[System.IO.File]::WriteAllText($path, $updated, (New-Object System.Text.UTF8Encoding($true)))
Write-Host 'renamed'
