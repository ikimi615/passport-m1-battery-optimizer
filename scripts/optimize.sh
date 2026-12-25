#!/bin/sh
# ==============================================================================
# Android Deep Sleep & Battery Optimizer v1.6 (Dual Mode: Root & No-Root ADB/Shizuku)
# Target: Android 10 - 15 (Tested on Passport M1 MT6877 Hub-M1-Google & LineageOS)
# Preserves real-time IM push (WeChat TCP unicast & FlClash VPN)
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "${CYAN}======================================================${NC}"
echo "${CYAN}     Android Deep Sleep & Battery Optimizer v1.6      ${NC}"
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

if [ "$CURRENT_UID" = "0" ]; then
    echo "${GREEN}[权限状态] 已获取最高 Root 权限，进入全功能极限优化模式 (含组件禁用与开机持久化)。${NC}"
elif [ "$CURRENT_UID" = "2000" ]; then
    echo "${GREEN}[权限状态] 已获取 ADB / Shizuku (Shell) 权限，免 Root 优化模式已生效！${NC}"
else
    SU_BIN=$(find_su)
    if [ -n "$SU_BIN" ]; then
        echo "${YELLOW}[INFO] 检测到当前非 Root，正在通过 $SU_BIN 申请 Root 提权...${NC}"
        exec "$SU_BIN" -c "PRIMARY_GOOGLE_ACCOUNT='${PRIMARY_GOOGLE_ACCOUNT:-}' RESTRICT_GOOGLE_BG='${RESTRICT_GOOGLE_BG:-1}' SKIP_RESET='${SKIP_RESET:-0}' sh \"$0\" \"$@\""
    else
        echo "${RED}[ERROR] 当前权限不足 (UID: $CURRENT_UID)。本脚本需要 Root 权限或 ADB/Shizuku (Shell) 权限。${NC}"
        echo "${YELLOW}解决方案：${NC}"
        echo "1. 【免 Root 手机端】：在手机上安装【Shizuku】，通过 Shizuku 终端执行本脚本；"
        echo "2. 【免 Root 电脑端】：手机开启 USB 调试，用电脑运行：adb shell \"sh $0\"；"
        echo "3. 【有 Root 手机】：请在 MT 管理器运行窗口勾选【以 root 身份运行】。"
        exit 1
    fi
fi

get_pkg_uid() {
    dumpsys package "$1" 2>/dev/null | awk -F= '/userId=/{gsub(/[^0-9]/, "", $2); print $2; exit}'
}

echo "${BLUE}[1/7] 正在优化移动网络与基带搜网策略 (解决退网搜网死循环与 5G 射频高功耗)...${NC}"
cmd phone set-allowed-network-types-for-users -s 0 01001111101111111111 2>/dev/null || true
settings put global preferred_network_mode 9 2>/dev/null || true
settings put global preferred_network_mode1 9 2>/dev/null || true
settings put global mobile_data_always_on 0 2>/dev/null || true
echo "${GREEN}  ✓ 基带搜网死循环防御与 4G 节能频段已锁定 (去除 5G NR)${NC}"

echo "${BLUE}[2/7] 正在启用并锁定极速深度休眠策略 (Doze 强制启用 + DeviceConfig 防重置锁)...${NC}"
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
# 锁定 DeviceConfig 云端同步，防止 GMS Phenotype 静默将 device_idle 清空回 AOSP 默认值
device_config set_sync_disabled_for_tests persistent 2>/dev/null || true
DOZE_ON=$(dumpsys deviceidle enabled all 2>/dev/null | tr -d ' \r\n' || echo "0")
echo "${GREEN}  ✓ 极速休眠参数已写入并锁定防重置 (enabled_all=${DOZE_ON}，息屏 60s 内进深睡)${NC}"
echo "${YELLOW}  提示：若所刷 ROM 默认关闭 config_enableAutoPowerModes，请配合刷入仓库内 Magisk 模块 M1-BlackBerry-4Dot-PowerOpt-v1.6.zip 实现重启永久生效。${NC}"

echo "${BLUE}[3/7] 正在治理 Wi-Fi 扫描节流、双命名空间自适应连接与 mDNS 组播唤醒风暴...${NC}"
settings put global wifi_scan_always_enabled 0 2>/dev/null || true
settings put global ble_scan_always_enabled 0 2>/dev/null || true
settings put global wifi_scan_throttled 1 2>/dev/null || true
settings put global wifi_wakeup_enabled 0 2>/dev/null || true
settings put global network_recommendations_enabled 0 2>/dev/null || true
settings put global wifi_suspend_optimizations_enabled 1 2>/dev/null || true
# Android 12+ 的 AdaptiveConnectivityEnabledSettingObserver 读取 secure 命名空间，双写防漏
settings put global adaptive_connectivity_enabled 0 2>/dev/null || true
settings put secure adaptive_connectivity_enabled 0 2>/dev/null || true

# 停用系统后台常驻打印发现服务 (避免拉起 mdnsd 订阅 224.0.0.251 / ff02::fb 导致大子网组播包穿透休眠过滤频繁踢醒 wlan0)
pm disable-user --user 0 com.google.android.printservice.recommendation >/dev/null 2>&1 || true
pm disable-user --user 0 com.android.bips >/dev/null 2>&1 || true
if [ "$CURRENT_UID" = "0" ]; then
    stop mdnsd 2>/dev/null || true
fi
echo "${GREEN}  ✓ Wi-Fi 扫描节流与双命名空间自适应连接已关闭，wlan0 mDNS 组播唤醒源已清除${NC}"

echo "${BLUE}[4/7] 正在治理 Google 多账号同步超时死锁、GMS 位置上报复活与残留周期任务...${NC}"
cmd appops set --uid com.google.android.gms BLUETOOTH_SCAN ignore 2>/dev/null || true

# Root 下直接禁用 GMS location.reporting 后台服务组件，防止重启后 GMS 自动将各账号重新改回 1/true
if [ "$CURRENT_UID" = "0" ]; then
    for GMS_COMP in \
        com.google.android.gms/com.google.android.location.reporting.service.ReportingSyncService \
        com.google.android.gms/com.google.android.location.reporting.service.ReportingAndroidService \
        com.google.android.gms/com.google.android.location.reporting.service.UploadGcmTaskService \
        com.google.android.gms/com.google.android.location.reporting.service.GcmRegistrationReceiver
    do
        pm disable "$GMS_COMP" >/dev/null 2>&1 || true
    done
    echo "  - 已禁用 GMS location.reporting 4 个后台上报组件 (防重启复活)"
fi

GOOGLE_ACCOUNTS=$(dumpsys content 2>/dev/null | awk '/^Account .* u0 com\.google$/ {print $2}' | sort -u)
SYNC_COUNT=0
for ACC in $GOOGLE_ACCOUNTS; do
    # 关闭已废弃的 gms.reminders 同步 (syncAuto=0 + isSyncable=0)
    service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.gms.reminders" i32 0 >/dev/null 2>&1 || true
    service call content 19 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.gms.reminders" i32 0 >/dev/null 2>&1 || true
    # 关闭 GMS 后台持续位置上报 (补齐 code 19 isSyncable=0 防止自动恢复)
    service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.location.reporting" i32 0 >/dev/null 2>&1 || true
    service call content 19 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.location.reporting" i32 0 >/dev/null 2>&1 || true
    # 清理卡在未初始化状态 (isSyncable=-1) 导致反复重试的 Google Keep 同步
    KEEP_SYNCABLE=$(dumpsys content 2>/dev/null | awk -v acc="$ACC" '$1=="Account" && $2==acc {in_acc=1; next} $1=="Account" {in_acc=0} in_acc && $1=="com.google.android.keep" {print $2; exit}')
    if [ "$KEEP_SYNCABLE" = "-1" ]; then
        service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.keep" i32 0 >/dev/null 2>&1 || true
        service call content 19 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.google.android.keep" i32 0 >/dev/null 2>&1 || true
    fi
    # 如传入 PRIMARY_GOOGLE_ACCOUNT，则仅保留主账号通讯录/日历/Tasks/Gmail 自动同步，关闭其余副账号后台自动同步
    if [ -n "$PRIMARY_GOOGLE_ACCOUNT" ]; then
        if [ "$ACC" = "$PRIMARY_GOOGLE_ACCOUNT" ]; then
            service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "com.android.contacts" i32 1 >/dev/null 2>&1 || true
        else
            for AUTH in com.android.contacts com.android.calendar com.google.android.calendar.tasks gmail-ls; do
                service call content 12 i32 1 s16 "$ACC" s16 "com.google" i32 -1 s16 "$AUTH" i32 0 >/dev/null 2>&1 || true
            done
        fi
    fi
    SYNC_COUNT=$((SYNC_COUNT + 1))
done

# 清理残留的 SyncManagerJob 24h 周期调度任务 (JobId=xxxxxx)
ORPHAN_JOBS=$(dumpsys content 2>/dev/null | awk '/location\.reporting|gms\.reminders/ {for(i=1;i<=NF;i++) if($i ~ /^JobId=/){sub("JobId=","",$i); print $i}}' | sort -u)
for JID in $ORPHAN_JOBS; do
    cmd jobscheduler cancel -u 0 android "$JID" >/dev/null 2>&1 || true
    echo "  - 已清除残留定位/提醒周期任务: android/#$JID"
done

# 压制无 VPN 直连国内网络时 Play 商店 / Google App 的 180s 后台超时死循环
# 注意：如常开 VPN 且需要 Play Integrity (如 X/Twitter 登录验证)，请传 RESTRICT_GOOGLE_BG=0 跳过 Play 商店后台限制
if [ "${RESTRICT_GOOGLE_BG:-1}" = "1" ]; then
    dumpsys deviceidle whitelist -com.google.android.googlequicksearchbox >/dev/null 2>&1 || true
    for G_PKG in com.android.vending com.google.android.googlequicksearchbox; do
        if pm list packages 2>/dev/null | grep -q "^package:$G_PKG$"; then
            G_UID=$(get_pkg_uid "$G_PKG")
            cmd appops set "$G_PKG" RUN_ANY_IN_BACKGROUND ignore 2>/dev/null || true
            cmd appops set "$G_PKG" RUN_IN_BACKGROUND ignore 2>/dev/null || true
            cmd appops set "$G_PKG" WAKE_LOCK ignore 2>/dev/null || true
            cmd activity set-standby-bucket "$G_PKG" restricted 2>/dev/null || true
            if [ -n "$G_UID" ]; then
                cmd netpolicy remove restrict-background-whitelist "$G_UID" >/dev/null 2>&1 || true
                cmd netpolicy add restrict-background-blacklist "$G_UID" >/dev/null 2>&1 || true
            fi
            echo "  - 已压制无代理后台超时死循环: $G_PKG (不影响前台使用)"
        fi
    done
fi
echo "${GREEN}  ✓ 已优化 $SYNC_COUNT 个 Google 账号同步与后台超时锁策略${NC}"

echo "${BLUE}[5/7] 正在压制后台高耗电与 AI/社交偷跑应用 (智能豁免 VPN、微信推送与黑莓 Hub)...${NC}"
TARGET_APPS="
com.xingin.xhs
com.weather.mjweather
com.tencent.android.qqdownloader
com.ss.android.ugc.aweme
com.taobao.taobao
com.jingdong.app.mall
com.autonavi.minimap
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
        case "$PKG" in
            com.sohu.inputmethod.sogou|com.tvb.iNews)
                PKG_UID=$(get_pkg_uid "$PKG")
                cmd appops set "$PKG" WAKE_LOCK ignore 2>/dev/null || true
                cmd activity set-standby-bucket "$PKG" restricted 2>/dev/null || true
                if [ -n "$PKG_UID" ]; then
                    cmd netpolicy add restrict-background-blacklist "$PKG_UID" >/dev/null 2>&1 || true
                fi
                ;;
            ai.x.grok|ai.x.grok.bot|com.openai.chatgpt|com.facebook.aura|flar2.devcheck|ginlemon.iconpackstudio)
                cmd appops set "$PKG" WAKE_LOCK ignore 2>/dev/null || true
                cmd activity set-standby-bucket "$PKG" restricted 2>/dev/null || true
                ;;
        esac
        echo "  - 已限制后台运行: $PKG"
        RESTRICT_COUNT=$((RESTRICT_COUNT + 1))
    fi
done

# Root 下进一步禁用搜狗输入法内置第三方推送与 TVB iNews FCM/HMS 后台推送 (不影响本地打字与前台阅读)
if [ "$CURRENT_UID" = "0" ]; then
    if pm list packages 2>/dev/null | grep -q "^package:com.sohu.inputmethod.sogou$"; then
        for S_COMP in \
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
            com.sohu.inputmethod.sogou/com.heytap.msp.push.service.DataMessageCallbackService
        do
            pm disable "$S_COMP" >/dev/null 2>&1 || true
        done
    fi
    if pm list packages 2>/dev/null | grep -q "^package:com.tvb.iNews$"; then
        for T_COMP in \
            com.tvb.iNews/io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingReceiver \
            com.tvb.iNews/io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingBackgroundService \
            com.tvb.iNews/com.google.firebase.iid.FirebaseInstanceIdReceiver \
            com.tvb.iNews/com.huawei.hms.support.api.push.PushReceiver \
            com.tvb.iNews/com.huawei.hms.support.api.push.PushMsgReceiver \
            com.tvb.iNews/com.huawei.hms.flutter.push.receiver.BackgroundMessageBroadcastReceiver
        do
            pm disable "$T_COMP" >/dev/null 2>&1 || true
        done
    fi
fi
echo "${GREEN}  ✓ 目标后台高耗电应用已压制 ($RESTRICT_COUNT 个应用已限制，微信推送/VPN/黑莓 Hub 完整保留)${NC}"

echo "${BLUE}[6/7] 正在隔离常驻加速度计泄漏、静默 MT6877 串口 printk 防黑屏并配置开机持久守卫...${NC}"
for SENSOR_PKG in io.github.sds100.keymapper com.tencent.mm com.spotify.music; do
    if pm list packages 2>/dev/null | grep -q "^package:$SENSOR_PKG$"; then
        # 先切 active 再切 idle，绕过 AOSP SensorService 在覆写状态已为 idle 时跳过禁用现有连接的坑
        /system/bin/cmd sensorservice set-uid-state "$SENSOR_PKG" active 2>/dev/null || true
        /system/bin/cmd sensorservice set-uid-state "$SENSOR_PKG" idle 2>/dev/null || true
        echo "  - 已强制隔离后台常驻传感器: $SENSOR_PKG (不影响按键映射、微信推送与音乐播放)"
    fi
done

if [ "$CURRENT_UID" = "0" ]; then
    # 立即静默 MT6877 ttyS0 串口 printk，防止刷屏饿死 console_sem 锁死 hwcomposer FBIOBLANK 引发黑屏死锁
    if [ -e /sys/module/mtk_printk_ctrl/parameters/disable_uart ]; then
        echo "1 4 1 7" > /proc/sys/kernel/printk 2>/dev/null || true
        echo 1 > /sys/module/mtk_printk_ctrl/parameters/disable_uart 2>/dev/null || true
        [ -e /proc/mtprintk ] && echo 0 > /proc/mtprintk 2>/dev/null || true
        echo "${GREEN}  ✓ 已静默 MT6877 串口 printk (printk=1 4 1 7, disable_uart=1)，消除 console_sem 黑屏死锁风险${NC}"
    fi
    if [ -x /data/adb/modules/m1-bb-status-power/service.sh ]; then
        /system/bin/sh /data/adb/modules/m1-bb-status-power/service.sh --silence-printk 2>/dev/null || true
        /system/bin/sh /data/adb/modules/m1-bb-status-power/service.sh --start-guard-only 2>/dev/null || true
        echo "${GREEN}  ✓ 检测到 Magisk 模块 m1-bb-status-power，已拉起零唤醒锁守卫与相机/串口保护${NC}"
    elif mount -o rw,remount /system 2>/dev/null; then
        # 非 Magisk 动态分区旧系统回退写入 /system/etc/init/bb_power_opt.rc
        cat << 'EOF' > /system/etc/init/bb_power_opt.rc
service bb_power_opt /system/bin/sh -c "sleep 15; /system/bin/dumpsys deviceidle enable all; /system/bin/cmd phone set-allowed-network-types-for-users -s 0 01001111101111111111; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper active; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper idle; /system/bin/cmd sensorservice set-uid-state com.tencent.mm active; /system/bin/cmd sensorservice set-uid-state com.tencent.mm idle; /system/bin/cmd sensorservice set-uid-state com.spotify.music active; /system/bin/cmd sensorservice set-uid-state com.spotify.music idle; sleep 45; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper active; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper idle; /system/bin/cmd sensorservice set-uid-state com.tencent.mm active; /system/bin/cmd sensorservice set-uid-state com.tencent.mm idle; /system/bin/cmd sensorservice set-uid-state com.spotify.music active; /system/bin/cmd sensorservice set-uid-state com.spotify.music idle; sleep 120; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper active; /system/bin/cmd sensorservice set-uid-state io.github.sds100.keymapper idle; /system/bin/cmd sensorservice set-uid-state com.tencent.mm active; /system/bin/cmd sensorservice set-uid-state com.tencent.mm idle; /system/bin/cmd sensorservice set-uid-state com.spotify.music active; /system/bin/cmd sensorservice set-uid-state com.spotify.music idle"
    class late_start
    user shell
    group shell
    seclabel u:r:shell:s0
    oneshot
    disabled

on property:sys.boot_completed=1
    stop mdnsd

on property:sys.boot_completed=1 && property:sys.user.0.ce_available=true
    start bb_power_opt
EOF
        chown root:root /system/etc/init/bb_power_opt.rc 2>/dev/null || true
        chmod 0644 /system/etc/init/bb_power_opt.rc 2>/dev/null || true
        chcon u:object_r:system_file:s0 /system/etc/init/bb_power_opt.rc 2>/dev/null || true
        sync
        mount -o ro,remount /system 2>/dev/null || true
        echo "${GREEN}  ✓ 已写入 SELinux Enforcing 兼容版 /system/etc/init/bb_power_opt.rc (重启自动生效)${NC}"
    else
        echo "${YELLOW}  - 当前 /system 为只读动态分区，请刷入 Magisk 模块 M1-BlackBerry-4Dot-PowerOpt-v1.6.zip 实现无系统开机持久化${NC}"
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
echo "${GREEN}   🎉 v1.6 优化全部完成！手机息屏后将获得极限省电待机。 ${NC}"
echo "${GREEN}======================================================${NC}"
