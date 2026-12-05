$ErrorActionPreference = 'Stop'
$root = 'C:\repo\WMS'
Set-Location $root

$skills = Join-Path $root '.dsh\skills\1c-metadata-manage\tools'
$compile = Join-Path $skills '1c-meta-compile\scripts\meta-compile.ps1'
$formAdd = Join-Path $skills '1c-form-scaffold\scripts\form-add.ps1'
$formCompile = Join-Path $skills '1c-form-compile\scripts\form-compile.ps1'

$outDir = Join-Path $root 'SmartWareHouse'
$objXml = Join-Path $outDir 'DataProcessors\ЗаполнениеСклада.xml'
$formXml = Join-Path $outDir 'DataProcessors\ЗаполнениеСклада\Forms\Форма\Ext\Form.xml'

$env:PSModulePath = $env:PSModulePath

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $compile -JsonPath (Join-Path $root 'build\meta\objects\DataProcessor-ZapolnenieSklada.json') -OutputDir $outDir
Write-Host "compile exit=$LASTEXITCODE"

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $formAdd -ObjectPath $objXml -FormName 'Форма'
Write-Host "form-add exit=$LASTEXITCODE"

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $formCompile -JsonPath (Join-Path $root 'build\meta\form-zapolnenie.json') -OutputPath $formXml
Write-Host "form-compile exit=$LASTEXITCODE"
