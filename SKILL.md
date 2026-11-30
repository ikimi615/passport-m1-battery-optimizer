---
name: android-battery-optimizer
description: >-
  Optimizes Android standby battery drain, fixes carrier 2G/3G shutdown search loops,
  eliminates large-subnet Wi-Fi mDNS multicast wakeup storms (276 wlan0) while preserving
  WeChat/IM real-time push, fixes Google multi-account sync deadlocks & background GPS locks,
  isolates continuous accelerometer sensor leaks (KeyMapper/WeChat) with overlayfs boot
  persistence, and fixes MTK IMS/VoLTE crashes when switching between VPN (FlClash) and Wi-Fi.
---

# Android 极限待机耗电优化器 & VPN/Wi-Fi 切换 IMS 修复套件 (v1.2)

本 Skill 提供了一套经过实机长时验证的 **Android 待机极限省电与发热根治方案（保微信实时推送）**，以及针对联发科（MTK）设备 **「先连 VPN 再开 Wi-Fi 导致 `com.mediatek.ims` 崩溃与 VoLTE 失效」的一键修复方案**。

实测效果：
- **待机续航**：在雷火 Passport M1（天玑 900 / 5090mAh）连续 **42 小时** 移动数据 + Wi-Fi 混合实测中，平均耗电仅 **0.928%/小时**（连续 20 个 1% 放电阶梯稳定在 **60 ~ 66 分钟/1%**）。
- **大子网 Wi-Fi 唤醒与传感器清零（v1.2）**：清除 `mdnsd` 对 `224.0.0.251` / `ff02::fb` 的常驻组播订阅，阻断 `/20` 大局域网每数秒一次的 `276 wlan0` 广播唤醒风暴（保留微信单播 TCP 秒推）；关闭多 Google 账号废弃 `gms.reminders` 与 `location.reporting` 静默定位锁；隔离 `KeyMapper` 与微信后台加速度计空转并写入 `/system/etc/init/bb_power_opt.rc` 开机持久化。
- **VPN/Wi-Fi 切网 IMS 稳定性**：彻底消除 `WifiPdnHandler` 的 `ClassCastException: android.net.VpnTransportInfo cannot be cast to android.net.wifi.WifiInfo` 崩溃与 `tun0` IPv6 黑洞路由劫持，实现任意顺序开关 VPN 与 Wi-Fi 均 0 崩溃、VoLTE 全程在线。

---

## 🛠️ 脚本清单与功能

| 脚本文件 | 功能描述 |
| :--- | :--- |
| [`scripts/optimize.sh`](./scripts/optimize.sh) | **一键综合省电优化 (v1.2)**：4G 节能频段、持久化极速 Doze、`wlan0` 组播唤醒过滤、Google 多账号同步/静默定位治理、流氓后台压制（豁免 VPN 与微信推送）、常驻传感器隔离及 `overlayfs` 开机自启 |
| [`scripts/fix_vpn_wifi_ims.sh`](./scripts/fix_vpn_wifi_ims.sh) | **VPN/Wi-Fi 切换 IMS 崩溃专项修复**：解除 VPN 后台受限、自动配置 `FlClash` 排除 `UID 1001` (`com.mediatek.ims` / `com.android.phone`)、唤醒被挂起的 `MtkDynamicImsService` |
| [`scripts/diagnose.sh`](./scripts/diagnose.sh) | **电量健康诊断工具 (v1.2)**：检测深度休眠率、`wlan0` mDNS 组播泄漏、硬件激活传感器数量与唤醒锁状态 |
| [`scripts/restore.sh`](./scripts/restore.sh) | **一键还原脚本**：恢复所有省电参数、传感器隔离、打印发现服务与应用后台权限至系统默认值 |

---

## 🔬 核心机制速查

### 1. 保微信推送的大局域网 `wlan0` 唤醒治理 + 多账号同步优化
```bash
adb push scripts/optimize.sh /data/local/tmp/
# 可选传入 PRIMARY_GOOGLE_ACCOUNT 仅保留指定主账号通讯录自动同步
adb shell "PRIMARY_GOOGLE_ACCOUNT='your_main@gmail.com' sh /data/local/tmp/optimize.sh"
```

### 2. VPN <-> Wi-Fi 切换导致 IMS/VoLTE 错误一键修复
```bash
adb push scripts/fix_vpn_wifi_ims.sh /data/local/tmp/
adb shell "sh /data/local/tmp/fix_vpn_wifi_ims.sh"
```
执行后验证指标：
- `ip maddr show dev wlan0` 不再包含 `224.0.0.251` 与 `ff02::fb`；
- `dumpsys sensorservice` 顶层 `Active sensors:` 硬件激活列表为空；
- `dumpsys connectivity` 中 VPN (`tun0`) 的 `Uids` 显示为 `<{0-1000, 1002-99999}>`（已排除 `UID 1001`）。
