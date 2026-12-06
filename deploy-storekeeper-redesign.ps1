# deploy-storekeeper-redesign.ps1
# Применяет редизайн экрана кладовщика к живой базе C:\base\WMS.
# Запускать из ПОВЫШЕННОЙ PowerShell (от имени администратора).
#
# Шаги: остановить Apache -> загрузить чистовой Template.txt (UTF-8 с BOM) -> F7 -> запустить Apache.

$ErrorActionPreference = 'Stop'

$dbLoad    = "C:\dev\smart-warehouse1\.dsh\skills\1c-metadata-manage\tools\1c-db-ops\scripts\db-load-xml.ps1"
$dbUpdate  = "C:\dev\smart-warehouse1\.dsh\skills\1c-metadata-manage\tools\1c-db-ops\scripts\db-update.ps1"
$v8Path    = "C:\Program Files\1cv8\8.5.4.2072"
$base      = "C:\base\WMS"
$user      = "Программист"
$configDir = "C:\dev\smart-warehouse1\SmartWareHouse"

Write-Host "==> Останавливаю веб-сервер Apache2.4 ..." -ForegroundColor Yellow
Stop-Service -Name Apache2.4 -Force
Start-Sleep -Seconds 3

try {
    Write-Host "==> Загружаю чистовой Template.txt в конфигурацию ..." -ForegroundColor Yellow
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dbLoad -V8Path $v8Path -InfoBasePath $base -UserName $user -ConfigDir $configDir -Mode Partial -Files "CommonTemplates/ЭкранГолосовогоЗапроса/Ext/Template.txt"
    if ($LASTEXITCODE -ne 0) { throw "db-load-xml завершился с кодом $LASTEXITCODE" }

    Write-Host "==> Обновляю конфигурацию базы данных (F7) ..." -ForegroundColor Yellow
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dbUpdate -V8Path $v8Path -InfoBasePath $base -UserName $user -SessionTerminate force
    if ($LASTEXITCODE -ne 0) { throw "db-update завершился с кодом $LASTEXITCODE" }

    Write-Host "==> Конфигурация базы данных обновлена." -ForegroundColor Green
}
finally {
    Write-Host "==> Запускаю веб-сервер Apache2.4 ..." -ForegroundColor Yellow
    Start-Service -Name Apache2.4
    Start-Sleep -Seconds 2
    Write-Output ("Apache2.4: " + (Get-Service Apache2.4).Status)
}

Write-Host ""
Write-Host "Готово. Проверьте экран кладовщика:" -ForegroundColor Cyan
Write-Host "  http://localhost:81/wms/hs/voice/app"
