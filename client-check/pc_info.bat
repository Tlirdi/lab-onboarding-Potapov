@echo off
chcp 65001 >nul
setlocal
set "REPORT=%~dp0pc_report.txt"

REM Практическая работа: диагностика клиентского компьютера. Фамилия: Потапов. Дата: 12.12.2026.
REM Операционная система и версия получаются из класса Win32_OperatingSystem.
REM Название процессора берётся из Win32_Processor, сведения о диске — из Win32_LogicalDisk.
REM Объёмы памяти и диска переводятся в гигабайты с округлением вниз.
REM Список программ собирается по DisplayName из обоих разделов Uninstall реестра.
REM Один и тот же сформированный список выводится на экран и сохраняется в отчёт.
REM В конце кратко повторяются первые строки, чтобы сведения оставались видны перед pause.
powershell.exe -NoProfile -Command ^
"$ErrorActionPreference = 'Stop'; ^
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; ^
$os = Get-CimInstance Win32_OperatingSystem; ^
$cpu = Get-CimInstance Win32_Processor; ^
$disk = Get-CimInstance Win32_LogicalDisk -Filter 'DeviceID=''C:'''; ^
$totalMemory = [math]::Floor($os.TotalVisibleMemorySize / 1MB); ^
$freeMemory = [math]::Floor($os.FreePhysicalMemory / 1MB); ^
$diskSize = [math]::Floor($disk.Size / 1GB); ^
$diskFree = [math]::Floor($disk.FreeSpace / 1GB); ^
$programs = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase); ^
foreach ($registryPath in @('Software\Microsoft\Windows\CurrentVersion\Uninstall', 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall')) { $key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($registryPath); if ($null -ne $key) { foreach ($subkeyName in $key.GetSubKeyNames()) { $subkey = $key.OpenSubKey($subkeyName); $displayName = $subkey.GetValue('DisplayName'); if (-not [string]::IsNullOrWhiteSpace($displayName)) { [void]$programs.Add($displayName.Trim()) }; $subkey.Dispose() }; $key.Dispose() } }; ^
$programList = [string[]]@($programs); ^
[Array]::Sort($programList, [System.StringComparer]::CurrentCultureIgnoreCase); ^
$lines = [System.Collections.Generic.List[string]]::new(); ^
$lines.Add('Диагностика компьютера'); ^
$lines.Add('======================'); ^
$lines.Add(''); ^
$lines.Add('Операционная система'); ^
$lines.Add('Название: ' + $os.Caption); ^
$lines.Add('Версия: ' + $os.Version); ^
$lines.Add(''); ^
$lines.Add('Процессор'); ^
$lines.Add($cpu[0].Name); ^
$lines.Add(''); ^
$lines.Add('Оперативная память'); ^
$lines.Add('Всего памяти: ' + $totalMemory + ' ГБ'); ^
$lines.Add('Свободно памяти: ' + $freeMemory + ' ГБ'); ^
$lines.Add(''); ^
$lines.Add('Диск C'); ^
$lines.Add('Общий размер: ' + $diskSize + ' ГБ'); ^
$lines.Add('Свободно: ' + $diskFree + ' ГБ'); ^
$lines.Add(''); ^
$lines.Add('Установленные программы'); ^
$lines.Add('-----------------------'); ^
if ($programList.Count -eq 0) { $lines.Add('Установленные программы не найдены.') } else { foreach ($program in $programList) { $lines.Add($program) } }; ^
$lines.Add(''); ^
$lines.Add('Отчёт сохранён'); ^
Set-Content -LiteralPath $env:REPORT -Value $lines.ToArray() -Encoding UTF8; ^
Write-Output $lines.ToArray(); ^
for ($index = 0; $index -lt [math]::Min(30, $lines.Count); $index++) { Write-Output $lines[$index] }; ^
Write-Output 'Отчёт сохранён'"
if errorlevel 1 (
    echo Не удалось собрать сведения о компьютере.
    pause
    exit /b 1
)
pause
