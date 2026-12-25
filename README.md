# 🔋 Passport M1 极限待机省电优化器 + 黑屏死锁根治 + IMS/VoLTE 修复 + 黑莓四点图标套件 (v1.6)

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android%2010--15-brightgreen.svg" alt="Android Support" />
  <img src="https://img.shields.io/badge/Tested%20On-Passport%20M1%20(MT6877)-blue.svg" alt="Tested on Passport M1" />
  <img src="https://img.shields.io/badge/BlackScreen%20Deadlock-console__sem%20Fixed-red.svg" alt="Black Screen Deadlock Fixed" />
  <img src="https://img.shields.io/badge/VoLTE%20%26%20IMS-VPN%20Handover%20Fixed-blueviolet.svg" alt="VPN Wi-Fi IMS Fix" />
  <img src="https://img.shields.io/badge/Magisk%20Module-v1.6%20All--in--One-black.svg" alt="Magisk Module v1.6" />
  <img src="https://img.shields.io/badge/License-MIT-orange.svg" alt="License" />
</p>

一套经过实机长周期严苛验证的 **雷火 Passport M1（天玑 900 / MT6877，全面适配官方 Google 融合正式版 `PASSPORT-M1-V1.3-user` / `Hub-M1-Google` 与 LineageOS）一体化修复与省电优化套件**，涵盖四大核心能力：

1. **🔥 MT6877 串口 `printk` 黑屏死锁 / 卡开机动画根治 + USB 重启相机自愈**（v1.6 重大更新，集成于 [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip) 与 `scripts/optimize.sh`）：
   - 经实机现场内核栈（`/proc/604/stack` 与对照实验 `cat /proc/consoles`）实锤，官方 `PASSPORT-M1-V1.3-user` 出厂误留 `console=ttyS0,921600n1` + `disable_uart=0` + `printk=7 4 1 7`，驱动刷屏持续霸占 `console_sem` 全局锁，导致亮/息屏 `FBIOBLANK`（`do_fb_ioctl -> down(&console_sem)`）永久饿死 `hwcomposer`，触发「按电源键震动但黑屏不亮」及 Watchdog 反复软重启卡黑莓发光方框动画。
   - v1.6 在开机最早阶段与守卫循环中自动静默 `ttyS0` 串口 `printk`（`printk=1 4 1 7`、`disable_uart=1`、`/proc/mtprintk=0`），现场 3 秒免重启救活验证通过、冷重启未解锁前即生效。
   - 同步内置 **USB 拔线自动重探恢复相机**逻辑：即便插着充电线/数据线重启导致相机 HAL 初始化为 0，拔线 2 秒后自动重启 `camerahalserver` 恢复双摄，无需二次重启。
2. **🛡️ VPN/Wi-Fi 切换 IMS & VoLTE 崩溃根治 + 90s 中转心跳白名单治理**（`scripts/fix_vpn_wifi_ims.sh` v1.6）：
   - 彻底修复先开 VPN 再连 Wi-Fi 触发 `com.mediatek.ims` 崩溃（`VpnTransportInfo cannot be cast to WifiInfo`）与 VoLTE 失效，兼容 Magisk v31.1 `/debug_ramdisk/su`，采用安全 `awk` 字面量切片替换规避 XML 损坏风险；
   - **v1.6 新增可选 `VPN_MODE=whitelist`（FlClash `acceptSelected` 白名单模式）**：实包抓包证实部分机场中转网关每 90 秒向每条空闲 TCP 连接下发 1 字节保活探测，引发 `IRQ 276 wlan0` 高频无锁唤醒；切白名单仅放行海外/Google/AI/邮件同步应用后，空闲代理连接大幅压降且 `UID 1001` IMS 与国内应用全程直连。
3. **🫐 黑莓经典四点状态栏图标 + 永久 Doze 深度休眠 Magisk 一体化模块**（[`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip)）：无系统还原经典黑莓四点状态栏图标，内置 `AutoPowerModesOverlay.apk`（`config_enableAutoPowerModes=true`）根治新版 Google ROM 默认关闭系统 Doze/App Standby 的耗电大坑，并附带零唤醒锁开机守卫脚本。
4. **🔋 Android 极限待机省电与发热根治脚本**（`scripts/optimize.sh` v1.6）：4G 节能锁定、极速 Doze + 防 GMS 重置锁、双命名空间（`global` + `secure`）Wi-Fi 自适应连接与 mDNS 组播治理、Google 多账号同步与残留 `JobScheduler` 清理、AI/工具/社交后台压制，以及 `KeyMapper` / 微信 / `Spotify` 加速度计 `active → idle` 硬件隔离（完整保留微信秒推与黑莓 Hub）。

---

## 📊 实机验证数据对比

> 测试设备：雷火 Passport M1（天玑 900 / MT6877，Android 12，5090mAh，中国联通 / 中国电信 4G + Wi-Fi 混合日常使用）

| 监控指标 | 优化前（原厂 / 新 ROM 未修） | 优化后实测 (v1.6) | 改善幅度 |
| :--- | :--- | :--- | :--- |
| **偶发黑屏 / 卡发光方框开机动画** | 亮息屏或高日志负载触发 `hwcomposer` D 状态死锁 | **关闭串口 `printk` 后 3 秒现场解冻，冷重启自动静默 0 复发** | 🔥 **死锁彻底根治** |
| **插着 USB 重启后相机状态** | `camera_count=0`，需拔线二次重启 | **拔线后 2–6 秒自动重探恢复 `camera_count=2`** | 📷 **免二次重启自愈** |
| **综合平均 / 息屏待机掉电** | **2.5% ~ 3.5% / 小时**（新版 ROM 未开 Doze 达 `2.93%/h`） | **0.928% ~ 1.55% / 小时**（纯深睡 34–66 分钟/1%，Deep Doze >93%） | ⏳ **续航提升 2~3 倍** |
| **家用 Wi-Fi `276 wlan0` 无锁唤醒** | FlClash 全量代理 + 节点 90s 保活：`480 ~ 530 次/小时` | **关 VPN 降 97%；启用 `VPN_MODE=whitelist` 空闲连接由 8 条压至 3 条** | 📉 **无锁唤醒骤降** |
| **机身温度** | 口袋常年温热（`35°C ~ 40°C`） | **`24.3°C ~ 28°C`（室温微凉）** | ❄️ **发热彻底解决** |
| **先开 VPN 再连 Wi-Fi 压测** | 立刻触发 `com.mediatek.ims` 崩溃并冻结 30 分钟 | **任意顺序切换 0 崩溃，VoLTE 全程 `CONNECTED & VALIDATED`** | 🛡️ **通话/VoLTE 100% 稳定** |

---

## 🫐 一、Magisk 一体化模块：黑莓四点 + 永久 Doze + 防黑屏 & 相机自愈守卫

文件位置：[`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip)（详见 [`magisk/README.md`](./magisk/README.md)）

### 模块内置组件清单
| 模块内路径 | 作用说明 |
| :--- | :--- |
| `system/priv-app/BlackBerryStatusIcon/BlackBerryStatusIcon.apk` | 经典黑莓四点状态栏图标系统应用（`com.bb.statusberry`） |
| `system/etc/permissions/privapp-permissions-blackberry.xml` | 黑莓四点系统特权权限声明 |
| `system/etc/sysconfig/hiddenapi-package-blackberry.xml` | 隐藏 API 白名单配置 |
| `system/product/overlay/BlackBerrySlotOverlay.apk` | 在系统状态栏注册 `blackberry` 图标槽位 |
| `system/product/overlay/AutoPowerModesOverlay.apk` | 静态 RRO 开启 `config_enableAutoPowerModes=true`，彻底解决新版 Google 融合 ROM 重启后 `mLightEnabled=false / mDeepEnabled=false / mAppIdleEnabled=false` 导致无法进 Doze 深睡的问题 |
| `service.sh` | **v1.6 全面加固**：① `silence_uart_printk()` 在 `late_start`、`boot_completed`、`+5s/+15s/+45s`、解锁后与 5 分钟守卫中强制关闭 MT6877 `ttyS0` 串口 `printk`（`1 4 1 7` + `disable_uart=1`），根治 `console_sem` 黑屏死锁；② `start_camera_recover()` 在插线重启导致相机为 0 时监听拔线自动重启 `camerahalserver` 重探恢复；③ 开机停 `mdnsd`、启用黑莓四点叠加层、强制 `deviceidle enable all`、锁 4G、解锁后复写微信/FlClash Doze 白名单，并以 `setsid` 启动零唤醒锁 `CLOCK_MONOTONIC` 传感器/串口/相机守卫 |

### 安装方式
1. 在手机上打开 **Magisk 管理器（已实测兼容 Magisk v31.1）** → **模块** → **从本地安装**；
2. 选择 `magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip` 刷入并重启手机即可；
3. 如需卸载，直接在 Magisk 模块页关闭或删除并重启，不改动 `/system` 分区。

---

## 🛡️ 二、专项修复：VPN/Wi-Fi 切网 IMS 崩溃 & 机场 90s 心跳白名单分流

### 1. 底层根因剖析
1. **联发科 `com.mediatek.ims` 类型转换崩溃 (`ClassCastException`)**  
   ```text
   FATAL EXCEPTION: ConnectivityThread
   Process: com.mediatek.ims (UID: 1001)
   java.lang.ClassCastException: android.net.VpnTransportInfo cannot be cast to android.net.wifi.WifiInfo
       at com.mediatek.wfo.impl.WifiPdnHandler.isPrimaryWifi(WifiPdnHandler.java:2093)
   ```
   当 `FlClash` 未排除 `UID 1001` 时，先开 VPN 再连 Wi-Fi 会将 `VpnTransportInfo` 推给 `WifiPdnHandler`，强转 `WifiInfo` 引发崩溃并被冻结 30 分钟，导致 VoLTE 彻底失效。
2. **`tun0` IPv6 黑洞路由劫持 `UID 1001`** 与 **后台限制拦截 `VpnService` 重建**。
3. **机场中转节点 90s TCP Keepalive 唤醒风暴（v1.6 新破案）**：部分中转入口节点会每隔 90 秒向每条空闲的代理 TCP 连接主动发送 `win 20000, length 1` 保活探测；如果全机应用都走代理，`12~18` 条空闲连接即可制造每小时 `480~720` 次 `IRQ 276 wlan0` 网卡唤醒。

### 2. 一键根治脚本（`scripts/fix_vpn_wifi_ims.sh` v1.6）
- 自动兼容 **Magisk v31.1 `/debug_ramdisk/su`** 与常规 `su`，安全 `awk` 字面量切片改写 `FlutterSharedPreferences.xml` 并带 XML 校验与 `.bak` 自动回滚；
- **默认模式（`VPN_MODE=bypass`）**：开启 `rejectSelected` 绕过模式，排除 `UID 1001` 核心组件及微信/搜狗/墨迹天气，并写入 `disable-keep-alive: true`；
- **推荐省电模式（`VPN_MODE=whitelist`，v1.6 新增）**：开启 `acceptSelected` 白名单模式，仅放行已安装的 Google 核心套件、YouTube/Maps/Calendar/Chrome、ChatGPT/Grok/X/Telegram/Spotify/Bilibili 国际版、BlackBerry Hub/Tasks/原生邮件等外网应用走 `tun0`，其余全部直连，大幅压降空闲代理连接与待机唤醒，同时 100% 排除 `UID 1001` 保 VoLTE 在线。

---

## 🔍 三、核心待机省电与稳定性加固清单（v1.6）

1. **MT6877 串口 `printk` 自动静默（v1.6 新增）**：消除官方 `user` 版 ROM 误留 `ttyS0` 调试串口导致的 `console_sem` 饿死黑屏与软重启卡开机动画问题。
2. **USB 拔线相机自动重探自愈（v1.6 新增）**：解决插线重启因电源轨竞争导致相机无法打开的问题，拔线即自动恢复。
3. **基带 4G 节能锁定（防重启回退 5G NR）**：锁定 4G LTE 频段，去除 5G `NR` 搜网高功耗，Magisk `service.sh` 开机多轮防回退加固。
4. **强制开启 Doze 总开关 + 极速休眠防重置锁**：`dumpsys deviceidle enable all` + `AutoPowerModesOverlay.apk` + `device_config set_sync_disabled_for_tests persistent` 三重锁定，息屏 60 秒稳步进深睡。
5. **双命名空间 Wi-Fi 扫描抑制 + 大局域网 mDNS 组播清理**：双写 `global` 与 `secure` 命名空间 `adaptive_connectivity_enabled=0`，开启 `wifi_suspend_optimizations_enabled=1`，停用 `mdnsd` 与打印发现服务（完整保留微信单播 TCP 秒推）。
6. **Google 多账号同步、GMS 组件禁用与残留周期任务清理**：关闭 `location.reporting` / `gms.reminders`、清理残留 `SyncManagerJob`，支持 `PRIMARY_GOOGLE_ACCOUNT` 与 `RESTRICT_GOOGLE_BG=0`（保留 Play Integrity / X 登录）。
7. **后台高耗电与 AI/社交/工具应用压制**：覆盖国产毒瘤、搜狗输入法（含 13 个推送组件）、TVB iNews（含 6 个推送组件）、`Grok` / `ChatGPT` / `Facebook Aura`，v1.6 新增 `DevCheck` 与 `Icon Pack Studio` 后台限制（严格豁免 VPN、微信推送与黑莓 Hub）。
8. **常驻加速度计 `active → idle` 隔离 + `setsid` 零唤醒锁守卫**：覆盖 `KeyMapper` / 微信 / `Spotify` 硬件加速度计泄漏，深睡不唤醒 CPU。
9. **v1.6 增强诊断工具（`scripts/diagnose.sh`）**：一键核验 Doze 总开关、SIM 0 制式、**MT6877 串口 `printk` 防黑屏状态、相机 HAL 设备数**、`secure.adaptive`、`MBO_OCE` 踢线、黑莓四点、守卫 PID 与硬件激活传感器清单。

---

## 🚀 极速上手使用指南

### 1. 刷入黑莓四点 + 永久 Doze + 防黑屏/相机自愈 Magisk 模块（有 Root 强烈推荐）
在 Magisk 管理器中直接刷入 [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip) 并重启一次。

### 2. 电脑一键运行脚本（macOS / Linux）
```bash
# 1. 克隆仓库
git clone https://github.com/ikimi615/passport-m1-battery-optimizer.git
cd passport-m1-battery-optimizer

# 2. 执行极限待机省电优化（常开 VPN 且需 Play Integrity / X 登录建议加 RESTRICT_GOOGLE_BG=0）
adb push scripts/optimize.sh /data/local/tmp/
adb shell "RESTRICT_GOOGLE_BG=0 sh /data/local/tmp/optimize.sh"

# 3. 执行 VPN <-> Wi-Fi 切换 IMS/VoLTE 崩溃根治
adb push scripts/fix_vpn_wifi_ims.sh /data/local/tmp/
# 方式 A：默认绕过模式（排除 UID 1001 与国内 IM）
adb shell "sh /data/local/tmp/fix_vpn_wifi_ims.sh"
# 方式 B（推荐低唤醒）：白名单模式（仅海外/Google/AI/邮件应用走 VPN，抑制中转 90s 保活唤醒）
adb shell "VPN_MODE=whitelist sh /data/local/tmp/fix_vpn_wifi_ims.sh"

# 4. 随时诊断电量、Doze、串口 printk 防黑屏、相机与网络状态
adb push scripts/diagnose.sh /data/local/tmp/
adb shell "sh /data/local/tmp/diagnose.sh"
```

### 3. Windows 一键运行
连接 USB 调试后，直接双击：
- [`scripts/optimize_windows.bat`](./scripts/optimize_windows.bat)：一键执行全套省电优化；
- [`scripts/fix_vpn_wifi_ims_windows.bat`](./scripts/fix_vpn_wifi_ims_windows.bat)：一键修复 VPN/Wi-Fi 切换 IMS/VoLTE 错误。

---

## 🛠️ 仓库文件清单

* [`magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./magisk/M1-BlackBerry-4Dot-PowerOpt-v1.6.zip)：**Magisk 一体化模块 (v1.6)**（黑莓四点状态栏图标 + 永久 Doze 叠加层 + MT6877 串口 `printk` 防黑屏静默 + USB 拔线相机自愈 + 开机 4G 锁与零唤醒锁传感器守卫）。
* [`magisk/README.md`](./magisk/README.md)：Magisk 模块详细构成、运维校验与卸载说明。
* [`scripts/optimize.sh`](./scripts/optimize.sh)：v1.6 一键综合待机省电优化脚本（兼容 Root / Magisk v31.1 / ADB / Shizuku）。
* [`scripts/fix_vpn_wifi_ims.sh`](./scripts/fix_vpn_wifi_ims.sh)：v1.6 VPN/Wi-Fi 切换 IMS/VoLTE 崩溃修复 + FlClash 绕过/白名单分流脚本。
* [`scripts/diagnose.sh`](./scripts/diagnose.sh)：v1.6 电量、防黑屏 `printk` 与相机健康度全面诊断脚本。
* [`scripts/restore.sh`](./scripts/restore.sh)：v1.6 一键安全回滚脚本。
* [`scripts/optimize_windows.bat`](./scripts/optimize_windows.bat) / [`scripts/fix_vpn_wifi_ims_windows.bat`](./scripts/fix_vpn_wifi_ims_windows.bat)：Windows 双击一键运行脚本。
* [`SKILL.md`](./SKILL.md) / [`android-battery-optimizer.zip`](./android-battery-optimizer.zip)：Antigravity / Agent Skill 定义与完整打包压缩包。

---

## 📄 开源许可证

本项目基于 [MIT License](./LICENSE) 协议开源。欢迎 Star、Fork 与改进！
