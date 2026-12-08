---
name: android-battery-optimizer
description: >-
  Optimizes Android standby battery drain, fixes carrier 2G/3G shutdown search loops,
  eliminates large-subnet Wi-Fi mDNS multicast wakeup storms (276 wlan0) while preserving
  WeChat/IM real-time push, fixes Google multi-account sync deadlocks & background GPS locks,
  isolates continuous accelerometer sensor leaks (KeyMapper/WeChat) with overlayfs boot
  persistence, and fixes MTK IMS/VoLTE crashes when switching between VPN (FlClash) and Wi-Fi.
---

# Android 极限待机耗电优化器 & VPN/Wi-Fi 切换 IMS 修复套件 (v1.3)

本 Skill 提供了一套经过实机长时验证的 **Android 待机极限省电与发热根治方案（保微信实时推送）**，以及针对联发科（MTK）设备 **「先连 VPN 再开 Wi-Fi 导致 `com.mediatek.ims` 崩溃与 VoLTE 失效」的一键修复方案**。

实测效果：
- **待机续航**：在雷火 Passport M1（天玑 900 / 5090mAh）连续 **42 小时** 移动数据 + Wi-Fi 混合实测中，平均耗电仅 **0.928%/小时**（连续 20 个 1% 阶梯稳定在 **60 ~ 66 分钟/1%**）；v1.3 在无 VPN 国内直连 **53.7 小时**（含 17.1h 纯 4G / 99MB 流量）复测中，Deep Doze 覆盖 **99.4%**，息屏深睡提升至 **87.8%**，单位时间 Partial WakeLock **-45.2%**，彻底消除 Play 商店 3 分钟死循环烤机（最高温度从 `35.8°C` 降至 `26.5~31.1°C`），白天 Wi-Fi 待机稳居 **1.1~1.2%/h**。
- **Doze 防重置 + 无代理 Google 超时根治 (v1.3)**：写入 `device_config set_sync_disabled_for_tests persistent` 防止 GMS Phenotype 重置极速 Doze；Root 下禁用 GMS `location.reporting` 4 个后台上报组件（重启不再复活）；补齐 `code 19` (`isSyncable=0`) 并自动清理卡死的 `Keep` 未初始化重试；压制 Play 商店与 Google App 无代理 180s 超时死循环（Play 商店耗电 **-92.5%**、`PhoneskyJobServiceMain` 归零，前台打开不受影响）；传入 `PRIMARY_GOOGLE_ACCOUNT` 时自动关闭副账号 `contacts` / `calendar` / `calendar.tasks` / `gmail-ls` 自动同步。
- **传感器 `active → idle` 强制隔离 + SELinux `Enforcing` 兼容开机脚本 (v1.3)**：绕过 AOSP `SensorService` 重复设 `idle` 跳过禁用的 Bug；重写 `/system/etc/init/bb_power_opt.rc` 为 `/system/bin/sh` + `seclabel u:r:shell:s0`（彻底修复 `init` 访问 `/system/xbin/su` 触发 `avc: denied` 静默失败问题），`stop mdnsd` 改为 `init` 原生指令，开机 +15s / +60s / +120s 三轮强制隔离 `KeyMapper` 与微信加速度计。
- **大子网 Wi-Fi 唤醒与第三方推送治理**：清除 `mdnsd` 对 `224.0.0.251` / `ff02::fb` 的常驻组播订阅（保留微信单播 TCP 秒推）；封堵搜狗输入法后台流量与 13 个第三方推送组件（`wakeupap` 从 194 次降至 `<4` 次）、禁用 TVB iNews 6 个 FCM/HMS 推送组件（耗电 **-99.96%**）。
- **VPN/Wi-Fi 切网 IMS 稳定性**：彻底消除 `WifiPdnHandler` 的 `ClassCastException: android.net.VpnTransportInfo cannot be cast to android.net.wifi.WifiInfo` 崩溃与 `tun0` IPv6 黑洞路由劫持，实现任意顺序开关 VPN 与 Wi-Fi 均 0 崩溃、VoLTE 全程在线。

---

## 🛠️ 脚本清单与功能

| 脚本文件 | 功能描述 |
| :--- | :--- |
| [`scripts/optimize.sh`](./scripts/optimize.sh) | **一键综合省电优化 (v1.3)**：4G 节能频段、持久化极速 Doze + 防重置锁、`wlan0` 组播过滤、Google 多账号同步/组件级防复活与无代理超时压制、搜狗/TVB 推送禁用、`active → idle` 传感器隔离及 SELinux 兼容 `bb_power_opt.rc` |
| [`scripts/fix_vpn_wifi_ims.sh`](./scripts/fix_vpn_wifi_ims.sh) | **VPN/Wi-Fi 切换 IMS 崩溃专项修复**：解除 VPN 后台受限、自动配置 `FlClash` 排除 `UID 1001` (`com.mediatek.ims` / `com.android.phone`)、唤醒被挂起的 `MtkDynamicImsService` |
| [`scripts/diagnose.sh`](./scripts/diagnose.sh) | **电量健康诊断工具 (v1.3)**：检测深睡率、Doze 防重置锁、`bb_power_opt`/`mdnsd` 服务状态、`wlan0` 组播、`netpolicy` 黑名单、同步队列与硬件激活传感器 |
| [`scripts/restore.sh`](./scripts/restore.sh) | **一键还原脚本 (v1.3)**：解除 `DeviceConfig` 锁定并恢复所有省电参数、传感器隔离、已禁用后台组件、后台流量黑名单与开机脚本 |

---

## 🔬 核心机制速查

### 1. 极限省电优化 (v1.3，保微信推送 & VPN)
```bash
adb push scripts/optimize.sh /data/local/tmp/
# 可选传入 PRIMARY_GOOGLE_ACCOUNT 仅保留主账号通讯录/日历/Tasks/Gmail 自动同步
# 可选传入 RESTRICT_GOOGLE_BG=0 跳过 Play 商店与 Google App 后台限制
adb shell "PRIMARY_GOOGLE_ACCOUNT='your_main@gmail.com' sh /data/local/tmp/optimize.sh"
```

### 2. VPN <-> Wi-Fi 切换导致 IMS/VoLTE 错误一键修复
```bash
adb push scripts/fix_vpn_wifi_ims.sh /data/local/tmp/
adb shell "sh /data/local/tmp/fix_vpn_wifi_ims.sh"
```
执行后验证指标：
- `device_config is_sync_disabled_for_tests` 返回 `true`，`inactive_to=60000`；
- 重启后 `getprop init.svc.bb_power_opt` 为 `running` 或 `stopped`（非空，且 `dmesg` 无 `avc: denied`），`init.svc.mdnsd` 为 `stopped`；
- `ip maddr show dev wlan0` 不再包含 `224.0.0.251` 与 `ff02::fb`；
- `dumpsys sensorservice` 顶层 `Active sensors:` 硬件激活列表为空；
- `dumpsys connectivity` 中 VPN (`tun0`) 的 `Uids` 显示为 `<{0-1000, 1002-99999}>`（已排除 `UID 1001`）。
