#!/bin/sh
# ==============================================================================
# Android Battery & Standby Diagnostic Tool v1.6
# Checks Doze enabled state, 4G lock, MT6877 UART printk deadlock risk, camera HAL,
# Magisk guard, BlackBerry 4-dot overlay, dual-namespace Wi-Fi & active sensors
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo "${CYAN}======================================================${NC}"
echo "${CYAN}      Android 耗电分析与深度睡眠诊断工具 v1.6         ${NC}"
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
        echo "${YELLOW}[INFO] 检测到当前非 Root，正在通过 $SU_BIN 申请 Root 提权...${NC}"
        exec "$SU_BIN" -c "sh \"$0\" \"$@\""
    else
        echo "${RED}[ERROR] 当前权限不足。本诊断工具需要 Root 权限或 ADB/Shizuku (Shell) 权限。${NC}"
        exit 1
    fi
fi

echo "${BOLD}1. 电池硬件状态：${NC}"
BATT_LEVEL=$(dumpsys battery | grep "^  level:" | awk '{print $2}')
BATT_TEMP=$(dumpsys battery | grep "^  temperature:" | awk '{print $2}')
BATT_STATUS=$(dumpsys battery | grep "^  status:" | awk '{print $2}')
BATT_VOLT=$(dumpsys battery | grep "^  voltage:" | awk '{print $2}')

if [ -n "$BATT_TEMP" ]; then
    TEMP_C=$(awk "BEGIN {print $BATT_TEMP / 10}")
else
    TEMP_C="N/A"
fi

STATUS_DESC="未知"
case "$BATT_STATUS" in
    2) STATUS_DESC="充电中 (Charging)" ;;
    3) STATUS_DESC="放电中 (Discharging)" ;;
    4) STATUS_DESC="未充电 (Not charging)" ;;
    5) STATUS_DESC="已充满 (Full)" ;;
esac

echo "  当前电量: ${GREEN}${BATT_LEVEL}%${NC}"
echo "  机身温度: ${GREEN}${TEMP_C} °C${NC}"
echo "  供电状态: $STATUS_DESC (电压: ${BATT_VOLT} mV)"

echo ""
echo "${BOLD}2. 深度睡眠与运行时间分析 (BatteryStats)：${NC}"
STATS_SUMMARY=$(dumpsys batterystats --charged | grep -E "Time on battery:|Time on battery screen off:|Total run time:|Discharge:|Screen on:|Total partial wakelock time:" || true)
echo "$STATS_SUMMARY" | sed 's/^/  /'

echo ""
echo "${BOLD}3. 极速休眠总开关与防重置锁 (DeviceIdle / Doze)：${NC}"
DOZE_ALL=$(dumpsys deviceidle enabled all 2>/dev/null | tr -d ' \r\n' || echo "?")
DOZE_DEEP=$(dumpsys deviceidle enabled deep 2>/dev/null | tr -d ' \r\n' || echo "?")
DOZE_LIGHT=$(dumpsys deviceidle enabled light 2>/dev/null | tr -d ' \r\n' || echo "?")
DOZE_STATE=$(dumpsys deviceidle | grep -E "mState=|mLightState=" | tr '\n' ' ' || true)
SYNC_LOCKED=$(device_config is_sync_disabled_for_tests 2>/dev/null || echo "unknown")
INACTIVE_TO=$(device_config get device_idle inactive_to 2>/dev/null || echo "unset")
if [ "$DOZE_ALL" = "1" ]; then
    echo "  Doze 总开关: ${GREEN}已开启 (all=${DOZE_ALL}, deep=${DOZE_DEEP}, light=${DOZE_LIGHT})${NC}"
else
    echo "  Doze 总开关: ${RED}已关闭！(all=${DOZE_ALL}, deep=${DOZE_DEEP}, light=${DOZE_LIGHT}) — 息屏无法进深睡，请立即运行 optimize.sh 或刷入 AutoPowerModesOverlay${NC}"
fi
echo "  休眠状态机: ${GREEN}${DOZE_STATE}${NC}"
echo "  DeviceConfig 防重置锁: ${SYNC_LOCKED} (inactive_to=${INACTIVE_TO} ms)"
echo "  近期休眠历史 (最新 6 条):"
dumpsys deviceidle | awk '/Idling history:/, /^$/' | tail -n 6 | sed 's/^/  /'

echo ""
echo "${BOLD}4. 基带 4G 锁定、Wi-Fi 自适应与 MBO/OCE 踢线检测：${NC}"
NET_TYPES=$(cmd phone get-allowed-network-types-for-users -s 0 2>/dev/null || echo "N/A")
if printf '%s\n' "$NET_TYPES" | grep -q "NR"; then
    echo "  SIM 0 允许制式: ${YELLOW}含 5G NR (待机功耗较高，建议锁定 4G)${NC}"
else
    echo "  SIM 0 允许制式: ${GREEN}已锁定 4G 节能频段 (无 NR)${NC}"
fi
G_ADAPT=$(settings get global adaptive_connectivity_enabled 2>/dev/null || echo "null")
S_ADAPT=$(settings get secure adaptive_connectivity_enabled 2>/dev/null || echo "null")
W_SUSP=$(settings get global wifi_suspend_optimizations_enabled 2>/dev/null || echo "null")
echo "  Wi-Fi 参数: global.adaptive=${G_ADAPT} | secure.adaptive=${S_ADAPT} | wifi_suspend=${W_SUSP}"
MBO_CNT=$(dumpsys wifi 2>/dev/null | grep -c "REASON_FRAMEWORK_DISCONNECT_MBO_OCE" || true)
if [ "${MBO_CNT:-0}" -gt 10 ]; then
    echo "  企业 Wi-Fi MBO/OCE 踢线计数: ${YELLOW}${MBO_CNT} 次 (当前路由器频繁触发 802.11v 漫游扫描，建议更换 5GHz/稳定 Wi-Fi 或待机切 4G)${NC}"
else
    echo "  企业 Wi-Fi MBO/OCE 踢线计数: ${GREEN}${MBO_CNT:-0} 次 (正常)${NC}"
fi

echo ""
echo "${BOLD}5. Magisk 模块、串口 printk 黑屏风险、相机、组播与硬件传感器检测：${NC}"
SVC_STATE=$(getprop init.svc.bb_power_opt 2>/dev/null || echo "")
MDNSD_STATE=$(getprop init.svc.mdnsd 2>/dev/null || echo "")
GUARD_PID=$(ps -ef 2>/dev/null | grep -- "--guard-loop" | grep -v grep | awk '{print $2}' | head -n 1 || true)
BB_OVERLAY=$(cmd overlay list 2>/dev/null | grep "com.bb.statusbar.slotoverlay" | head -n 1 || echo "未安装")
echo "  mdnsd: ${MDNSD_STATE:-stopped} | bb_power_opt: ${SVC_STATE:-N/A} | 传感器守卫 PID: ${GUARD_PID:-未运行}"
echo "  黑莓四点叠加层: ${BB_OVERLAY}"
if [ -r /sys/module/mtk_printk_ctrl/parameters/disable_uart ]; then
    DU_VAL=$(cat /sys/module/mtk_printk_ctrl/parameters/disable_uart 2>/dev/null | tr -d ' \r\n')
    PK_VAL=$(cat /proc/sys/kernel/printk 2>/dev/null || echo "?")
    PK_LVL=$(printf '%s' "$PK_VAL" | awk '{print $1}')
    if [ "$DU_VAL" = "1" ] && [ "${PK_LVL:-9}" -le 1 ] 2>/dev/null; then
        echo "  MT6877 串口 printk 防黑屏: ${GREEN}已静默 (printk=${PK_VAL}, disable_uart=${DU_VAL})${NC}"
    else
        echo "  MT6877 串口 printk 防黑屏: ${RED}未静默！(printk=${PK_VAL}, disable_uart=${DU_VAL}) — 易饿死 console_sem 触发黑屏死锁，请升级刷入 v1.6 模块${NC}"
    fi
fi
CAM_CNT=$(dumpsys media.camera 2>/dev/null | awk -F': ' '/^Number of camera devices:/ {print $2; exit}' || echo "?")
if [ "${CAM_CNT:-0}" -ge 1 ] 2>/dev/null; then
    echo "  相机 HAL 设备数: ${GREEN}${CAM_CNT} 个 (正常)${NC}"
else
    echo "  相机 HAL 设备数: ${YELLOW}${CAM_CNT:-0} 个 (若刚插着 USB 重启，拔线后 v1.6 守护会自动重探恢复)${NC}"
fi
MDNS_SUB=$(ip maddr show dev wlan0 2>/dev/null | grep -E "224\.0\.0\.251|ff02::fb" || true)
if [ -z "$MDNS_SUB" ]; then
    echo "  wlan0 mDNS 组播过滤: ${GREEN}正常 (未订阅 224.0.0.251 / ff02::fb)${NC}"
else
    echo "  wlan0 mDNS 组播泄漏: ${YELLOW}检测到订阅 (易在大局域网引发频繁唤醒)${NC}"
    echo "$MDNS_SUB" | sed 's/^/    /'
fi
ACTIVE_SENSORS=$(dumpsys sensorservice 2>/dev/null | awk '/^Active sensors:/{flag=1;next}/^Socket Buffer size/{flag=0}flag' || true)
if [ -z "$ACTIVE_SENSORS" ]; then
    echo "  硬件传感器激活列表: ${GREEN}0 个 (全部传感器已断电休眠)${NC}"
else
    echo "  当前激活的硬件传感器:"
    echo "$ACTIVE_SENSORS" | sed 's/^/    /'
fi

echo ""
echo "${BOLD}6. Doze 用户白名单、同步队列与唤醒锁阻碍：${NC}"
echo "  用户白名单:"
dumpsys deviceidle whitelist 2>/dev/null | grep "^user," | sed 's/^/    /' || true
dumpsys content 2>/dev/null | grep -E "^Active Syncs:|^Pending Syncs:" | sed 's/^/  /' || true
BLOCKERS=$(dumpsys power | grep -A 5 "Suspend Blockers:" | grep "ref count" || true)
echo "  系统内核挂起阻碍计数:"
echo "$BLOCKERS" | sed 's/^/    /'

echo ""
echo "${BOLD}7. 近期电量消耗最大的应用 Top 5：${NC}"
dumpsys batterystats --charged | grep -A 8 "Estimated power use (mAh):" | head -n 8 | sed 's/^/  /'

echo ""
echo "${CYAN}======================================================${NC}"
echo "${GREEN}诊断完成。若 Doze=1、传感器激活为 0、无 5G NR 且未订阅 mDNS 组播，待机状态最佳！${NC}"
