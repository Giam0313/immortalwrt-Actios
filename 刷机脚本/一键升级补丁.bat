@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
title OpenWrt 安全升级
cd /d "%~dp0"
echo 此脚本仅用于已完成分区转换的 OpenWrt/Linux 设备。
echo 不适用于原厂 Android 首刷。不修改 GPT、NV、基带分区。
echo rootfs 将被覆盖，请先备份配置。
for %%F in (fastboot.exe boot.img system.img) do (
    if not exist "%%F" (
        echo 缺少文件 %%F
        goto fail
    )
    if %%~zF EQU 0 goto fail
)
echo 请手动将设备进入 fastboot 模式，仅连接一台设备。
set "SERIAL="
set /a COUNT=0
for /f "tokens=1,2" %%A in ('fastboot.exe devices') do (
    if /i "%%B"=="fastboot" (
        set "SERIAL=%%A"
        set /a COUNT+=1
    )
)
if not "%COUNT%"=="1" (
    echo 必须且只能连接一台 fastboot 设备。
    goto fail
)
echo 设备序列号: %SERIAL%
fastboot.exe -s "%SERIAL%" getvar product
fastboot.exe -s "%SERIAL%" getvar partition-size:boot
fastboot.exe -s "%SERIAL%" getvar partition-size:rootfs
echo 请确认设备已经完成分区转换，且固件型号匹配。
set "CONFIRM="
set /p "CONFIRM=输入 UPGRADE 确认覆盖系统: "
if not "%CONFIRM%"=="UPGRADE" goto cancel
fastboot.exe -s "%SERIAL%" flash boot boot.img || goto fail
fastboot.exe -s "%SERIAL%" -S 200m flash rootfs system.img || goto fail
fastboot.exe -s "%SERIAL%" reboot || goto fail
echo 刷写命令全部成功，请等待设备启动并验证功能。
pause
exit /b 0
:cancel
echo 已取消。
pause
exit /b 0
:fail
echo 操作失败或检查未通过。停止后续操作，不自动重启。
pause
exit /b 1
