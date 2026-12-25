---
name: android-battery-optimizer
description: >-
  Optimizes Android standby battery drain, fixes MT6877 Passport M1 black-screen / stuck boot
  animation deadlock by silencing ttyS0 UART printk (console_sem starvation), auto-reprobes
  camera HAL after USB-attached reboot, fixes ROMs with Doze/AppStandby disabled by default
  (AutoPowerModesOverlay), fixes carrier 2G/3G/5G search drain, eliminates large-subnet Wi-Fi
  mDNS & dual-namespace adaptive connectivity wakeups while preserving WeChat/IM real-time push,
  cleans Google multi-account syncs & orphaned SyncManagerJob periodic tasks, isolates continuous
  accelerometer leaks (KeyMapper/WeChat/Spotify) with a zero-wakelock Magisk guard, restores
  classic BlackBerry 4-dot status bar icon, and fixes MTK IMS/VoLTE crashes & proxy-relay 90s
  keepalive wakeups when switching between VPN (FlClash) and Wi-Fi.
---

# Passport M1 极限待机省电优化器 + 黑屏死锁根治 + IMS/VoLTE 修复 + 黑莓四点图标套件 (v1.6)

本 Skill 提供经过实机长时验证的 **Passport M1（适配官方 Google 融合版 `PASSPORT-M1-V1.3-user` / `Hub-M1-Google` 与 LineageOS）及通用 Android 10–15 待机极限省电方案（保微信秒推）**、**MT6877 串口 `printk` 黑屏死锁根治与 USB 拔线相机自愈**、**联发科 VPN/Wi-Fi 切网 IMS/VoLTE 崩溃修复与 FlClash 白名单降唤醒**，以及 **黑莓经典四点状态栏图标 + 永久 Doze Magisk 一体化模块**。

实测效果：
- **黑屏死锁与卡开机动画根治 (v1.6)**：现场 `/proc/604/stack` 与对照实验 `cat /proc/consoles` 实锤 `PASSPORT-M1-V1.3-user` 误开 `ttyS0` 串口 `printk`（`disable_uart=0`, `printk=7 4 1 7`），刷屏饿死内核全局锁 `console_sem` 导致 `hwcomposer` 在亮/息屏 `FBIOBLANK`（`do_fb_ioctl -> down(&console_sem)`）永久卡死。`service.sh` 的 `silence_uart_printk()` 在开机最早阶段与 5 分钟守卫中强制写入 `printk=1 4 1 7`、`disable_uart=1`、`/proc/mtprintk=0`，现场 3 秒免重启解冻、连续 7.5 小时及冷重启零复发。
- **USB 重启相机自动重探自愈 (v1.6)**：`service.sh` 检测到插着 USB 重启导致 `camera_count=0` 时，后台挂起轻量监听并在拔线稳定 2 秒后自动重启 `camerahalserver` 恢复双摄，无需二次重启。
- **待机续航与 Doze 永久开启**：在 Passport M1（天玑 900 / 5090mAh）连续 **42 小时**混合实测平均 **0.928%/小时**；在 `Hub-M1-Google` 正式版上通过 `AutoPowerModesOverlay.apk`（`config_enableAutoPowerModes=true`）+ `dumpsys deviceidle enable all` + `device_config set_sync_disabled_for_tests persistent` 根治系统默认关闭 Doze 问题，Deep Doze 占比达 93.5%，纯息屏低至 `1.55%/h`（34~41 分钟/1%），机身稳居 `24.3°C ~ 28°C`。
- **黑莓经典四点状态栏图标（Magisk 无系统模块）**：[`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip) 集成 `BlackBerryStatusIcon.apk` + `BlackBerrySlotOverlay.apk` + 权限/hiddenapi 配置，无需修改 `/system` 分区即可无痛还原右上角经典黑莓四点图标。
- **VPN/Wi-Fi 切网 IMS 崩溃根治 + 90s 中转心跳白名单治理 (v1.6)**：`scripts/fix_vpn_wifi_ims.sh` 兼容 Magisk v31.1 `/debug_ramdisk/su`，采用安全 `awk` 字面量切片替换 + XML 校验回滚，排除 `UID 1001`（消除 `WifiPdnHandler` `ClassCastException`）、写入 `disable-keep-alive: true`，并新增可选 `VPN_MODE=whitelist`（`acceptSelected` 仅放行海外/Google/AI/邮件同步应用），显著压降机场中转 90s TCP Keepalive 引发的 `IRQ 276 wlan0` 无锁唤醒。
- **双命名空间 Wi-Fi 治理 + 残留周期同步清理 + AI/工具后台压制 + 零唤醒锁硬件守卫**：双写 `global`/`secure` `adaptive_connectivity_enabled=0`、停 `mdnsd` 清除组播；禁用 GMS `location.reporting` 4 组件与残留 `SyncManagerJob`；限制 `Grok`、`ChatGPT`、`Facebook Aura`、`DevCheck`、`Icon Pack Studio` 后台（支持 `RESTRICT_GOOGLE_BG=0` 保留 Play Integrity）；`service.sh` 以 `setsid` 运行 `CLOCK_MONOTONIC` 零唤醒锁守卫，隔离 `KeyMapper` / 微信 / `Spotify` 加速度计泄漏并在解锁后复写外置合并存储应用的 Doze 白名单。

---

## 🛠️ 脚本与模块清单

| 文件路径 | 功能描述 |
| :--- | :--- |
| [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip) | **Magisk 一体化刷机包 (v1.6)**：黑莓四点图标 + 永久 Doze 叠加层 (`AutoPowerModesOverlay.apk`) + MT6877 串口 `printk` 防黑屏静默 + USB 拔线相机自动重探 + 开机锁 4G / Doze / `mdnsd` / 白名单与零唤醒锁守卫 (`service.sh`) |
| [`scripts/optimize.sh`](./scripts/optimize.sh) | **一键综合省电优化 (v1.6)**：4G 锁、Doze 启用与防重置锁、双命名空间 Wi-Fi 抑制与 mDNS 清理、Google 多账号与残留 `JobScheduler` 清理、AI/工具/社交后台压制、串口 `printk` 即时静默与 KeyMapper/微信/Spotify 传感器隔离 |
| [`scripts/fix_vpn_wifi_ims.sh`](./scripts/fix_vpn_wifi_ims.sh) | **VPN/Wi-Fi 切换 IMS 崩溃专项修复 (v1.6)**：解除 VPN 后台受限、安全写入 `FlClash` 排除 `UID 1001` + `disable-keep-alive: true`（支持默认绕过模式及 `VPN_MODE=whitelist` 白名单降唤醒模式）、唤醒 `MtkDynamicImsService` |
| [`scripts/diagnose.sh`](./scripts/diagnose.sh) | **电量与稳定性诊断工具 (v1.6)**：检测 Doze 总开关、SIM 0 制式、MT6877 串口 `printk` 防黑屏状态、相机 HAL 设备数、`secure.adaptive`、`MBO_OCE` 踢线、黑莓四点、守卫 PID、组播与硬件激活传感器 |
| [`scripts/restore.sh`](./scripts/restore.sh) | **一键还原脚本 (v1.6)**：解除 `DeviceConfig` 锁定、停止传感器与相机恢复守卫并恢复所有省电参数、传感器状态、已禁用组件与后台限制 |

---

## 🔬 核心机制速查

### 1. 极限省电与防黑屏优化 (v1.6，保微信推送 & VPN)
```bash
adb push scripts/optimize.sh /data/local/tmp/
# 如常开 VPN 且需保留 Play Integrity (如 X/Twitter 登录)，推荐传 RESTRICT_GOOGLE_BG=0
adb shell "RESTRICT_GOOGLE_BG=0 PRIMARY_GOOGLE_ACCOUNT='your_main@gmail.com' sh /data/local/tmp/optimize.sh"
```

### 2. VPN <-> Wi-Fi 切换 IMS/VoLTE 修复与白名单降唤醒 (v1.6)
```bash
adb push scripts/fix_vpn_wifi_ims.sh /data/local/tmp/
# 默认绕过模式（排除 UID 1001 + 国内 IM）：
adb shell "sh /data/local/tmp/fix_vpn_wifi_ims.sh"
# 白名单省电模式（仅海外/Google/AI/邮件应用走 VPN，抑制中转 90s 保活唤醒）：
adb shell "VPN_MODE=whitelist sh /data/local/tmp/fix_vpn_wifi_ims.sh"
```

### 3. 生效验证指标
- `/proc/sys/kernel/printk` 为 `1 4 1 7` 且 `/sys/module/mtk_printk_ctrl/parameters/disable_uart` 为 `1`；
- `dumpsys media.camera` 设备数 `>= 1`（正常为 `2`）；
- `dumpsys deviceidle enabled all` 返回 `1`，`device_config is_sync_disabled_for_tests` 返回 `true`，`inactive_to=60000`；
- `cmd phone get-allowed-network-types-for-users -s 0` 不包含 `NR`；
- `settings get secure adaptive_connectivity_enabled` 返回 `0`，`ip maddr show dev wlan0` 不含 `224.0.0.251` 与 `ff02::fb`；
- 息屏时 `dumpsys sensorservice` 顶层 `Active sensors:` 硬件激活列表为空，且 `--guard-loop` 守卫进程在线；
- `dumpsys connectivity` 中 VPN (`tun0`) 的 `Uids` 已排除 `UID 1001`，`ccmni0` IMS 专网为 `CONNECTED & VALIDATED`。
