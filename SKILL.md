---
name: android-battery-optimizer
description: >-
  Optimizes Android standby battery drain, fixes ROMs with Doze/AppStandby disabled by default
  (AutoPowerModesOverlay), fixes carrier 2G/3G/5G search drain, eliminates large-subnet Wi-Fi
  mDNS & dual-namespace adaptive connectivity wakeups while preserving WeChat/IM real-time push,
  cleans Google multi-account syncs & orphaned SyncManagerJob periodic tasks, isolates continuous
  accelerometer leaks (KeyMapper/WeChat/Spotify) with a zero-wakelock Magisk guard, restores
  classic BlackBerry 4-dot status bar icon, and fixes MTK IMS/VoLTE crashes when switching
  between VPN (FlClash) and Wi-Fi.
---

# Passport M1 极限待机省电优化器 + IMS/VoLTE 修复 + 黑莓四点图标套件 (v1.5)

本 Skill 提供经过实机长时验证的 **Passport M1（适配官方 Google 融合版 `Hub-M1-Google` 与 LineageOS）及通用 Android 10–15 待机极限省电方案（保微信秒推）**、**联发科 VPN/Wi-Fi 切网 IMS/VoLTE 崩溃一键修复**，以及 **黑莓经典四点状态栏图标 + 永久 Doze Magisk 一体化模块**。

实测效果：
- **待机续航**：在雷火 Passport M1（天玑 900 / 5090mAh）连续 **42 小时** 混合实测中平均仅 **0.928%/小时**（连续 20 个 1% 阶梯达 **60 ~ 66 分钟/1%**）；v1.5 在 `Hub-M1-Google` 正式版上定位并根治了系统默认关闭 Doze（`mLightEnabled=false / mDeepEnabled=false` 导致纯息屏 `~2.93%/h`）的核心隐性问题，部署 `AutoPowerModesOverlay.apk` + `service.sh` 后实机 68 秒息屏即自动进入 `mLightState=IDLE` / `mState=IDLE_PENDING`，机身稳居 `24.3°C ~ 28°C`。
- **Doze 永久开启 + 防重置锁 (v1.5)**：静态 RRO 叠加层 `AutoPowerModesOverlay.apk` 将 `framework-res` 的 `config_enableAutoPowerModes` 设为 `true`，配合 `service.sh` 开机执行 `dumpsys deviceidle enable all` 与 `device_config set_sync_disabled_for_tests persistent`，确保新 ROM 重启后 Doze 与 App Standby 均原生启用且不被 GMS Phenotype 重置。
- **黑莓经典四点状态栏图标（Magisk 无系统模块）**：[`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip) 集成 `BlackBerryStatusIcon.apk` + `BlackBerrySlotOverlay.apk` + 权限/hiddenapi 配置，无需修改 `/system` 分区即可无痛还原右上角经典黑莓四点图标。
- **VPN/Wi-Fi 切网 IMS 崩溃根治 + FlClash 4G 省电 (v1.5)**：`scripts/fix_vpn_wifi_ims.sh` 自动兼容 Magisk v31.1 `/debug_ramdisk/su`，改用安全 `awk` 字面量切片替换 + XML 完整性校验与 `.bak` 自动回滚（杜绝 `sed` 展开 `&quot;` 破坏 XML 的风险），自动排除 `UID 1001`（消除 `WifiPdnHandler` `VpnTransportInfo cannot be cast to WifiInfo` 崩溃）、绕过微信/搜狗/墨迹天气并写入 `disable-keep-alive: true`，任意顺序开关 VPN 与 Wi-Fi 均 0 崩溃、VoLTE 全程在线。
- **双命名空间 Wi-Fi 治理 + 残留周期同步清理 + AI/社交后台压制 (v1.5)**：双写 `global` 与 `secure` 命名空间的 `adaptive_connectivity_enabled=0`、开启 `wifi_suspend_optimizations_enabled=1`、停用 `mdnsd` 与打印发现服务清除 `wlan0` mDNS 组播；禁用 GMS `location.reporting` 4 个组件并自动 `cmd jobscheduler cancel` 清理残留 24h `SyncManagerJob`；新增对 `ai.x.grok`、`ai.x.grok.bot`、`com.openai.chatgpt`、`com.facebook.aura` 的后台/唤醒锁限制（支持 `RESTRICT_GOOGLE_BG=0` 保留 Play Integrity）。
- **常驻加速度计隔离 + `setsid` 零唤醒锁硬件守卫 (v1.5)**：覆盖 `KeyMapper`、微信及 `Spotify` 后台 `OrientationEventListener` 泄漏；`service.sh` 以 `setsid` 启动 `CLOCK_MONOTONIC` 周期守卫（深睡不唤醒 CPU），仅当硬件 `Active sensors:` 真正激活 `ACCELEROMETER` 且微信/Spotify 不在前台时介入 `active → idle` 隔离。

---

## 🛠️ 脚本与模块清单

| 文件路径 | 功能描述 |
| :--- | :--- |
| [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip) | **Magisk 一体化刷机包 (v1.5)**：黑莓四点图标 + 永久 Doze 叠加层 (`AutoPowerModesOverlay.apk`) + 开机锁 4G / Doze / `mdnsd` / FlClash 白名单与零唤醒锁传感器守卫 (`service.sh`) |
| [`scripts/optimize.sh`](./scripts/optimize.sh) | **一键综合省电优化 (v1.5)**：4G 锁、Doze 启用与防重置锁、双命名空间 Wi-Fi 抑制与 mDNS 清理、Google 多账号与残留 `JobScheduler` 清理、AI/社交后台压制、KeyMapper/微信/Spotify 传感器隔离 |
| [`scripts/fix_vpn_wifi_ims.sh`](./scripts/fix_vpn_wifi_ims.sh) | **VPN/Wi-Fi 切换 IMS 崩溃专项修复 (v1.5)**：解除 VPN 后台受限、安全写入 `FlClash` 排除 `UID 1001` + 国内 IM 直连 + `disable-keep-alive: true`、唤醒 `MtkDynamicImsService` |
| [`scripts/diagnose.sh`](./scripts/diagnose.sh) | **电量健康诊断工具 (v1.5)**：检测 Doze 总开关 (`enabled all/deep/light`)、SIM 0 4G/5G 制式、`secure.adaptive`、企业 Wi-Fi `MBO_OCE` 踢线计数、黑莓四点、守卫 PID、组播与硬件激活传感器 |
| [`scripts/restore.sh`](./scripts/restore.sh) | **一键还原脚本 (v1.5)**：解除 `DeviceConfig` 锁定、停止传感器守卫并恢复所有省电参数、传感器状态、已禁用组件与后台限制 |

---

## 🔬 核心机制速查

### 1. 极限省电优化 (v1.5，保微信推送 & VPN)
```bash
adb push scripts/optimize.sh /data/local/tmp/
# 如常开 VPN 且需保留 Play Integrity (如 X/Twitter 登录)，推荐传 RESTRICT_GOOGLE_BG=0
# 可选传入 PRIMARY_GOOGLE_ACCOUNT 仅保留主账号通讯录/日历/Tasks/Gmail 自动同步
adb shell "RESTRICT_GOOGLE_BG=0 PRIMARY_GOOGLE_ACCOUNT='your_main@gmail.com' sh /data/local/tmp/optimize.sh"
```

### 2. VPN <-> Wi-Fi 切换导致 IMS/VoLTE 错误一键修复 (v1.5)
```bash
adb push scripts/fix_vpn_wifi_ims.sh /data/local/tmp/
adb shell "sh /data/local/tmp/fix_vpn_wifi_ims.sh"
```

### 3. 生效验证指标
- `dumpsys deviceidle enabled all` 返回 `1`，`device_config is_sync_disabled_for_tests` 返回 `true`，`inactive_to=60000`；
- `cmd phone get-allowed-network-types-for-users -s 0` 不包含 `NR`；
- `settings get secure adaptive_connectivity_enabled` 返回 `0`，`ip maddr show dev wlan0` 不含 `224.0.0.251` 与 `ff02::fb`；
- 息屏时 `dumpsys sensorservice` 顶层 `Active sensors:` 硬件激活列表为空，且 `--guard-loop` 守卫进程在线；
- `dumpsys connectivity` 中 VPN (`tun0`) 的 `Uids` 已排除 `UID 1001`，`ccmni0` IMS 专网为 `CONNECTED & VALIDATED`。
