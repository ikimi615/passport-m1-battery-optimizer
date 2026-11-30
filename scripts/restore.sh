#!/bin/sh
# ==============================================================================
# Android Battery Settings Restore (Rollback to Stock Defaults)
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "${CYAN}======================================================${NC}"
echo "${CYAN}       恢复 Android 原厂默认电量与休眠配置            ${NC}"
echo "${CYAN}======================================================${NC}"

CURRENT_UID=$(id -u 2>/dev/null || echo "9999")

if [ "$CURRENT_UID" != "0" ] && [ "$CURRENT_UID" != "2000" ]; then
    if which su >/dev/null 2>&1 || [ -x /system/bin/su ] || [ -x /system/xbin/su ]; then
        echo "${YELLOW}[INFO] 正在申请 Root 提权 (su)...${NC}"
        exec su -c "sh \"$0\" \"$@\""
    else
        echo "${RED}[ERROR] 当前权限不足。本脚本需要 Root 权限或 ADB/Shizuku (Shell) 权限。${NC}"
        exit 1
    fi
fi

echo "正在将 DeviceIdle (Doze) 休眠参数重置为原厂默认值..."
device_config reset untrusted_defaults device_idle 2>/dev/null || true
dumpsys deviceidle reset >/dev/null 2>&1 || true

echo "正在恢复 Wi-Fi / 蓝牙扫描与打印发现服务默认状态..."
settings delete global wifi_scan_always_enabled 2>/dev/null || true
settings delete global ble_scan_always_enabled 2>/dev/null || true
settings delete global wifi_scan_throttled 2>/dev/null || true
settings delete global wifi_wakeup_enabled 2>/dev/null || true
settings delete global network_recommendations_enabled 2>/dev/null || true
settings delete global adaptive_connectivity_enabled 2>/dev/null || true
pm enable com.google.android.printservice.recommendation >/dev/null 2>&1 || true
pm enable com.android.bips >/dev/null 2>&1 || true

echo "正在恢复传感器状态与应用后台运行限制 (解除 AppOps 限制)..."
for SENSOR_PKG in io.github.sds100.keymapper com.tencent.mm; do
    cmd sensorservice reset-uid-state "$SENSOR_PKG" 2>/dev/null || true
done
cmd appops set --uid com.google.android.gms BLUETOOTH_SCAN allow 2>/dev/null || true

RESTRICTED_APPS="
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

for PKG in $RESTRICTED_APPS; do
    if pm list packages 2>/dev/null | grep -q "^package:$PKG$"; then
        cmd appops set "$PKG" RUN_ANY_IN_BACKGROUND default 2>/dev/null || true
        cmd appops set "$PKG" RUN_IN_BACKGROUND default 2>/dev/null || true
        cmd appops set "$PKG" WAKE_LOCK default 2>/dev/null || true
        cmd activity set-standby-bucket "$PKG" active 2>/dev/null || true
        echo "  - 已恢复: $PKG"
    fi
done

if [ "$CURRENT_UID" = "0" ] && [ -f /system/etc/init/bb_power_opt.rc ]; then
    if mount -o rw,remount /system 2>/dev/null; then
        rm -f /system/etc/init/bb_power_opt.rc
        sync
        mount -o ro,remount /system 2>/dev/null || true
        echo "  - 已移除开机自启配置 /system/etc/init/bb_power_opt.rc"
    fi
fi

echo ""
echo "${GREEN}✓ 所有电量、传感器与网络参数已成功恢复为系统默认设置！${NC}"
