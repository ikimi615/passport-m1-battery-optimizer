#!/bin/sh
# ==============================================================================
# Android Battery Settings Restore v1.6 (Rollback to Stock Defaults)
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "${CYAN}======================================================${NC}"
echo "${CYAN}       恢复 Android 原厂默认电量与休眠配置 (v1.6)     ${NC}"
echo "${CYAN}======================================================${NC}"

CURRENT_UID=$(id -u 2>/dev/null || echo "9999")

find_su() {
    for CANDIDATE in /debug_ramdisk/su /sbin/su /system/bin/su /system/xbin/su; do
        if [ -x "$CANDIDATE" ]; then
            echo "$CANDIDATE"
            return 0
        fi
    done
    which su 2>/dev/null || true
}

if [ "$CURRENT_UID" != "0" ] && [ "$CURRENT_UID" != "2000" ]; then
    SU_BIN=$(find_su)
    if [ -n "$SU_BIN" ]; then
        echo "${YELLOW}[INFO] 正在通过 $SU_BIN 申请 Root 提权...${NC}"
        exec "$SU_BIN" -c "sh \"$0\" \"$@\""
    else
        echo "${RED}[ERROR] 当前权限不足。本脚本需要 Root 权限或 ADB/Shizuku (Shell) 权限。${NC}"
        exit 1
    fi
fi

get_pkg_uid() {
    dumpsys package "$1" 2>/dev/null | awk -F= '/userId=/{gsub(/[^0-9]/, "", $2); print $2; exit}'
}

echo "正在解除 DeviceConfig 防重置锁并将 Doze 参数重置为原厂默认值..."
device_config set_sync_disabled_for_tests none 2>/dev/null || true
device_config reset untrusted_defaults device_idle 2>/dev/null || true
dumpsys deviceidle reset >/dev/null 2>&1 || true

echo "正在恢复 Wi-Fi / 蓝牙扫描与打印发现服务默认状态..."
settings delete global wifi_scan_always_enabled 2>/dev/null || true
settings delete global ble_scan_always_enabled 2>/dev/null || true
settings delete global wifi_scan_throttled 2>/dev/null || true
settings delete global wifi_wakeup_enabled 2>/dev/null || true
settings delete global network_recommendations_enabled 2>/dev/null || true
settings delete global wifi_suspend_optimizations_enabled 2>/dev/null || true
settings delete global adaptive_connectivity_enabled 2>/dev/null || true
settings delete secure adaptive_connectivity_enabled 2>/dev/null || true
pm enable com.google.android.printservice.recommendation >/dev/null 2>&1 || true
pm enable com.android.bips >/dev/null 2>&1 || true

echo "正在停止传感器守卫并恢复传感器状态、后台流量黑名单与应用后台运行限制..."
for PIDFILE in /dev/.m1_sensor_guard.pid /dev/.m1_camera_recover.pid; do
    if [ -f "$PIDFILE" ]; then
        GPID=$(cat "$PIDFILE" 2>/dev/null || true)
        [ -n "$GPID" ] && kill "$GPID" 2>/dev/null || true
        rm -f "$PIDFILE" 2>/dev/null || true
    fi
done
for SENSOR_PKG in io.github.sds100.keymapper com.tencent.mm com.spotify.music; do
    /system/bin/cmd sensorservice reset-uid-state "$SENSOR_PKG" 2>/dev/null || true
done
cmd appops set --uid com.google.android.gms BLUETOOTH_SCAN allow 2>/dev/null || true

RESTRICTED_APPS="
com.android.vending
com.google.android.googlequicksearchbox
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
ai.x.grok
ai.x.grok.bot
com.openai.chatgpt
com.facebook.aura
flar2.devcheck
ginlemon.iconpackstudio
"

for PKG in $RESTRICTED_APPS; do
    if pm list packages 2>/dev/null | grep -q "^package:$PKG$"; then
        PKG_UID=$(get_pkg_uid "$PKG")
        cmd appops set "$PKG" RUN_ANY_IN_BACKGROUND default 2>/dev/null || true
        cmd appops set "$PKG" RUN_IN_BACKGROUND default 2>/dev/null || true
        cmd appops set "$PKG" WAKE_LOCK default 2>/dev/null || true
        cmd activity set-standby-bucket "$PKG" active 2>/dev/null || true
        if [ -n "$PKG_UID" ]; then
            cmd netpolicy remove restrict-background-blacklist "$PKG_UID" >/dev/null 2>&1 || true
        fi
        echo "  - 已恢复: $PKG"
    fi
done

if [ "$CURRENT_UID" = "0" ]; then
    echo "正在恢复已禁用的 GMS / 搜狗 / TVB 后台推送组件..."
    for COMP in \
        com.google.android.gms/com.google.android.location.reporting.service.ReportingSyncService \
        com.google.android.gms/com.google.android.location.reporting.service.ReportingAndroidService \
        com.google.android.gms/com.google.android.location.reporting.service.UploadGcmTaskService \
        com.google.android.gms/com.google.android.location.reporting.service.GcmRegistrationReceiver \
        com.sohu.inputmethod.sogou/com.hihonor.push.sdk.PushReceiver \
        com.sohu.inputmethod.sogou/com.huawei.hms.support.api.push.PushReceiver \
        com.sohu.inputmethod.sogou/com.huawei.hms.support.api.push.PushMsgReceiver \
        com.sohu.inputmethod.sogou/com.huawei.hms.support.api.push.service.HmsMsgService \
        com.sohu.inputmethod.sogou/com.xiaomi.push.service.receivers.PingReceiver \
        com.sohu.inputmethod.sogou/com.tencent.android.mipush.XMPushMessageReceiver \
        com.sohu.inputmethod.sogou/com.tencent.qqlive.modules.vb.tips.impl.internal.tips.thirdpush.ThirdPushMiMessageReceiver \
        com.sohu.inputmethod.sogou/com.tencent.qqlive.modules.vb.tips.impl.internal.tips.thirdpush.ThirdPushVivoMessageReceiver \
        com.sohu.inputmethod.sogou/com.tencent.qqlive.modules.vb.tips.impl.internal.tips.thirdpush.hw.TipsHonorMessageService \
        com.sohu.inputmethod.sogou/com.tencent.qqlive.modules.vb.tips.impl.internal.tips.thirdpush.hw.TipsHmsMessageService \
        com.sohu.inputmethod.sogou/com.tencent.android.tpush.honor.HonorMessageService \
        com.sohu.inputmethod.sogou/com.heytap.msp.push.service.CompatibleDataMessageCallbackService \
        com.sohu.inputmethod.sogou/com.heytap.msp.push.service.DataMessageCallbackService \
        com.tvb.iNews/io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingReceiver \
        com.tvb.iNews/io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingBackgroundService \
        com.tvb.iNews/com.google.firebase.iid.FirebaseInstanceIdReceiver \
        com.tvb.iNews/com.huawei.hms.support.api.push.PushReceiver \
        com.tvb.iNews/com.huawei.hms.support.api.push.PushMsgReceiver \
        com.tvb.iNews/com.huawei.hms.flutter.push.receiver.BackgroundMessageBroadcastReceiver
    do
        pm enable "$COMP" >/dev/null 2>&1 || true
    done

    if [ -f /system/etc/init/bb_power_opt.rc ]; then
        if mount -o rw,remount /system 2>/dev/null; then
            rm -f /system/etc/init/bb_power_opt.rc
            sync
            mount -o ro,remount /system 2>/dev/null || true
            echo "  - 已移除开机自启配置 /system/etc/init/bb_power_opt.rc"
        fi
    fi
fi

echo ""
echo "${GREEN}✓ 所有电量、传感器、组件与网络参数已成功恢复为系统默认设置！${NC}"
echo "${YELLOW}提示：如曾刷入 Magisk 模块 m1-bb-status-power，可在 Magisk 管理器中一键禁用或卸载。${NC}"
