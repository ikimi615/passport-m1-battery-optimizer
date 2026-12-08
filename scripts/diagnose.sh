#!/bin/sh
# ==============================================================================
# Android Battery & Standby Diagnostic Tool v1.3
# Calculates real-time deep sleep ratio, Doze lock, boot service, multicast & sensor leaks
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
echo "${CYAN}      Android 耗电分析与深度睡眠诊断工具 v1.3         ${NC}"
echo "${CYAN}======================================================${NC}"

CURRENT_UID=$(id -u 2>/dev/null || echo "9999")

if [ "$CURRENT_UID" != "0" ] && [ "$CURRENT_UID" != "2000" ]; then
    if which su >/dev/null 2>&1 || [ -x /system/bin/su ] || [ -x /system/xbin/su ]; then
        echo "${YELLOW}[INFO] 检测到当前非 Root，正在尝试申请 Root 提权 (su)...${NC}"
        exec su -c "sh \"$0\" \"$@\""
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
echo "${BOLD}3. 极速休眠状态与防重置锁 (DeviceIdle / Doze)：${NC}"
DOZE_STATE=$(dumpsys deviceidle | grep -E "mState=|mLightState=" | tr '\n' ' ' || true)
SYNC_LOCKED=$(device_config is_sync_disabled_for_tests 2>/dev/null || echo "unknown")
INACTIVE_TO=$(device_config get device_idle inactive_to 2>/dev/null || echo "unset")
echo "  休眠状态机: ${GREEN}${DOZE_STATE}${NC}"
echo "  DeviceConfig 防重置锁: ${SYNC_LOCKED} (inactive_to=${INACTIVE_TO} ms)"
echo "  近期休眠历史 (最新 6 条):"
dumpsys deviceidle | grep -A 35 "Idling history:" | tail -n 6 | sed 's/^/  /'

echo ""
echo "${BOLD}4. 开机脚本、Wi-Fi 组播与常驻硬件传感器检测：${NC}"
SVC_STATE=$(getprop init.svc.bb_power_opt 2>/dev/null || echo "")
MDNSD_STATE=$(getprop init.svc.mdnsd 2>/dev/null || echo "")
echo "  开机服务 bb_power_opt: ${SVC_STATE:-未加载} | mdnsd: ${MDNSD_STATE:-stopped}"
MDNS_SUB=$(ip maddr show dev wlan0 2>/dev/null | grep -E "224\.0\.0\.251|ff02::fb" || true)
if [ -z "$MDNS_SUB" ]; then
    echo "  wlan0 mDNS 组播过滤: ${GREEN}正常 (未订阅 224.0.0.251 / ff02::fb)${NC}"
else
    echo "  wlan0 mDNS 组播泄漏: ${YELLOW}检测到订阅 (易在大局域网引发频繁唤醒)${NC}"
    echo "$MDNS_SUB" | sed 's/^/    /'
fi
SENSOR_SUMMARY=$(dumpsys sensorservice 2>/dev/null | grep "disabled clients:" | head -n 1 || true)
[ -n "$SENSOR_SUMMARY" ] && echo "  传感器客户端汇总: $SENSOR_SUMMARY"
ACTIVE_SENSORS=$(dumpsys sensorservice 2>/dev/null | awk '/^Active sensors:/{flag=1;next}/^Socket Buffer size/{flag=0}flag' || true)
if [ -z "$ACTIVE_SENSORS" ]; then
    echo "  硬件传感器激活列表: ${GREEN}0 个 (全部传感器已断电休眠)${NC}"
else
    echo "  当前激活的硬件传感器:"
    echo "$ACTIVE_SENSORS" | sed 's/^/    /'
fi

echo ""
echo "${BOLD}5. 后台流量黑名单与同步队列检测：${NC}"
echo "  $(cmd netpolicy list restrict-background-blacklist 2>/dev/null || echo 'N/A')"
dumpsys content 2>/dev/null | grep -E "^Active Syncs:|^Pending Syncs:" | sed 's/^/  /' || true

echo ""
echo "${BOLD}6. 后台唤醒锁阻碍检测 (WakeLock Blockers)：${NC}"
BLOCKERS=$(dumpsys power | grep -A 5 "Suspend Blockers:" | grep "ref count" || true)
echo "  系统内核挂起阻碍计数:"
echo "$BLOCKERS" | sed 's/^/    /'

echo ""
echo "${BOLD}7. 近期电量消耗最大的应用 Top 5：${NC}"
dumpsys batterystats --charged | grep -A 8 "Estimated power use (mAh):" | head -n 8 | sed 's/^/  /'

echo ""
echo "${CYAN}======================================================${NC}"
echo "${GREEN}诊断完成。若传感器激活为 0、未订阅 mDNS 组播、Doze 已锁定且深睡占比 > 90%，待机状态最佳！${NC}"
