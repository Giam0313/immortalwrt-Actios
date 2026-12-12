# UZ801 定制固件

## 刷机方式

公开固件统一由 GitHub Actions 编译，不导入用户自己的原厂基带或 NV 数据。
沿用上游刷机包结构：将对应机型的 boot.img 和 system.img 放入刷机脚本目录。
已转换分区的设备使用“一键升级补丁.bat”；原厂 Android 首刷使用单独的 UZ801 专用流程，不能混用。

用户必须自行保存原厂完整备份。fsc、fsg、modemst1、modemst2 属于设备 NV 数据，与 modem.mdt、modem.b*、mba.mbn 等基带程序不是同一类文件。
仅使用本机备份，不使用其他设备的 NV。不要上传这些文件到 GitHub。

后续计划：在下载后的本地刷机包中提供 modem_original 目录及校验/导入工具，用户自行放入本机基带。实际导入目标和镜像格式仍待确认；目前复制文件不会自动替换基带，也不要直接把这些文件刷入 NV 分区。

## 已检查的原厂基带参考

本机 B03 的 modem_original.7z 包含 22 个文件：mba.mbn、modem.mdt、modem.b{00,01,02,03,04,05,08,10,11,13,14,15,16,17,18,19,22,23,24,25}。

- 大小：21924588 bytes
- SHA-256：`065caf6f1704b8638fbfddb38b6303c258fbee3338063d04450d7432f43570df`
- B03 是本机原厂来源记录，不是签名认证，也不是其他设备的强制版本。

## 定制状态

基带初始化及 LED 默认配置位于 files/etc/uci-defaults/99-uz801-custom，开机 LED 同步位于 files/etc/rc.local。
上游参考版本：7fe583d96eabe34efdc2f764a6f413a56e687eca。
本地基带导入与完整编译、实机验证仍待完成。
