@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

REM Практическая работа: аудит клиентского компьютера. Фамилия: Потапов.
REM Скрипт собирает сведения через Get-CimInstance и анализирует список ПО.

set "SCRIPT_DIR=%~dp0"
set "REPORT=%SCRIPT_DIR%pc_report.txt"
set "TMP_DIR=%TEMP%\pc_audit_%RANDOM%"
set "APPS=%TMP_DIR%\apps_list.txt"
set "OS_FILE=%TMP_DIR%\os.txt"
set "VERSION_FILE=%TMP_DIR%\version.txt"
set "CPU_FILE=%TMP_DIR%\cpu.txt"
set "MEM_TOTAL_FILE=%TMP_DIR%\mem_total.txt"
set "MEM_FREE_FILE=%TMP_DIR%\mem_free.txt"
set "DISK_TOTAL_FILE=%TMP_DIR%\disk_total.txt"
set "DISK_FREE_FILE=%TMP_DIR%\disk_free.txt"
set "TIME_FILE=%TMP_DIR%\time.txt"
set "GROUP_FILE=%TMP_DIR%\group_matches.txt"

mkdir "%TMP_DIR%" >nul 2>&1
type nul > "%REPORT%"

call :log "ПРАКТИЧЕСКИЙ АУДИТ КЛИЕНТСКОГО КОМПЬЮТЕРА"
call :log "========================================"
call :log ""

call :log "Сбор сведений..."
call :log "Выполняется опрос системы и реестра Microsoft Windows."

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
"$ErrorActionPreference='Stop'; try { $cim=[System.Console]::OutputEncoding=[System.Text.Encoding]::UTF8; $now=Get-Date; Set-Content -LiteralPath $env:TIME_FILE -Value $now.ToString('dd.MM.yyyy HH:mm:ss') -Encoding UTF8 } catch { }; ^
$os=$null; $cpu=$null; $disk=$null; ^
try { $os=Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop; Set-Content -LiteralPath $env:OS_FILE -Value ([string]$os.Caption).Trim() -Encoding UTF8; Set-Content -LiteralPath $env:VERSION_FILE -Value ([string]$os.Version).Trim() -Encoding UTF8; Set-Content -LiteralPath $env:MEM_TOTAL_FILE -Value ([math]::Floor([double]$os.TotalVisibleMemorySize/1MB).ToString()) -Encoding UTF8; Set-Content -LiteralPath $env:MEM_FREE_FILE -Value ([math]::Floor([double]$os.FreePhysicalMemory/1MB).ToString()) -Encoding UTF8 } catch { }; ^
try { $cpu=Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop | Select-Object -First 1; Set-Content -LiteralPath $env:CPU_FILE -Value ([string]$cpu.Name).Trim() -Encoding UTF8 } catch { }; ^
try { $disk=Get-CimInstance -ClassName Win32_LogicalDisk -Filter \"DeviceID='C:'\" -ErrorAction Stop | Select-Object -First 1; Set-Content -LiteralPath $env:DISK_TOTAL_FILE -Value ([math]::Floor([double]$disk.Size/1GB).ToString()) -Encoding UTF8; Set-Content -LiteralPath $env:DISK_FREE_FILE -Value ([math]::Floor([double]$disk.FreeSpace/1GB).ToString()) -Encoding UTF8 } catch { }; ^
$programs=[System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase); ^
foreach($registryPath in @('Software\Microsoft\Windows\CurrentVersion\Uninstall','Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall')) { try { $key=[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($registryPath); if($null -ne $key) { foreach($subkeyName in $key.GetSubKeyNames()) { try { $subkey=$key.OpenSubKey($subkeyName); $displayName=$subkey.GetValue('DisplayName'); if(-not [string]::IsNullOrWhiteSpace($displayName)) { [void]$programs.Add($displayName.Trim()) }; $subkey.Dispose() } catch { } }; $key.Dispose() } } catch { } }; ^
$programList=@($programs); [Array]::Sort($programList,[System.StringComparer]::CurrentCultureIgnoreCase); Set-Content -LiteralPath $env:APPS -Value $programList -Encoding UTF8"
if errorlevel 1 (
    call :log "Опрос системы завершился с ошибкой. Неполученные сведения будут отмечены в отчёте."
)

set "time_value="
set "os_value="
set "version_value="
set "cpu_value="
set "mem_total="
set "mem_free="
set "disk_total="
set "disk_free="

if exist "%TIME_FILE%" set /p time_value=<"%TIME_FILE%"
if exist "%OS_FILE%" set /p os_value=<"%OS_FILE%"
if exist "%VERSION_FILE%" set /p version_value=<"%VERSION_FILE%"
if exist "%CPU_FILE%" set /p cpu_value=<"%CPU_FILE%"
if exist "%MEM_TOTAL_FILE%" set /p mem_total=<"%MEM_TOTAL_FILE%"
if exist "%MEM_FREE_FILE%" set /p mem_free=<"%MEM_FREE_FILE%"
if exist "%DISK_TOTAL_FILE%" set /p disk_total=<"%DISK_TOTAL_FILE%"
if exist "%DISK_FREE_FILE%" set /p disk_free=<"%DISK_FREE_FILE%"

if not defined time_value set "time_value=Время получить не удалось"
if not defined os_value set "os_value=Данные получить не удалось"
if not defined version_value set "version_value=Данные получить не удалось"
if not defined cpu_value set "cpu_value=Данные получить не удалось"
if not defined mem_total set "mem_total=Данные получить не удалось"
if not defined mem_free set "mem_free=Данные получить не удалось"
if not defined disk_total set "disk_total=Данные получить не удалось"
if not defined disk_free set "disk_free=Данные получить не удалось"

call :log "Дата и время формирования: %time_value%"
call :log ""
call :log "ДАННЫЕ О КОМПЬЮТЕРЕ"
call :log "-------------------"
call :log "Операционная система: %os_value%"
call :log "Версия: %version_value%"
call :log "Процессор: %cpu_value%"
call :log "Всего памяти: %mem_total% ГБ"
call :log "Свободно памяти: %mem_free% ГБ"
call :log "Диск C:, общий размер: %disk_total% ГБ"
call :log "Диск C:, свободно: %disk_free% ГБ"
call :log ""

call :log "Сортировка и проверка списка установленных программ..."
if exist "%APPS%" (
    call :log "Список установленных программ сохранён во временном файле и готов к анализу."
) else (
    call :log "Список установленных программ получить не удалось."
)

call :log ""
call :log "УСТАНОВЛЕННОЕ ПРОГРАММНОЕ ОБЕСПЕЧЕНИЕ"
call :log "--------------------------------------"
if exist "%APPS%" (
    for /f "usebackq delims=" %%A in ("%APPS%") do call :log "%%A"
) else (
    call :log "Данные не получены"
)

call :log ""
call :log "РЕКОМЕНДАЦИИ ПО НЕДОСТАЮЩЕМУ БАЗОВОМУ ПО"
call :log "-----------------------------------------"
call :log "Базовые категории: офисный пакет или текстовый редактор, браузер, PDF-ридер,"
call :log "архиватор и антивирус. Эти категории выбраны для типовой офисной работы."

set "BASIC_CHECKED=5"
set "RECOMMENDATIONS=0"

REM Поиск офисного пакета или текстового редактора.
set "FOUND="
if exist "%APPS%" for /f "usebackq delims=" %%A in (`findstr /i /c:"Office" /c:"LibreOffice" /c:"OpenOffice" /c:"МойОфис" /c:"Microsoft Word" "%APPS%" 2^>nul`) do if not defined FOUND set "FOUND=%%A"
if defined FOUND (
    call :log "Офисный пакет ^/ текстовый редактор: выполнено. Найдено: !FOUND!"
) else (
    call :log "Офисный пакет или текстовый редактор не обнаружен. Рекомендуется установить LibreOffice или Microsoft Office."
    set /a RECOMMENDATIONS+=1
)

REM Поиск браузера. Edge отмечается отдельно как компонент системы.
set "FOUND="
if exist "%APPS%" for /f "usebackq delims=" %%A in (`findstr /i /c:"Chrome" /c:"Firefox" /c:"Edge" /c:"Яндекс" "%APPS%" 2^>nul`) do if not defined FOUND set "FOUND=%%A"
if defined FOUND (
    echo(!FOUND!| findstr /i "Edge" >nul
    if errorlevel 1 (
        call :log "Браузер: выполнено. Найдено: !FOUND!"
    ) else (
        call :log "Браузер Edge обнаружен как компонент системы: наличие не подтверждает настроенное рабочее место."
    )
) else (
    call :log "Браузер не обнаружен среди дополнительно установленных приложений. Рекомендуется проверить Chrome, Firefox или Яндекс.Браузер."
    set /a RECOMMENDATIONS+=1
)

REM Поиск PDF-ридера.
set "FOUND="
if exist "%APPS%" for /f "usebackq delims=" %%A in (`findstr /i /c:"Acrobat" /c:"Foxit" /c:"SumatraPDF" "%APPS%" 2^>nul`) do if not defined FOUND set "FOUND=%%A"
if defined FOUND (
    call :log "PDF-ридер: выполнено. Найдено: !FOUND!"
) else (
    call :log "PDF-ридер не обнаружен. Для просмотра договоров и инструкций рекомендуется установить SumatraPDF или Foxit PDF Reader."
    set /a RECOMMENDATIONS+=1
)

REM Поиск архиватора.
set "FOUND="
if exist "%APPS%" for /f "usebackq delims=" %%A in (`findstr /i /c:"7-Zip" /c:"WinRAR" /c:"WinZip" "%APPS%" 2^>nul`) do if not defined FOUND set "FOUND=%%A"
if defined FOUND (
    call :log "Архиватор: выполнено. Найдено: !FOUND!"
) else (
    call :log "Не обнаружен архиватор. Для работы с вложениями в почте рекомендуется установить 7-Zip или WinRAR."
    set /a RECOMMENDATIONS+=1
)

REM Поиск антивируса.
set "FOUND="
if exist "%APPS%" for /f "usebackq delims=" %%A in (`findstr /i /c:"Defender" /c:"Kaspersky" /c:"ESET" /c:"Dr.Web" "%APPS%" 2^>nul`) do if not defined FOUND set "FOUND=%%A"
if defined FOUND (
    call :log "Антивирус: выполнено. Найдено: !FOUND!"
) else (
    call :log "Антивирус не обнаружен. Рекомендуется проверить Защитник Windows или установить корпоративно согласованный антивирус."
    set /a RECOMMENDATIONS+=1
)

call :log ""
call :log "РЕКОМЕНДАЦИИ ПО ПО ДЛЯ ДОПОЛНИТЕЛЬНОЙ ПРОВЕРКИ"
call :log "------------------------------------------------"
call :log "Следующие результаты не являются указанием к удалению."
call :log "Проверка нужна, чтобы учитывать согласованные руководством и специальные задачи."

REM Игровое ПО.
type nul > "%GROUP_FILE%"
if exist "%APPS%" findstr /i /c:"Steam" /c:"Epic Games" /c:"GOG" /c:"Origin" /c:"Ubisoft Connect" /c:"Battle.net" /c:"Riot" /c:"game" /c:"gaming" "%APPS%" > "%GROUP_FILE%" 2>nul
call :log "Игровые платформы и ПО:"
set "HAS_GROUP="
for /f "usebackq delims=" %%A in ("%GROUP_FILE%") do (
    set "HAS_GROUP=1"
    call :log "  - %%A"
)
if not defined HAS_GROUP (
    call :log "  Не найдено."
) else (
    set /a RECOMMENDATIONS+=1
)

REM Торрент-клиенты.
type nul > "%GROUP_FILE%"
if exist "%APPS%" findstr /i /c:"torrent" /c:"uTorrent" /c:"BitTorrent" /c:"qBittorrent" /c:"Vuze" "%APPS%" > "%GROUP_FILE%" 2>nul
call :log "Торрент-клиенты и файлообмен:"
set "HAS_GROUP="
for /f "usebackq delims=" %%A in ("%GROUP_FILE%") do (
    set "HAS_GROUP=1"
    call :log "  - %%A"
)
if not defined HAS_GROUP (
    call :log "  Не найдено."
) else (
    call :log "  Рекомендуется проверить необходимость и сетевую политику."
    set /a RECOMMENDATIONS+=1
)

REM Мессенджеры.
type nul > "%GROUP_FILE%"
if exist "%APPS%" findstr /i /c:"Discord" /c:"Telegram" /c:"WhatsApp" /c:"Viber" /c:"Skype" "%APPS%" > "%GROUP_FILE%" 2>nul
call :log "Мессенджеры и личное общение:"
set "HAS_GROUP="
for /f "usebackq delims=" %%A in ("%GROUP_FILE%") do (
    set "HAS_GROUP=1"
    call :log "  - %%A"
)
if not defined HAS_GROUP (
    call :log "  Не найдено."
) else (
    call :log "  Рекомендуется проверить соответствие корпоративному стандарту."
    set /a RECOMMENDATIONS+=1
)

REM Развлечения и оформление.
type nul > "%GROUP_FILE%"
if exist "%APPS%" findstr /i /c:"Wallpaper Engine" /c:"OBS" /c:"Soundpad" /c:"Media Player" /c:"Mediaplayer" /c:"VLC" "%APPS%" > "%GROUP_FILE%" 2>nul
call :log "Инструменты развлечений и оформления:"
set "HAS_GROUP="
for /f "usebackq delims=" %%A in ("%GROUP_FILE%") do (
    set "HAS_GROUP=1"
    call :log "  - %%A"
)
if not defined HAS_GROUP (
    call :log "  Не найдено."
) else (
    call :log "  Рекомендуется проверить наличие стандартного проигрывателя и целесообразность ПО."
    set /a RECOMMENDATIONS+=1
)

call :log ""
call :log "ИТОГ"
call :log "----"
call :log "Проверено категорий базового ПО: %BASIC_CHECKED%"
call :log "Выдано рекомендаций к проверке: %RECOMMENDATIONS%"
call :log "Отчёт сохранён: %REPORT%"
call :log ""
call :log "Временные файлы удаляются перед завершением работы."

for %%F in ("%APPS%" "%OS_FILE%" "%VERSION_FILE%" "%CPU_FILE%" "%MEM_TOTAL_FILE%" "%MEM_FREE_FILE%" "%DISK_TOTAL_FILE%" "%DISK_FREE_FILE%" "%TIME_FILE%" "%GROUP_FILE%") do if exist %%~F del /q "%%~F" >nul 2>&1
if exist "%TMP_DIR%" rd "%TMP_DIR%" >nul 2>&1

pause
exit /b 0

:log
REM Пустая строка передаётся как аргумент "" и выводится конструкцией echo(.
echo(%~1
echo(%~1>>"%REPORT%"
exit /b
