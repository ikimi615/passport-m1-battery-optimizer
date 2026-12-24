# Passport M1 Magisk 一体化模块（黑莓四点图标 + 永久 Doze + 省电守卫 v1.5）

文件：[`M1-BlackBerry-4Dot-PowerOpt-v1.5.zip`](./M1-BlackBerry-4Dot-PowerOpt-v1.5.zip)

## 适用环境
- **机型**：雷火 Passport M1（MT6877，Android 12，已实测官方 Google 融合正式版 `Hub-M1-Google` 与 LineageOS）
- **Root 环境**：Magisk v20.4+（已实测 Magisk v31.1）

## 包含内容
1. **经典黑莓四点状态栏图标**
   - `system/priv-app/BlackBerryStatusIcon/BlackBerryStatusIcon.apk`（`com.bb.statusberry`）
   - `system/etc/permissions/privapp-permissions-blackberry.xml`
   - `system/etc/sysconfig/hiddenapi-package-blackberry.xml`
   - `system/product/overlay/BlackBerrySlotOverlay.apk`（在状态栏注册 `blackberry` 槽位）
2. **永久开启系统 Doze & App Standby 叠加层（v1.5 新增）**
   - `system/product/overlay/AutoPowerModesOverlay.apk`（静态 RRO，设置 `android:bool/config_enableAutoPowerModes = true`）
   - 解决新版 Google 融合 ROM 重启后默认 `mLightEnabled=false / mDeepEnabled=false / mAppIdleEnabled=false` 导致息屏永远无法进入 Deep Doze 的问题。
3. **开机省电与零唤醒锁传感器守卫（`service.sh` v1.5）**
   - 开机停止 `mdnsd`、启用黑莓四点叠加层、强制开启 `dumpsys deviceidle enable all`、保持 `com.oixcloud.clash` Doze 白名单；
   - 开机 `+15s` / `+45s` 及首次解锁后多轮锁定 SIM 0 4G 节能频段（去除 5G `NR` 防回退）；
   - 首次解锁后 `+15s / +60s / +180s` 三轮执行 `active → idle` 隔离 `KeyMapper` / 微信 / `Spotify` 加速度计，并通过 `setsid` 启动零唤醒锁后台守卫（`CLOCK_MONOTONIC` 休眠不唤醒深睡，仅在硬件 `Active sensors:` 真正激活加速度计且微信/Spotify 不在前台时自动重隔离）。

## 刷入与卸载
- **刷入**：打开 Magisk → **模块** → **从本地安装** → 选择 `M1-BlackBerry-4Dot-PowerOpt-v1.5.zip` → 重启生效。
- **卸载**：在 Magisk 模块列表禁用或删除 `Passport M1 BlackBerry 4-Dot & Power Optimizer` 并重启即可完全还原，不修改 `/system` 分区。
