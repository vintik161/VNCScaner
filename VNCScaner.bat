@echo off
chcp 1251 >nul
setlocal enabledelayedexpansion

:: ===== НАСТРОЙКИ =====
set "SUBNET=192.168.1"
set "OUTPUT_DIR=vnc_connections"
set "IP_LIST=ip_list.txt"
set "HOST_LIST=host_list.txt"
set "VNCVIEWER=C:\Program Files\TightVNC\tvnviewer.exe"
set "PASSWORD=*PASS*"
:: =====================

if not exist "%OUTPUT_DIR%" mkdir "%OUTPUT_DIR%"

echo Сканирование сети %SUBNET%.0/24 на порт 5900...

:: Сканирование портов через PowerShell
powershell -NoProfile -ExecutionPolicy Bypass -Command "$timeout=200; $results=@(); foreach ($i in 1..254) { $ip='%SUBNET%.'+$i; $tcp=New-Object System.Net.Sockets.TcpClient; $connect=$tcp.BeginConnect($ip,5900,$null,$null); $wait=$connect.AsyncWaitHandle.WaitOne($timeout); if ($wait -and $tcp.Connected) { $results+=$ip }; $tcp.Close(); }; $results | Set-Content '%IP_LIST%'"

if not exist "%IP_LIST%" (
   echo Не найдено ни одного VNC-сервера.
   pause
   exit /b
)

echo Разрешение имён компьютеров...
type nul > "%HOST_LIST%"

for /f %%i in (%IP_LIST%) do (
    set "short_name="
    :: Получаем имя через PowerShell: если есть буквы, берём часть до первой точки, иначе оставляем как есть
    for /f "usebackq delims=" %%h in (`powershell -NoProfile -Command "$ip='%%i'; try { $hostname=[System.Net.Dns]::GetHostEntry($ip).HostName; if ($hostname -match '[a-zA-Z]') { $hostname -replace '\..*','' } else { $hostname } } catch { $ip }"`) do set "short_name=%%h"
    echo %%i;!short_name! >> "%HOST_LIST%"
)

echo Создание bat-файлов для подключения...
for /f "tokens=1,2 delims=;" %%a in (%HOST_LIST%) do (
    set "filename=%%b"
    :: Заменяем точки на подчёркивания (для безопасности, если вдруг остались)
    set "filename=!filename:.=_!"
    set "batfile=%OUTPUT_DIR%\!filename!.bat"
    (
        echo @echo off
        echo start "" "%VNCVIEWER%" %%a -password=%PASSWORD%
    ) > "!batfile!"
)

echo Готово. Bat-файлы находятся в папке "%OUTPUT_DIR%".
pause