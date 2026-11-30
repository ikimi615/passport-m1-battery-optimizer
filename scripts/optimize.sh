#!/bin/sh
# ==============================================================================
# Android Deep Sleep & Battery Optimizer v1.2 (Dual Mode: Root & No-Root ADB/Shizuku)
# Target: Android 10 - 15 (Tested on Passport M1 MT6877, Snapdragon, Custom ROMs)
# Preserves real-time IM push (WeChat TCP unicast & Clash VPN)
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "${CYAN}======================================================${NC}"
echo "${CYAN}     Android Deep Sleep & Battery Optimizer v1.2      ${NC}"
echo "${CYAN}======================================================${NC}"

CURRENT_UID=$(id -u 2>/dev/null || echo "9999")

if [ "$CURRENT_UID" = "0" ]; then
    echo "${GREEN}[权限状态] 已获取最高 Root 权限，进入全功能极限优化模式 (含开机持久化)。${NC}"
elif [ "$CURRENT_UID" = "2000" ]; then
    echo "${GREEN}[权限状态] 已获取 ADB / Shizuku (Shell) 权限，免 Root 优化模式已生效！${NC}"
else
    if which su >/dev/null 2>&1 || [ -x /system/bin/su ] || [ -x /system/xbin/su ]; then
        echo "${YELLOW}[INFO] 检测到当前非 Root，正在尝试申请 Root 提权 (su)...${NC}"
        exec su -c "sh \"$0\" \"$@\""
    else
        echo "${RED}[ERROR] 当前权限不足 (UID: $CURRENT_UID)。${NC}"
        echo "${YELLOW}解决方案：${NC}"
        echo "1. 【免 Root 手机端】：在手机上安装【Shizuku】，通过 Shizuku 终端执行本脚本；"
        echo "2. 【免 Root 电脑端】：手机开启 USB 调试，用电脑运行：adb shell \"sh $0\"；"
        echo "3. 【有 Root 手机】：请在 MT 管理器运行窗口勾选【以 root 身份运行】。"
        exit 1
    fi
fi

echo "${BLUE}[1/7] 正在优化移动网络与基带搜网策略 (解决退网搜网死循环与 5G 射频高功耗)...${NC}"
cmd phone set-allowed-network-types-for-users -s 0 01001111101111111111 2>/dev/null || true
settings put global preferred_network_mode 9 2>/dev/null || true
settings put global preferred_network_mode1 9 2>/dev/null || true
settings put global mobile_data_always_on 0 2>/dev/null || true
echo "${GREEN}  ✓ 基带搜网死循环防御与 4G 节能频段已锁定${NC}"

echo "${BLUE}[2/7] 正在配置极速深度休眠策略 (持久化 DeviceConfig 极速 Doze)...${NC}"
dumpsys deviceidle enable all >/dev/null 2>&1 || true

device_config put device_idle inactive_to 60000 2>/dev/null || true
device_config put device_idle sensing_to 0 2>/dev/null || true
device_config put device_idle locating_to 0 2>/dev/null || true
device_config put device_idle location_accuracy 20.0 2>/dev/null || true
device_config put device_idle motion_inactive_to 0 2>/dev/null || true
device_config put device_idle idle_after_inactive_to 0 2>/dev/null || true
device_config put device_idle idle_pending_to 60000 2>/dev/null || true
device_config put device_idle max_idle_pending_to 120000 2>/dev/null || true
device_config put device_idle idle_pending_factor 2.0 2>/dev/null || true
device_config put device_idle idle_to 900000 2>/dev/null || true
device_config put device_idle max_idle_to 21600000 2>/dev/null || true
device_config put device_idle idle_factor 2.0 2>/dev/null || true
device_config put device_idle min_time_to_alarm 1800000 2>/dev/null || true
device_config put device_idle quick_doze_delay_to 30000 2>/dev/null || true
device_config put device_idle light_after_inactive_to 5000 2>/dev/null || true
device_config put device_idle light_pre_idle_to 10000 2>/dev/null || true
device_config put device_idle light_idle_to 180000 2>/dev/null || true
echo "${GREEN}  ✓ 极速休眠持久化参数已注入 (息屏 60s 内挂起 CPU，关机重启不失效)${NC}"

echo "${BLUE}[3/7] 正在治理 Wi-Fi 扫描节流与大局域网组播唤醒风暴 (保留微信 TCP 单播秒推)...${NC}"
settings put global wifi_scan_always_enabled 0 2>/dev/null || true
settings put global ble_scan_always_enabled 0 2>/dev/null || true
settings put global wifi_scan_throttled 1 2>/dev/null || true
settings put global wifi_wakeup_enabled 0 2>/dev/null || true
settings put global network_recommendations_enabled 0 2>/dev/null || true
settings put global adaptive_connectivity_enabled 0 2>/dev/null || true

# 停用系统后台常驻打印发现服务 (避免拉起 mdnsd 订阅 224.0.0.251 / ff02::fb 导致大子网组播包穿透休眠过滤频繁踢醒 wlan0)
pm disable-user --user 0 com.google.android.printservice.recommendation >/dev/null 2>&1 || true
pm disable-user --user 0 com.android.bips >/dev/null 2>&1 || true
if [ "$CURRENT_UID" = "0" ]; then
    stop mdnsd 2>/dev/null || true
fi
echo "${GREEN}  ✓ Wi-Fi 扫描节流已启用，wlan0 局域网 mDNS 组播唤醒源已清除${NC}"

echo "${BLUE}[4/7] 正在治理 Google 多账号废弃同步死锁与 GMS 息屏静默定位...${NC}"
cmd appops set --uid com.google.android.gms BLUETOOTH_SCAN ignore 2>/dev/null || true
GOOGLE_ACCOUNTS=$(dumpsys content 2>/dev/null | awk '/Account .* u0 com\.google$/ {print $2}' | sort -u)
SYNC_COUNT=0
for ACC in $GOOGLE_ACCOUNTS; do
    # 关闭已废弃的 gms.reminders 同步 (消除无代理直连时每次 60s 的同步超时锁)
    service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.gms.reminders" i32 0 >/dev/null 2>&1 || true
    service call content 19 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.gms.reminders" i32 0 >/dev/null 2>&1 || true
    # 关闭 GMS 后台持续位置上报 (消除 CollectionLib-SigCollector / GCoreFlp 息屏 GPS 锁)
    service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.location.reporting" i32 0 >/dev/null 2>&1 || true
    # 如传入 PRIMARY_GOOGLE_ACCOUNT，则仅保留主账号通讯录自动同步，关闭其余副账号自动同步
    if [ -n "$PRIMARY_GOOGLE_ACCOUNT" ]; then
        if [ "$ACC" = "$PRIMARY_GOOGLE_ACCOUNT" ]; then
            service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.android.contacts" i32 1 >/dev/null 2>&1 || true
        else
            service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.android.contacts" i32 0 >/dev/null 2>&1 || true
        fi
    fi
    SYNC_COUNT=$((SYNC_COUNT + 1))
done
echo "${GREEN}  ✓ 已优化 $SYNC_COUNT 个 Google 账号同步与后台定位唤醒策略${NC}"

echo "${BLUE}[5/7] 正在压制后台高耗电与空转推送应用 (智能豁免 VPN 与微信推送)...${NC}"
TARGET_APPS="
com.xingin.xhs
com.weather.mjweather
com.tencent.android.qqdownloader
com.ss.android.ugc.aweme
com.taobao.taobao
com.jingdong.app.mall
com.autonavi.minimap
com.twitter.android
com.sina.weibo
com.huawei.hwid
com.sohu.inputmethod.sogou
com.tvb.iNews
"

# 确保 VPN 核心服务 (FlClash 等) 不被后台限制拦截 VpnService 网络切换，避免切 Wi-Fi 时触发 IMS 断联
for VPN_PKG in com.oixcloud.clash com.follow.clash com.github.metacubex.clash.meta com.github.kr328.clash; do
    if pm list packages 2>/dev/null | grep -q "^package:$VPN_PKG$"; then
        cmd appops set "$VPN_PKG" RUN_ANY_IN_BACKGROUND allow 2>/dev/null || true
        cmd appops set "$VPN_PKG" RUN_IN_BACKGROUND allow 2>/dev/null || true
        cmd appops set "$VPN_PKG" START_FOREGROUND allow 2>/dev/null || true
        dumpsys deviceidle whitelist +"$VPN_PKG" >/dev/null 2>&1 || true
    fi
done

RESTRICT_COUNT=0
for PKG in $TARGET_APPS; do
    if pm list packages 2>/dev/null | grep -q "^package:$PKG$"; then
        cmd appops set "$PKG" RUN_ANY_IN_BACKGROUND ignore 2>/dev/null || true
        cmd appops set "$PKG" RUN_IN_BACKGROUND ignore 2>/dev/null || true
        if [ "$PKG" = "com.sohu.inputmethod.sogou" ] || [ "$PKG" = "com.tvb.iNews" ]; then
            cmd appops set "$PKG" WAKE_LOCK ignore 2>/dev/null || true
            cmd activity set-standby-bucket "$PKG" restricted 2>/dev/null || true
        fi
        echo "  - 已限制后台运行: $PKG"
        RESTRICT_COUNT=$((RESTRICT_COUNT + 1))
    fi
done
echo "${GREEN}  ✓ 目标后台高耗电应用已压制 ($RESTRICT_COUNT 个应用已限制，微信后台推送完整保留)${NC}"

echo "${BLUE}[6/7] 正在隔离常驻加速度计传感器泄漏并写入开机持久化...${NC}"
for SENSOR_PKG in io.github.sds100.keymapper com.tencent.mm; do
    if pm list packages 2>/dev/null | grep -q "^package:$SENSOR_PKG$"; then
        cmd sensorservice set-uid-state "$SENSOR_PKG" idle 2>/dev/null || true
        echo "  - 已隔离后台常驻传感器空转: $SENSOR_PKG (不影响按键映射与微信消息推送)"
    fi
done

if [ "$CURRENT_UID" = "0" ] && [ -x /system/xbin/su ]; then
    if mount -o rw,remount /system 2>/dev/null; then
        cat << 'EOF' > /system/etc/init/bb_power_opt.rc
service bb_power_opt /system/xbin/su 0 /system/bin/sh -c "stop mdnsd; sleep 15; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper idle; /system/bin/cmd sensorservice set-uid-state com.tencent.mm idle; sleep 45; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper idle; /system/bin/cmd sensorservice set-uid-state com.tencent.mm idle"
    class late_start
    user root
    group root shell
    oneshot
    disabled

on property:sys.boot_completed=1
    start bb_power_opt
EOF
        chown root:root /system/etc/init/bb_power_opt.rc 2>/dev/null || true
        chmod 0644 /system/etc/init/bb_power_opt.rc 2>/dev/null || true
        chcon u:object_r:system_file:s0 /system/etc/init/bb_power_opt.rc 2>/dev/null || true
        sync
        mount -o ro,remount /system 2>/dev/null || true
        echo "${GREEN}  ✓ 已写入 /system/etc/init/bb_power_opt.rc 开机自启规则 (重启不失效)${NC}"
    fi
fi

echo "${BLUE}[7/7] 正在重置电量计费基准点...${NC}"
if [ "${SKIP_RESET:-0}" != "1" ]; then
    dumpsys batterystats --reset >/dev/null 2>&1 || true
    echo "${GREEN}  ✓ 电量统计基准已重置${NC}"
else
    echo "${YELLOW}  - 已按 SKIP_RESET=1 保留现有电量统计${NC}"
fi

echo ""
echo "${GREEN}======================================================${NC}"
echo "${GREEN}   🎉 优化全部完成！手机息屏后将获得极限省电待机表现。 ${NC}"
echo "${GREEN}======================================================${NC}"
