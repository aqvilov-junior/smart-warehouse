$ErrorActionPreference = 'Stop'
$root = 'C:\repo\WMS'
Set-Location $root

$edits = [System.IO.File]::ReadAllText((Join-Path $root 'build\meta\model-edits.json'), [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$tool = Join-Path $root '.dsh\skills\1c-metadata-manage\tools\1c-meta-edit\scripts\meta-edit.ps1'

foreach ($item in $edits) {
    $objPath = Join-Path $root $item.objectPath
    $defPath = Join-Path $root $item.definition
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tool -ObjectPath $objPath -DefinitionFile $defPath
    Write-Host ("{0} -> {1}" -f $item.objectPath, $LASTEXITCODE)
}
