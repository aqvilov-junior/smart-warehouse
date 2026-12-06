@echo off
rem Автономный сервер 1С (ibsrv) для проверки веб-клиента и HTTP-сервисов WMS.
rem Аргументы (необязательные): 1 - папка файловой базы, 2 - путь к ibsrv.exe.
rem Значения по умолчанию берутся из .dev.env рядом с этим файлом.
rem Остановка сервера - Ctrl+C в этом окне.
rem Переопределение параметров: set WMS_PORT=8315, WMS_ADDR=any (или IP), WMS_BASE=/wms, WMS_DATA=<папка>.
setlocal EnableExtensions DisableDelayedExpansion

title WMS - автономный сервер 1С (ibsrv)

set "HERE=%~dp0"
set "PORT=8314"
set "ADDR=localhost"
set "WEB_BASE=/wms"
if not defined LOCALAPPDATA set "LOCALAPPDATA=%TEMP%"
set "DATA_DIR=%LOCALAPPDATA%\WMS-Web"
set "ROOT86=%ProgramFiles(x86)%"
set "ROOT64=%ProgramW6432%"
if not defined ROOT64 set "ROOT64=%ProgramFiles%"

if defined WMS_PORT set "PORT=%WMS_PORT%"
if defined WMS_ADDR set "ADDR=%WMS_ADDR%"
if defined WMS_BASE set "WEB_BASE=%WMS_BASE%"
if defined WMS_DATA set "DATA_DIR=%WMS_DATA%"

rem Текст файла в UTF-8, поэтому консоль переводим в UTF-8. Исходную кодовую
rem страницу возвращаем на время работы ibsrv, чтобы его сообщения читались.
set "ORIG_CP="
for /f "tokens=2 delims=:" %%c in ('chcp') do set "ORIG_CP=%%c"
if defined ORIG_CP set "ORIG_CP=%ORIG_CP: =%"
chcp 65001 >nul 2>&1

rem --- Значения из .dev.env (единственный источник настроек проекта) ---
set "IB_DIR="
set "PLATFORM_DIR="
set "PLATFORM_VER="
if exist "%HERE%.dev.env" for /f "usebackq tokens=1,* delims==" %%a in ("%HERE%.dev.env") do (
    if /i "%%a"=="INFOBASE_PATH" set "IB_DIR=%%b"
    if /i "%%a"=="PLATFORM_PATH" set "PLATFORM_DIR=%%b"
    if /i "%%a"=="PLATFORM_VERSION" set "PLATFORM_VER=%%b"
)

if not "%~1"=="" set "IB_DIR=%~1"
if not "%~2"=="" set "IBSRV=%~2"

rem --- Папка файловой базы ---
if "%IB_DIR%"=="" if exist "%HERE%1Cv8.1CD" set "IB_DIR=%HERE%."
if "%IB_DIR%"=="" if exist "C:\base\WMS\1Cv8.1CD" set "IB_DIR=C:\base\WMS"
if "%IB_DIR%"=="" set /p "IB_DIR=Укажите папку с файлом 1Cv8.1CD: "
if defined IB_DIR set "IB_DIR=%IB_DIR:"=%"
if "%IB_DIR%"=="" goto :err_base
for %%d in ("%IB_DIR%") do set "IB_DIR=%%~fd"
if not exist "%IB_DIR%\1Cv8.1CD" goto :err_base
rem Завершающая обратная косая черта съела бы кавычку в аргументе.
if "%IB_DIR:~-1%"=="\" set "IB_DIR=%IB_DIR%."

rem --- ibsrv.exe: аргумент, PLATFORM_PATH из .dev.env, поиск по установленным версиям ---
if defined IBSRV set "IBSRV=%IBSRV:"=%"
if defined PLATFORM_DIR set "PLATFORM_DIR=%PLATFORM_DIR:"=%"
if "%IBSRV%"=="" if defined PLATFORM_DIR if exist "%PLATFORM_DIR%\bin\ibsrv.exe" set "IBSRV=%PLATFORM_DIR%\bin\ibsrv.exe"
if "%IBSRV%"=="" call :find_ibsrv
set "IBSRV_NAME="
if not "%IBSRV%"=="" for %%i in ("%IBSRV%") do set "IBSRV_NAME=%%~nxi"
if /i not "%IBSRV_NAME%"=="ibsrv.exe" goto :err_ibsrv
if not exist "%IBSRV%" goto :err_ibsrv
set "IBSRV_NAME="

rem --- Каталог данных сервера ---
if not exist "%DATA_DIR%\" mkdir "%DATA_DIR%" >nul 2>&1
if not exist "%DATA_DIR%\" goto :err_data

rem --- Порт ---
call :check_port
if defined PORT_PID goto :err_port

echo Автономный сервер 1С: %IBSRV%
echo База:                %IB_DIR%
echo Данные сервера:      %DATA_DIR%
echo.
echo Веб-клиент 1С:        http://%ADDR%:%PORT%%WEB_BASE%/
echo HTTP-сервис «ГолосСклада»: http://%ADDR%:%PORT%%WEB_BASE%/hs/voice/app
echo.
echo Вход в веб-клиент: «Кладовщик» (рабочее место и голосовой экран) или «Программист».
echo Окно не закрывайте. Остановка сервера - Ctrl+C в этом окне.
echo.

if defined ORIG_CP chcp %ORIG_CP% >nul 2>&1
"%IBSRV%" "--db-path=%IB_DIR%" "--data=%DATA_DIR%" --enable-http-gate "--http-address=%ADDR%" "--http-port=%PORT%" "--http-base=%WEB_BASE%"
set "RC=%ERRORLEVEL%"
if defined ORIG_CP chcp 65001 >nul 2>&1

if "%RC%"=="0" exit /b 0
echo.
echo Автономный сервер завершился с кодом %RC%.
echo Проверьте: база не открыта в Конфигураторе или другом клиенте, порт %PORT% свободен,
echo путь к базе содержит 1Cv8.1CD. Журнал: %DATA_DIR%\log-data.
echo.
pause
exit /b %RC%

:find_ibsrv
set "IBSRV="
set "IBSRV_COUNT=0"
for %%r in ("%ROOT64%\1cv8" "%ROOT86%\1cv8") do (
    if exist "%%~r\" for /d %%v in ("%%~r\*") do if exist "%%~v\bin\ibsrv.exe" (
        set "IBSRV=%%~v\bin\ibsrv.exe"
        set /a IBSRV_COUNT+=1
    )
)
if %IBSRV_COUNT% LEQ 1 exit /b 0
echo Найдено несколько версий автономного сервера, используется последняя:
for %%r in ("%ROOT64%\1cv8" "%ROOT86%\1cv8") do (
    if exist "%%~r\" for /d %%v in ("%%~r\*") do if exist "%%~v\bin\ibsrv.exe" echo   "%%~v\bin\ibsrv.exe"
)
echo Чтобы взять другую версию, передайте путь к ibsrv.exe вторым аргументом.
echo.
exit /b 0

:check_port
set "PORT_PID="
for /f "tokens=2,5" %%a in ('netstat -ano -p tcp ^| findstr /i "LISTENING"') do (
    if /i "%%~a"=="0.0.0.0:%PORT%" set "PORT_PID=%%b"
    if /i "%%~a"=="127.0.0.1:%PORT%" set "PORT_PID=%%b"
    if /i "%%~a"=="[::]:%PORT%" set "PORT_PID=%%b"
    if /i "%%~a"=="[::1]:%PORT%" set "PORT_PID=%%b"
)
exit /b 0

:err_base
echo.
echo Не найдена файловая база: в папке "%IB_DIR%" нет файла 1Cv8.1CD.
echo Укажите папку базы первым аргументом или исправьте INFOBASE_PATH в .dev.env.
echo.
pause
exit /b 1

:err_data
echo.
echo Не удалось создать каталог данных сервера: "%DATA_DIR%".
echo.
pause
exit /b 1

:err_ibsrv
echo.
echo Не найден ibsrv.exe - автономный сервер 1С.
echo.
echo В этом экземпляре платформы установлена только клиентская часть.
echo Автономный сервер (ibsrv) поставляется с серверными компонентами
echo платформы: отметьте «Сервер 1С:Предприятия (x86-64)» той же версии.
echo.
set "INSTALLER="
for %%d in ("%ProgramFiles%\1C\1CE\components" "%ROOT86%\1C\1CE\components") do (
    if exist "%%~d\" for /d %%c in ("%%~d\1c-enterprise-installer-*") do set "INSTALLER=%%~c\1ce-installer.exe"
)
if defined INSTALLER echo Установщик платформы: "%INSTALLER%"
echo Установите в нём компонент «Сервер 1С:Предприятия (x86-64)» и запустите файл снова.
if defined PLATFORM_VER echo Номер версии платформы: %PLATFORM_VER%.
echo.
echo Искал: "%ROOT64%\1cv8\*\bin\ibsrv.exe" и "%ROOT86%\1cv8\*\bin\ibsrv.exe".
echo Путь к ibsrv.exe можно передать вторым аргументом.
echo Альтернатива без установки сервера - публикация базы на Apache (docs\web-guide.md).
echo.
pause
exit /b 1

:err_port
echo.
echo Порт %PORT% уже занят.
set "PORT_PROC="
for /f "tokens=1" %%n in ('tasklist /fi "pid eq %PORT_PID%" /nh 2^>nul') do set "PORT_PROC=%%n"
if defined PORT_PROC echo Процесс: %PORT_PROC% (PID %PORT_PID%).
echo.
echo Если это уже запущенный автономный сервер, откройте http://%ADDR%:%PORT%%WEB_BASE%/
echo Для другого порта задайте его перед запуском: set WMS_PORT=8315 ^&^& start-wms-web.bat
echo.
pause
exit /b 1
