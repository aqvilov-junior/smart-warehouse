$ErrorActionPreference = 'Stop'
$root = 'C:\repo\WMS'
Set-Location $root

# Все кириллические значения берутся из UTF-8 JSON: текст этого скрипта не содержит
# не-ASCII символов, поэтому кодировка консоли на него не влияет.
$target = [System.IO.File]::ReadAllText((Join-Path $root 'build\meta\form-target.json'), [System.Text.Encoding]::UTF8) | ConvertFrom-Json

$skills = Join-Path $root '.dsh\skills\1c-metadata-manage\tools'
$formAdd = Join-Path $skills '1c-form-scaffold\scripts\form-add.ps1'
$formCompile = Join-Path $skills '1c-form-compile\scripts\form-compile.ps1'

$objectXml = Join-Path $root $target.objectXml
$formJson = Join-Path $root $target.formJson
$formXml = Join-Path $root $target.formXml

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $formAdd -ObjectPath $objectXml -FormName $target.formName
Write-Host "form-add exit=$LASTEXITCODE"

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $formCompile -JsonPath $formJson -OutputPath $formXml
Write-Host "form-compile exit=$LASTEXITCODE"
