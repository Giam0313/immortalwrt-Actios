@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"
set "FB=%~dp0fastboot.exe"
set "PHASE=preflight"
echo UZ801 V2.1 ONLY - experimental Android conversion
echo Requires temporary lk2nd 23.1 already running, a fetch-capable fastboot.exe,
echo matching GPT and low-level files, SIM removed, and a full original EDL backup.
echo Do not use the old bundled lk2nd for this procedure.
for %%F in (fastboot.exe gpt_both0.bin hyp.mbn rpm.mbn sbl1.mbn tz.mbn aboot.bin sbc_1.0_8016.bin boot.img system.img) do (
    if not exist "%%F" goto fail
    if %%~zF EQU 0 goto fail
)
powershell -NoProfile -Command "if ((Get-FileHash 'gpt_both0.bin').Hash -ne 'FD046FB9171493E46E15FA3B8FDFDAA8EC6233B19B7E5151E5E166BCF425CC0F') {exit 1}" || goto fail
call :device || goto fail
set "SER=%FOUND%"
set "OUT=nv_fetch_%RANDOM%_%RANDOM%"
mkdir "%OUT%" || goto fail
"%FB%" -s "%SER%" getvar all >"%OUT%\before.txt" 2>&1 || goto fail
findstr /c:"lk2nd:version:23.1" "%OUT%\before.txt" >nul || goto fail
findstr /c:"lk2nd:compatible:yiming,uz801-v3" "%OUT%\before.txt" >nul || goto fail
call :fetch fsc 1024 || goto fail
call :fetch fsg 1572864 || goto fail
call :fetch modemst1 1572864 || goto fail
call :fetch modemst2 1572864 || goto fail
powershell -NoProfile -Command "Get-ChildItem '%OUT%' -Filter '*.bin' | Get-FileHash -Algorithm SHA256 | Format-List | Out-File '%OUT%\SHA256.txt'" || goto fail
echo Two matching reads saved in %OUT%. Copy to a separate disk now.
echo The following conversion destroys Android and changes the partition table.
echo Native fastboot cannot read back NV on the tested new bootloader.
set "GO="
set /p "GO=Type FLASH to proceed with conversion: "
if not "%GO%"=="FLASH" exit /b 0
set "PHASE=return to original native fastboot"
"%FB%" -s "%SER%" reboot bootloader || goto fail
call :native || goto fail
set "PHASE=GPT and low-level firmware"
call :flash partition gpt_both0.bin || goto fail
call :flash hyp hyp.mbn || goto fail
call :flash rpm rpm.mbn || goto fail
call :flash sbl1 sbl1.mbn || goto fail
call :flash tz tz.mbn || goto fail
set "PHASE=NV restore"
for %%P in (fsc fsg modemst1 modemst2) do (
    call :flash %%P "%OUT%\%%P.bin" || goto fail
)
set "PHASE=remaining low-level firmware"
call :flash aboot aboot.bin || goto fail
call :flash cdt sbc_1.0_8016.bin || goto fail
"%FB%" -s "%SER%" erase boot || goto fail
"%FB%" -s "%SER%" erase rootfs || goto fail
"%FB%" -s "%SER%" reboot || goto fail
set "PHASE=new native fastboot"
call :native || goto fail
echo NV write commands succeeded, but readback is NOT verified.
echo No second lk2nd boot is attempted; the tested new aboot rejects it.
set "GO="
set /p "GO=Type SYSTEM to flash boot and rootfs despite unverified NV readback: "
if not "%GO%"=="SYSTEM" exit /b 1
set "PHASE=system flash"
call :flash boot boot.img || goto fail
"%FB%" -s "%SER%" -S 200m flash rootfs system.img || goto fail
"%FB%" -s "%SER%" reboot || goto fail
echo Flash commands completed. Verify boot, IMEI, registration and networking.
pause
exit /b 0
:device
set "N=0"
set "FOUND="
for /f "tokens=1,2" %%A in ('fastboot.exe devices') do if "%%B"=="fastboot" (
    set /a N+=1
    set "FOUND=%%A"
)
if not "%N%"=="1" exit /b 1
exit /b 0
:native
echo Manually return to native fastboot if needed, then press a key.
pause >nul
call :device || exit /b 1
if not "%FOUND%"=="%SER%" exit /b 1
"%FB%" -s "%SER%" getvar all >"%OUT%\mode_check.txt" 2>&1 || exit /b 1
findstr /i /c:"lk2nd" "%OUT%\mode_check.txt" >nul
if not errorlevel 1 exit /b 1
type "%OUT%\mode_check.txt"
set "MODE="
set /p "MODE=Type NATIVE only after confirming native fastboot: "
if not "%MODE%"=="NATIVE" exit /b 1
exit /b 0
:fetch
"%FB%" -s "%SER%" fetch %1 "%OUT%\%1.bin" || exit /b 1
"%FB%" -s "%SER%" fetch %1 "%OUT%\%1.second" || exit /b 1
powershell -NoProfile -Command "$a=[IO.File]::ReadAllBytes('%OUT%\%1.bin'); $b=[IO.File]::ReadAllBytes('%OUT%\%1.second'); if ($a.Length -ne %2 -or $b.Length -ne %2) {exit 1}; if ((Get-FileHash '%OUT%\%1.bin').Hash -ne (Get-FileHash '%OUT%\%1.second').Hash) {exit 1}; if ('%1' -ne 'fsc' -and -not ($a | Where-Object {$_ -ne 0} | Select-Object -First 1)) {exit 1}" || exit /b 1
exit /b 0
:flash
"%FB%" -s "%SER%" flash %1 "%~2"
exit /b %errorlevel%
:fail
echo ERROR in phase: %PHASE%
echo STOP. Keep all backups and logs. Do not blindly rerun.
pause
exit /b 1
