# 🔋 Passport M1 极限待机省电优化器 + IMS/VoLTE 修复 + 黑莓四点图标 Magisk 套件 (v1.5)

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android%2010--15-brightgreen.svg" alt="Android Support" />
  <img src="https://img.shields.io/badge/Tested%20On-Passport%20M1%20(MT6877)-blue.svg" alt="Tested on Passport M1" />
  <img src="https://img.shields.io/badge/VoLTE%20%26%20IMS-VPN%20Handover%20Fixed-blueviolet.svg" alt="VPN Wi-Fi IMS Fix" />
  <img src="https://img.shields.io/badge/Magisk%20Module-BlackBerry%204--Dot%20%2B%20Doze-black.svg" alt="Magisk Module" />
  <img src="https://img.shields.io/badge/License-MIT-orange.svg" alt="License" />
</p>

一套经过实机长周期严苛验证的 **雷火 Passport M1（天玑 900，全面适配官方 Google 融合正式版 `Hub-M1-Google` 与 LineageOS）一体化修复与优化套件**，涵盖三大核心能力：

1. **🛡️ VPN/Wi-Fi 切换 IMS & VoLTE 崩溃根治**（`scripts/fix_vpn_wifi_ims.sh` v1.5）：彻底修复先开 VPN 再连 Wi-Fi 触发 `com.mediatek.ims` 崩溃（`VpnTransportInfo cannot be cast to WifiInfo`）与 VoLTE 失效，兼容 Magisk v31.1 `/debug_ramdisk/su`，改用安全 `awk` 字面量替换规避 XML 损坏风险，并同步写入 FlClash 4G `disable-keep-alive: true` 与国产 IM/输入法直连绕过。
2. **🫐 黑莓经典四点状态栏图标 + 永久 Doze 深度休眠 Magisk 一体化模块**（[`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip)）：无系统还原经典黑莓四点状态栏图标，同时内置静态 RRO 叠加层（`AutoPowerModesOverlay.apk`，开启 `config_enableAutoPowerModes=true`）根治新版 Google ROM 默认彻底关闭系统 Doze/App Standby 的隐性耗电大坑，并附带零唤醒锁开机守卫脚本（双次锁 4G + 传感器防复活守卫）。
3. **🔋 Android 极限待机省电与发热根治脚本**（`scripts/optimize.sh` v1.5）：4G 节能锁定、极速 Doze + 防 GMS 重置锁、双命名空间（`global` + `secure`）Wi-Fi 自适应连接与 mDNS 组播治理、Google 多账号同步与残留 `JobScheduler` 周期任务清理、AI/社交后台压制，以及 `KeyMapper` / 微信 / `Spotify` 加速度计 `active → idle` 硬件隔离（完整保留微信秒推与黑莓 Hub）。

---

## 📊 实机验证数据对比

> 测试设备：雷火 Passport M1（天玑 900，Android 12，5090mAh，中国联通 / 中国电信 4G + Wi-Fi 混合日常使用）

| 监控指标 | 优化前（原厂 / 新 ROM 未开 Doze） | 优化后实测 | 改善幅度 |
| :--- | :--- | :--- | :--- |
| **综合平均掉电速率** | **2.5% ~ 3.5% / 小时** | **0.928% ~ 1.2% / 小时**（42h 实测仅耗 39%） | ⏳ **续航提升近 3 倍** |
| **息屏掉电间隔** | **20 ~ 28 分钟掉 1%** | **连续 20 个 1% 阶梯稳定 55 ~ 66 分钟** | 📈 **极端稳定 1 小时 1%** |
| **新版 Google ROM 系统 Doze 状态** | **`mLightEnabled=false / mDeepEnabled=false`**（全天 0 次进深睡） | **`enabled all/deep/light=1`**（息屏 60s 自动进 Doze） | 💤 **根治新 ROM 隐性耗电** |
| **夜间 8h 待机耗电** | 约 **20% ~ 25%** | **约 7.4%（纯静置低至 3%）** | 📉 **待机电量暴降** |
| **机身温度** | 口袋常年温热（`35°C ~ 40°C`） | **`24.3°C ~ 28°C`（室温微凉）** | ❄️ **发热彻底解决** |
| **先开 VPN 再连 Wi-Fi 压测** | 立刻触发 `com.mediatek.ims` 崩溃并冻结 30 分钟 | **任意顺序切换 0 崩溃，VoLTE 全程在线** | 🛡️ **通话/VoLTE 100% 稳定** |

---

## 🫐 一、Magisk 一体化模块：黑莓四点图标 + 永久 Doze + 开机省电守卫

文件位置：[`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip)（详见 [`magisk/README.md`](./magisk/README.md)）

### 模块内置组件清单
| 模块内路径 | 作用说明 |
| :--- | :--- |
| `system/priv-app/BlackBerryStatusIcon/BlackBerryStatusIcon.apk` | 经典黑莓四点状态栏图标系统应用（`com.bb.statusberry`） |
| `system/etc/permissions/privapp-permissions-blackberry.xml` | 黑莓四点系统特权权限声明 |
| `system/etc/sysconfig/hiddenapi-package-blackberry.xml` | 隐藏 API 白名单配置 |
| `system/product/overlay/BlackBerrySlotOverlay.apk` | 在系统状态栏注册 `blackberry` 图标槽位 |
| `system/product/overlay/AutoPowerModesOverlay.apk` | **v1.5 新增**：静态 RRO 开启 `config_enableAutoPowerModes=true`，彻底解决新版 Google 融合 ROM 重启后 `mLightEnabled=false / mDeepEnabled=false / mAppIdleEnabled=false` 导致无法进 Doze 深睡的问题 |
| `service.sh` | **v1.5 升级**：开机自动停止 `mdnsd`、启用黑莓四点叠加层、强制 `dumpsys deviceidle enable all`、恢复 `com.oixcloud.clash` Doze 白名单、`+15s/+45s` 与首次解锁后防回退锁定 4G（去 5G NR）、首次解锁后 `+15s/+60s/+180s` 三轮传感器隔离，并通过 `setsid` 启动**零唤醒锁 `CLOCK_MONOTONIC` 传感器守卫**（深睡不唤醒 CPU，仅在硬件 `Active sensors:` 真正激活加速度计时隔离非前台的 `KeyMapper` / 微信 / `Spotify`） |

### 安装方式
1. 在手机上打开 **Magisk 管理器（已实测兼容 Magisk v31.1）** → **模块** → **从本地安装**；
2. 选择 `magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip` 刷入并重启手机即可；
3. 如需卸载，直接在 Magisk 模块页关闭或删除并重启，不改动 `/system` 分区。

---

## 🛡️ 二、专项修复：先连 VPN 再开 Wi-Fi 导致 IMS 错误 / VoLTE 失效

### 1. 三大底层根因剖析
1. **联发科 `com.mediatek.ims` 类型转换崩溃 (`ClassCastException`)**  
   ```text
   FATAL EXCEPTION: ConnectivityThread
   Process: com.mediatek.ims (UID: 1001)
   java.lang.ClassCastException: android.net.VpnTransportInfo cannot be cast to android.net.wifi.WifiInfo
       at com.mediatek.wfo.impl.WifiPdnHandler.isPrimaryWifi(WifiPdnHandler.java:2093)
   ```
   当 `FlClash` 未排除 `UID 1001` 时，`tun0` 接管全量 UID；先开 VPN 再连 Wi-Fi 会把 `VpnTransportInfo` 推送给 `WifiPdnHandler`，强转 `WifiInfo` 引发崩溃，连续 2 次崩溃后被系统惩罚性冻结 30 分钟，导致 VoLTE 彻底失效。
2. **`tun0` IPv6 黑洞路由劫持 `UID 1001`**：运营商 IMS 专网 (`ccmni0`) 为纯 IPv6，被 VPN 默认 IPv6 黑洞规则拦截。
3. **后台限制拦截 `VpnService` 重建**：VPN 被限制后台时，切网重连会触发 `startForeground() not allowed`。

### 2. 一键根治脚本（`scripts/fix_vpn_wifi_ims.sh` v1.5）
- 自动兼容 **Magisk v31.1 `/debug_ramdisk/su`** 与常规 `su`；
- 解除主流 VPN 客户端后台限制并自动加入 Doze 白名单；
- **安全改写 `FlClash` `FlutterSharedPreferences.xml`**（v1.5 改用 `awk` 字面量切片替换 + XML 完整性校验与自动 `.bak` 回滚，彻底消除旧版 `sed` 展开 `&quot;` 中 `&` 符号导致配置损坏的隐患）：
  - 开启 `accessControlProps` 绕过模式，排除 `UID 1001` 核心组件（`com.mediatek.ims` / `com.android.phone` / `com.mediatek.telephony` / `com.android.providers.telephony` / `com.android.mms.service`）；
  - 默认一并绕过 `com.tencent.mm`、`com.sohu.inputmethod.sogou`、`com.weather.mjweather`（可传 `BYPASS_CN_IM=0` 关闭），并写入 `disable-keep-alive: true`（可传 `DISABLE_CLASH_KEEPALIVE=0` 关闭），同时解决纯 4G 下 FlClash 频繁拉起蜂窝射频唤醒与微信 `CLOSE-WAIT` 堆积问题；
- 立即唤醒被挂起的 `MtkDynamicImsService`，验证 `ccmni0` IMS 专网与 `tun0` 排除 `UID 1001` 路由规则。

---

## 🔍 三、八大待机省电优化原理（v1.5 全面升级）

1. **基带 4G 节能锁定（防重启回退 5G NR）**：锁定 4G LTE 频段，去除 5G `NR` 搜网高功耗，并由 Magisk `service.sh` 开机后双次防回退加固。
2. **强制开启 Doze 总开关 + 极速休眠防重置锁（v1.5 关键修复）**：
   - 实测发现 `Hub-M1-Google` 等定制 ROM 默认 `mLightEnabled=false / mDeepEnabled=false`，导致息屏全程卡在 `device-idle-off`（约 `2.9%/h`）。
   - v1.5 同时通过 `dumpsys deviceidle enable all`（即时生效）+ `AutoPowerModesOverlay.apk`（`config_enableAutoPowerModes=true`，重启永久生效）+ `device_config set_sync_disabled_for_tests persistent`（防止 GMS Phenotype 清空 `inactive_to=60000`）三重锁定，确保息屏 60 秒稳步进入深睡。
3. **双命名空间 Wi-Fi 扫描抑制 + 大局域网 mDNS 组播清理（v1.5 升级）**：
   - 补齐 Android 12+ `AdaptiveConnectivityEnabledSettingObserver` 实际读取的 **`settings put secure adaptive_connectivity_enabled 0`**（此前仅写 `global` 仍会显示 `adaptiveConnectivity=true`）并开启 `wifi_suspend_optimizations_enabled=1`；
   - 停用后台打印发现服务与 `mdnsd`，清除 `wlan0` 对 `224.0.0.251` / `ff02::fb` 的组播订阅（微信单播 TCP 秒推 100% 保留）。
4. **Google 多账号同步、GMS 组件禁用与残留周期任务清理（v1.5 升级）**：
   - 关闭全部 Google 账号 `location.reporting` / `gms.reminders`（`code 12` + `code 19`），Root 下禁用 GMS 4 个上报组件，并**新增自动检索并 `cmd jobscheduler cancel` 清理残留 24h `SyncManagerJob`**；
   - 支持 `PRIMARY_GOOGLE_ACCOUNT` 仅保留主账号同步；需要 Play Integrity（如 X/Twitter 登录校验）时可传 `RESTRICT_GOOGLE_BG=0` 豁免 Play 商店后台限制。
5. **后台高耗电与新增 AI/社交应用压制（v1.5 升级）**：
   - 覆盖小红书、抖音、淘宝、京东、高德、微博、搜狗输入法（含 13 个第三方推送组件）、TVB iNews（含 6 个推送组件），v1.5 新增 **`ai.x.grok`、`ai.x.grok.bot`、`com.openai.chatgpt`、`com.facebook.aura`** 的后台与唤醒锁限制（前台打开完全不受影响）；
   - 严格豁免 `FlClash` 等 VPN、微信推送与黑莓 Hub。
6. **常驻加速度计 `active → idle` 隔离 + `setsid` 零唤醒锁硬件守卫（v1.5 升级）**：
   - 覆盖 `KeyMapper`、微信及新发现的 **`Spotify` (`com.spotify.music`)** 后台 `OrientationEventListener` 加速度计泄漏；
   - Magisk `service.sh` 启动的独立守护进程使用 `CLOCK_MONOTONIC` 休眠（深睡时完全暂停、零唤醒锁），仅当 `dumpsys sensorservice` 的 `Active sensors:` 确实开启硬件加速度计且对应 App 不在前台时自动重隔离，不打扰微信扫码拍照与 Spotify 听歌。
7. **FlClash 纯 4G 待机唤醒风暴治理**：自动集成至 `fix_vpn_wifi_ims.sh`，`disable-keep-alive: true` + 国内 IM 直连。
8. **v1.5 增强诊断工具（`scripts/diagnose.sh`）**：一键核验 Doze 总开关（`enabled all/deep/light`）、SIM 0 是否误开 `NR`、`secure.adaptive_connectivity_enabled`、企业 Wi-Fi `MBO_OCE` 踢线计数、黑莓四点叠加层、零唤醒锁守卫 PID 与硬件激活传感器清单。

---

## 🚀 极速上手使用指南

### 1. 刷入黑莓四点 + 永久 Doze Magisk 模块（有 Root 强烈推荐）
在 Magisk 管理器中直接刷入 [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip) 并重启一次。

### 2. 电脑一键运行脚本（macOS / Linux）
```bash
# 1. 克隆仓库
git clone https://github.com/ikimi615/passport-m1-battery-optimizer.git
cd passport-m1-battery-optimizer

# 2. 执行极限待机省电优化（如需常开 VPN 且使用 Play Integrity / X 登录，建议加 RESTRICT_GOOGLE_BG=0）
adb push scripts/optimize.sh /data/local/tmp/
adb shell "RESTRICT_GOOGLE_BG=0 sh /data/local/tmp/optimize.sh"

# 3. 执行 VPN <-> Wi-Fi 切换 IMS/VoLTE 崩溃根治 + FlClash 4G 省电配置
adb push scripts/fix_vpn_wifi_ims.sh /data/local/tmp/
adb shell "sh /data/local/tmp/fix_vpn_wifi_ims.sh"

# 4. 随时诊断电量、Doze 开关、传感器与网络状态
adb push scripts/diagnose.sh /data/local/tmp/
adb shell "sh /data/local/tmp/diagnose.sh"
```

### 3. Windows 一键运行
连接 USB 调试后，直接双击：
- [`scripts/optimize_windows.bat`](./scripts/optimize_windows.bat)：一键执行全套省电优化；
- [`scripts/fix_vpn_wifi_ims_windows.bat`](./scripts/fix_vpn_wifi_ims_windows.bat)：一键修复 VPN/Wi-Fi 切换 IMS/VoLTE 错误。

---

## 🛠️ 仓库文件清单

* [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.5.zip)：**Magisk 一体化模块**（黑莓四点状态栏图标 + 永久 Doze/App Standby 叠加层 + 开机 4G 锁与零唤醒锁传感器守卫）。
* [`magisk/README.md`](./magisk/README.md)：Magisk 模块详细构成、安装与回滚说明。
* [`scripts/optimize.sh`](./scripts/optimize.sh)：v1.5 一键综合待机省电优化脚本（兼容 Root / Magisk v31.1 / ADB / Shizuku）。
* [`scripts/fix_vpn_wifi_ims.sh`](./scripts/fix_vpn_wifi_ims.sh)：v1.5 VPN/Wi-Fi 切换 IMS/VoLTE 崩溃修复 + FlClash 省电绕过脚本。
* [`scripts/diagnose.sh`](./scripts/diagnose.sh)：v1.5 电量与待机健康度全面诊断脚本。
* [`scripts/restore.sh`](./scripts/restore.sh)：v1.5 一键安全回滚脚本。
* [`scripts/optimize_windows.bat`](./scripts/optimize_windows.bat) / [`scripts/fix_vpn_wifi_ims_windows.bat`](./scripts/fix_vpn_wifi_ims_windows.bat)：Windows 双击一键运行脚本。
* [`SKILL.md`](./SKILL.md) / [`android-battery-optimizer.zip`](./android-battery-optimizer.zip)：Antigravity / Agent Skill 定义与完整打包压缩包。

---

## 📄 开源许可证

本项目基于 [MIT License](./LICENSE) 协议开源。欢迎 Star、Fork 与改进！
