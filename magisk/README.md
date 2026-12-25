# Passport M1 Magisk 一体化模块（黑莓四点图标 + 永久 Doze + 防黑屏/相机自愈守卫 v1.6）

文件：[`M1-BlackBerry-4Dot-PowerOpt-v1.6.zip`](./M1-BlackBerry-4Dot-PowerOpt-v1.6.zip)

## 适用环境
- **机型**：雷火 Passport M1（MT6877，Android 12，已实测官方 Google 融合正式版 `PASSPORT-M1-V1.3-user` / `Hub-M1-Google` 与 LineageOS）
- **Root 环境**：Magisk v20.4+（已实测 Magisk v31.1）

## 包含内容
1. **经典黑莓四点状态栏图标**
   - `system/priv-app/BlackBerryStatusIcon/BlackBerryStatusIcon.apk`（`com.bb.statusberry`）
   - `system/etc/permissions/privapp-permissions-blackberry.xml`
   - `system/etc/sysconfig/hiddenapi-package-blackberry.xml`
   - `system/product/overlay/BlackBerrySlotOverlay.apk`（在状态栏注册 `blackberry` 槽位）
2. **永久开启系统 Doze & App Standby 叠加层**
   - `system/product/overlay/AutoPowerModesOverlay.apk`（静态 RRO，设置 `android:bool/config_enableAutoPowerModes = true`）
   - 解决新版 Google 融合 ROM 重启后默认 `mLightEnabled=false / mDeepEnabled=false / mAppIdleEnabled=false` 导致息屏永远无法进入 Deep Doze 的问题。
3. **开机省电、防黑屏与相机自愈守卫（`service.sh` v1.6 全面加固）**
   - **v1.6 新增：MT6877 `ttyS0` 串口 `printk` 自动静默（根治黑屏与卡开机动画死锁）**：
     - 实机内核栈实证 `PASSPORT-M1-V1.3-user` 出厂保留了 `console=ttyS0,921600n1` + `mtk_printk_ctrl.disable_uart=0` + `printk=7 4 1 7` 且注释了 `/vendor/etc/init/mtklog.rc` 的开机关闭触发；高负载下 MT6877 驱动日志同步刷写低速串口，持续抢占内核全局信号量 `console_sem`，在亮/息屏调用 `FBIOBLANK`（`do_fb_ioctl -> down(&console_sem)`）时将 `hwcomposer` 永久饿死在 D 状态，触发黑屏或 Watchdog 反复软重启卡黑莓发光方框动画。
     - `service.sh` 内置 `silence_uart_printk()`，在 `late_start` 最早期、`boot_completed`、`+5s / +15s / +45s`、首次解锁 `+15s` 及 5 分钟零唤醒锁守卫循环中写入 `printk = 1 4 1 7`、`disable_uart = 1`、`/proc/mtprintk = 0` 并持续防回弹。
   - **v1.6 新增：插着 USB 重启后拔线自动重探恢复相机**：
     - 检测开机 `camera_count=0`（USB 供电与 FUSB340 / LDO_3300 相机电源轨竞争）时，后台挂起轻量监听器等待拔线，拔线稳定 2 秒后自动重启 `camerahalserver` 重探相机（最多重试 3 次，并在 `--guard-loop` 内提供兜底自愈），无需二次重启。
   - **开机 4G 锁、Doze 白名单加固与零唤醒锁加速度计守卫**：
     - 开机停止 `mdnsd`、启用黑莓四点叠加层、强制 `dumpsys deviceidle enable all`、在解锁后复写外置合并存储应用的 Doze 白名单（`com.tencent.mm`、`com.oixcloud.clash`）、多轮锁定 SIM 0 4G 节能频段（去 5G `NR`）；
     - 首次解锁后 `+15s / +60s / +180s` 隔离 `KeyMapper` / 微信 / `Spotify` 加速度计，并以 `setsid` 启动零唤醒锁 `CLOCK_MONOTONIC` 守护进程（深睡不唤醒 CPU）。

## 常用运维检测命令
```bash
# 验证 MT6877 串口 printk 静默状态（预期：printk=1 4 1 7 disable_uart=1）
adb shell "/debug_ramdisk/su -c 'sh /data/adb/modules/m1-bb-status-power/service.sh --check-printk'"

# 验证相机设备数与 USB 状态（预期：camera_count=2）
adb shell "/debug_ramdisk/su -c 'sh /data/adb/modules/m1-bb-status-power/service.sh --check-camera'"
```

## 刷入与卸载
- **刷入**：打开 Magisk → **模块** → **从本地安装** → 选择 `M1-BlackBerry-4Dot-PowerOpt-v1.6.zip` → 重启生效。
- **卸载**：在 Magisk 模块列表禁用或删除 `Passport M1 BlackBerry 4-Dot & Power Optimizer` 并重启即可完全还原，不修改 `/system` 分区。
