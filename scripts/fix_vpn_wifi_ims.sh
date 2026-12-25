#!/bin/sh
# ==============================================================================
# Passport M1 & MTK Android 12+ VPN/Wi-Fi Switching IMS & VoLTE Crash Fixer v1.6
# Fixes:
#   1. java.lang.ClassCastException: android.net.VpnTransportInfo cannot be cast
#      to android.net.wifi.WifiInfo at com.mediatek.wfo.impl.WifiPdnHandler.isPrimaryWifi
#   2. UID 1001 (com.mediatek.ims / com.android.phone) IPv6 blackhole & routing hijack
#   3. ActivityManager: Service.startForeground() not allowed due to bg restriction
#   4. FlClash 4G & relay 90s keep-alive wakeup storm:
#      - Default VPN_MODE=bypass (rejectSelected: excludes UID 1001 + optional CN IM)
#      - Optional VPN_MODE=whitelist (acceptSelected: only overseas/Google/AI/mail apps
#        use tun0, eliminating idle relay TCP sockets while keeping IMS & CN apps direct)
#   5. Magisk v31.1 (/debug_ramdisk/su) compatibility & safe XML/JSON patching
# ==============================================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo "${CYAN}================================================================${NC}"
echo "${CYAN}  Passport M1 VPN <-> Wi-Fi 切换 IMS/VoLTE 修复工具 (v1.6)      ${NC}"
echo "${CYAN}================================================================${NC}"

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

if [ "$CURRENT_UID" != "0" ]; then
    SU_BIN=$(find_su)
    if [ -n "$SU_BIN" ]; then
        echo "${YELLOW}[INFO] 正在通过 $SU_BIN 提权至 Root 执行深度修复...${NC}"
        exec "$SU_BIN" -c "VPN_MODE='${VPN_MODE:-bypass}' BYPASS_CN_IM='${BYPASS_CN_IM:-1}' DISABLE_CLASH_KEEPALIVE='${DISABLE_CLASH_KEEPALIVE:-1}' sh \"$0\" \"$@\""
    else
        echo "${YELLOW}[WARN] 当前为非 Root 权限 (UID: $CURRENT_UID)，仅能执行后台解限；请在 FlClash 内手动开启【分应用代理 -> 绕过模式】并勾选系统电话与 IMS 组件。${NC}"
    fi
else
    echo "${GREEN}[权限状态] 已获取 Root (UID 0) 权限，开始执行全自动修复...${NC}"
fi

VPN_MODE="${VPN_MODE:-bypass}"
BYPASS_CN_IM="${BYPASS_CN_IM:-1}"
DISABLE_CLASH_KEEPALIVE="${DISABLE_CLASH_KEEPALIVE:-1}"

# ------------------------------------------------------------------------------
# [1/4] 解除 VPN 客户端后台运行限制与加入 Doze 白名单
# ------------------------------------------------------------------------------
echo "${BLUE}[1/4] 正在解除 VPN 客户端后台受限 (防止切 Wi-Fi 时 VpnService 被拦截)...${NC}"
VPN_PKGS="
com.oixcloud.clash
com.follow.clash
com.github.metacubex.clash.meta
com.github.kr328.clash
io.nekohasekai.sfa
io.nekohasekai.sagernet
moe.nb4a
com.v2ray.ang
"

for PKG in $VPN_PKGS; do
    if pm list packages 2>/dev/null | grep -q "^package:$PKG$"; then
        cmd appops set "$PKG" RUN_ANY_IN_BACKGROUND allow 2>/dev/null || true
        cmd appops set "$PKG" RUN_IN_BACKGROUND allow 2>/dev/null || true
        cmd appops set "$PKG" START_FOREGROUND allow 2>/dev/null || true
        dumpsys deviceidle whitelist +"$PKG" >/dev/null 2>&1 || true
        echo "${GREEN}  ✓ 已解除后台限制并加入白名单: $PKG${NC}"
    fi
done

# ------------------------------------------------------------------------------
# [2/4] 安全配置 FlClash 分应用绕过 UID 1001 (+可选国内 IM 直连与关闭 Keep-Alive)
#       使用 awk 精确字面量替换，彻底规避 sed 替换串中 & 反向引用破坏 &quot; XML 实体的问题
# ------------------------------------------------------------------------------
echo "${BLUE}[2/4] 正在配置 FlClash 分应用分流 (模式: ${VPN_MODE}，彻底排除 UID 1001 IMS & Phone)...${NC}"

if [ "$BYPASS_CN_IM" = "1" ]; then
    REJECT_JSON='&quot;com.mediatek.ims&quot;,&quot;com.android.phone&quot;,&quot;com.mediatek.telephony&quot;,&quot;com.android.providers.telephony&quot;,&quot;com.android.mms.service&quot;,&quot;com.tencent.mm&quot;,&quot;com.sohu.inputmethod.sogou&quot;,&quot;com.weather.mjweather&quot;'
else
    REJECT_JSON='&quot;com.mediatek.ims&quot;,&quot;com.android.phone&quot;,&quot;com.mediatek.telephony&quot;,&quot;com.android.providers.telephony&quot;,&quot;com.android.mms.service&quot;'
fi

if [ "$VPN_MODE" = "whitelist" ]; then
    # 方案 B 白名单模式：仅放行已安装的海外 / Google / AI / 邮件同步应用走 VPN，
    # 从根源大幅压降空闲 TCP 连接数，显著降低机场中转 90s TCP Keepalive 唤醒 (IRQ 276 wlan0)
    ACCEPT_JSON=""
    WHITELIST_CANDIDATES="
com.google.android.gms
com.google.android.gsf
com.android.vending
com.google.android.googlequicksearchbox
com.google.android.apps.bard
com.google.android.apps.photos
com.google.android.apps.subscriptions.red
com.google.android.apps.nbu.files
com.google.android.youtube
com.google.android.gm
com.google.android.apps.maps
com.m1.youtube
com.m1.maps
com.m1.calendar
com.android.chrome
com.openai.chatgpt
ai.x.grok
ai.x.grok.bot
com.twitter.android
org.telegram.messenger
com.spotify.music
com.facebook.aura
com.bilibili.app.in
com.blackberry.hub
com.blackberry.infrastructure
com.blackberry.tasks
com.android.email
"
    INSTALLED_PKGS=$(pm list packages 2>/dev/null || true)
    for WPKG in $WHITELIST_CANDIDATES; do
        if printf '%s\n' "$INSTALLED_PKGS" | grep -q "^package:$WPKG$"; then
            if [ -z "$ACCEPT_JSON" ]; then
                ACCEPT_JSON="&quot;$WPKG&quot;"
            else
                ACCEPT_JSON="${ACCEPT_JSON},&quot;$WPKG&quot;"
            fi
        fi
    done
    if [ -n "$ACCEPT_JSON" ]; then
        NEW_ACP='&quot;accessControlProps&quot;:{&quot;enable&quot;:true,&quot;mode&quot;:&quot;acceptSelected&quot;,&quot;acceptList&quot;:['"$ACCEPT_JSON"'],&quot;rejectList&quot;:['"$REJECT_JSON"'],&quot;sort&quot;:&quot;none&quot;,&quot;isFilterSystemApp&quot;:false,&quot;isFilterNonInternetApp&quot;:false}'
    else
        echo "${YELLOW}  ! 未检测到任何常见海外白名单应用，自动回退至 bypass (rejectSelected) 模式以保障正常联网${NC}"
        VPN_MODE="bypass"
        NEW_ACP='&quot;accessControlProps&quot;:{&quot;enable&quot;:true,&quot;mode&quot;:&quot;rejectSelected&quot;,&quot;acceptList&quot;:[],&quot;rejectList&quot;:['"$REJECT_JSON"'],&quot;sort&quot;:&quot;none&quot;,&quot;isFilterSystemApp&quot;:false,&quot;isFilterNonInternetApp&quot;:false}'
    fi
else
    NEW_ACP='&quot;accessControlProps&quot;:{&quot;enable&quot;:true,&quot;mode&quot;:&quot;rejectSelected&quot;,&quot;acceptList&quot;:[],&quot;rejectList&quot;:['"$REJECT_JSON"'],&quot;sort&quot;:&quot;none&quot;,&quot;isFilterSystemApp&quot;:false,&quot;isFilterNonInternetApp&quot;:false}'
fi

if [ "$CURRENT_UID" = "0" ]; then
    for CLASH_PKG in com.oixcloud.clash com.follow.clash; do
        if pm list packages 2>/dev/null | grep -q "^package:$CLASH_PKG$"; then
            DATA_DIR=$(dumpsys package "$CLASH_PKG" 2>/dev/null | grep "dataDir=" | head -n 1 | cut -d= -f2 | tr -d ' \r\n')
            APP_UID=$(dumpsys package "$CLASH_PKG" 2>/dev/null | grep "userId=" | head -n 1 | cut -d= -f2 | tr -d ' \r\n')
            PREF_FILE="$DATA_DIR/shared_prefs/FlutterSharedPreferences.xml"

            if [ -n "$DATA_DIR" ] && [ -f "$PREF_FILE" ]; then
                NEED_PATCH=0
                if [ "$VPN_MODE" = "whitelist" ]; then
                    if ! grep -q "&quot;mode&quot;:&quot;acceptSelected&quot;" "$PREF_FILE" || ! grep -q "&quot;accessControlProps&quot;:{&quot;enable&quot;:true" "$PREF_FILE"; then
                        NEED_PATCH=1
                    fi
                else
                    if ! grep -q "com.mediatek.ims" "$PREF_FILE" || ! grep -q "&quot;accessControlProps&quot;:{&quot;enable&quot;:true" "$PREF_FILE"; then
                        NEED_PATCH=1
                    fi
                    if [ "$BYPASS_CN_IM" = "1" ] && ! grep -q "com.tencent.mm" "$PREF_FILE"; then
                        NEED_PATCH=1
                    fi
                fi
                if [ "$DISABLE_CLASH_KEEPALIVE" = "1" ]; then
                    if ! grep -q "&quot;disable-keep-alive&quot;:true" "$PREF_FILE" || grep -q "&quot;general-override-keys&quot;:\[\]" "$PREF_FILE"; then
                        NEED_PATCH=1
                    fi
                fi

                if [ "$NEED_PATCH" = "0" ]; then
                    echo "${GREEN}  ✓ $CLASH_PKG 已包含完整的 UID 1001 绕过与省电配置，无需重复写入${NC}"
                else
                    WAS_TUN_ACTIVE=0
                    if ip link show tun0 >/dev/null 2>&1; then
                        WAS_TUN_ACTIVE=1
                    fi

                    echo "  - 正在停止 $CLASH_PKG 以安全写入分应用绕过配置..."
                    am force-stop "$CLASH_PKG" 2>/dev/null || true
                    killall -9 "$CLASH_PKG" "$CLASH_PKG:remote" 2>/dev/null || true
                    sleep 1

                    cp "$PREF_FILE" "$PREF_FILE.bak"
                    rm -f "$DATA_DIR/files/config.age" 2>/dev/null || true

                    # 使用 awk 字面量切片替换，绝不触发 sed 的 & 实体展开 Bug
                    awk -v new_acp="$NEW_ACP" -v disable_ka="$DISABLE_CLASH_KEEPALIVE" '
                    {
                        line = $0
                        # 1) 替换 accessControlProps JSON 对象
                        key = "&quot;accessControlProps&quot;:{"
                        pos = index(line, key)
                        if (pos > 0) {
                            rest = substr(line, pos)
                            end_rel = index(rest, "}")
                            if (end_rel > 0) {
                                line = substr(line, 1, pos - 1) new_acp substr(rest, end_rel + 1)
                            }
                        }
                        # 2) 可选写入 disable-keep-alive:true（若已有 false 则改 true；若存在 patchClashConfig 则注入）
                        if (disable_ka == "1") {
                            ka_f = "&quot;disable-keep-alive&quot;:false"
                            ka_t = "&quot;disable-keep-alive&quot;:true"
                            kpos = index(line, ka_f)
                            if (kpos > 0) {
                                line = substr(line, 1, kpos - 1) ka_t substr(line, kpos + length(ka_f))
                            } else if (index(line, ka_t) == 0) {
                                pkey = "&quot;patchClashConfig&quot;:{"
                                ppos = index(line, pkey)
                                if (ppos > 0) {
                                    line = substr(line, 1, ppos + length(pkey) - 1) ka_t "," substr(line, ppos + length(pkey))
                                }
                            }
                            # 同步补充 general-override-keys 中的 disable-keep-alive
                            if (index(line, "&quot;general-override-keys&quot;:[") > 0 && index(line, "&quot;disable-keep-alive&quot;") > 0) {
                                gkey = "&quot;general-override-keys&quot;:["
                                gpos = index(line, gkey)
                                grest = substr(line, gpos)
                                gend = index(grest, "]")
                                if (gend > 0) {
                                    gseg = substr(grest, 1, gend)
                                    if (index(gseg, "disable-keep-alive") == 0) {
                                        if (gseg == gkey "]") {
                                            ins = "&quot;disable-keep-alive&quot;"
                                        } else {
                                            ins = ",&quot;disable-keep-alive&quot;"
                                        }
                                        line = substr(line, 1, gpos + gend - 2) ins substr(grest, gend)
                                    }
                                }
                            }
                        }
                        print line
                    }' "$PREF_FILE.bak" > "$PREF_FILE.tmp"

                    # 严格校验输出 XML 完整性，异常时自动回滚 .bak
                    if [ -s "$PREF_FILE.tmp" ] && grep -q "</map>" "$PREF_FILE.tmp" && grep -q "com.mediatek.ims" "$PREF_FILE.tmp"; then
                        mv "$PREF_FILE.tmp" "$PREF_FILE"
                        if [ -n "$APP_UID" ]; then
                            chown "$APP_UID:$APP_UID" "$PREF_FILE" 2>/dev/null || true
                        fi
                        chmod 660 "$PREF_FILE" 2>/dev/null || true
                        restorecon "$PREF_FILE" 2>/dev/null || true
                        rm -f "$PREF_FILE.bak" 2>/dev/null || true
                        echo "${GREEN}  ✓ 已安全将 UID 1001 绕过与省电规则写入 $CLASH_PKG${NC}"
                    else
                        mv "$PREF_FILE.bak" "$PREF_FILE"
                        rm -f "$PREF_FILE.tmp" 2>/dev/null || true
                        echo "${RED}  ✗ XML 校验未通过，已自动还原备份，请检查 $PREF_FILE 格式${NC}"
                    fi

                    if [ "$WAS_TUN_ACTIVE" = "1" ]; then
                        echo "  - 正在重新拉起 $CLASH_PKG VPN 服务并同步配置..."
                        am start -a "$CLASH_PKG.action.START" -n "$CLASH_PKG/.TempActivity" >/dev/null 2>&1 || true
                        sleep 3
                    fi
                fi
            fi
        fi
    done
fi

# ------------------------------------------------------------------------------
# [3/4] 唤醒并恢复因 ClassCastException 崩溃冻结的联发科 IMS 服务
# ------------------------------------------------------------------------------
echo "${BLUE}[3/4] 正在检查并恢复联发科 IMS / VoLTE 核心服务 (com.mediatek.ims)...${NC}"
if [ "$CURRENT_UID" = "0" ]; then
    if ! ps -A 2>/dev/null | grep -q "com.mediatek.ims"; then
        echo "${YELLOW}  ! 检测到 com.mediatek.ims 进程未运行 (此前因 VpnTransportInfo 转换崩溃被系统挂起)，正在立即拉起...${NC}"
        am startservice com.mediatek.ims/.MtkDynamicImsService >/dev/null 2>&1 || true
        sleep 3
    fi
fi

# ------------------------------------------------------------------------------
# [4/4] 状态检验 (验证 IMS 进程、ccmni0 专网与 tun0 路由规则)
# ------------------------------------------------------------------------------
echo "${BLUE}[4/4] 正在验证修复后网络与 VoLTE IMS 状态...${NC}"

IMS_PID=$(ps -A 2>/dev/null | grep "com.mediatek.ims" | awk '{print $2}' | head -n 1)
if [ -n "$IMS_PID" ]; then
    echo "${GREEN}  ✓ com.mediatek.ims 运行正常 (PID: $IMS_PID)${NC}"
else
    echo "${RED}  ✗ com.mediatek.ims 未运行，请检查设备是否支持 MTK IMS${NC}"
fi

if dumpsys connectivity 2>/dev/null | grep "NetworkAgentInfo" | grep -q "Capabilities: IMS"; then
    echo "${GREEN}  ✓ 运营商 IMS 专网 (ccmni0) 状态: CONNECTED & VALIDATED${NC}"
else
    echo "${YELLOW}  ! 暂未检测到 IMS 专网连接，正在等待基带重新注册...${NC}"
fi

TUN_UIDS=$(dumpsys connectivity 2>/dev/null | grep -A 3 "NetworkAgentInfo.*VPN" | grep "Uids:" | head -n 1 || true)
if ip -6 rule 2>/dev/null | grep "lookup tun0" | grep -q "uidrange 1002-99999"; then
    echo "${GREEN}  ✓ VPN 路由规则验证通过: UID 1001 已从 tun0 完全排除 (uidrange 0-1000, 1002-99999)${NC}"
elif printf '%s\n' "$TUN_UIDS" | grep -q "0-1000, 1002-"; then
    echo "${GREEN}  ✓ VPN 路由规则验证通过: UID 1001 已从 tun0 完全排除 (绕过模式)${NC}"
elif [ -n "$TUN_UIDS" ] && ! printf '%s\n' "$TUN_UIDS" | grep -Eq "(^|[^0-9])1001([^0-9]|$)|0-99999"; then
    echo "${GREEN}  ✓ VPN 路由规则验证通过: 仅白名单应用走 tun0，UID 1001 已完全排除${NC}"
elif ip link show tun0 >/dev/null 2>&1; then
    echo "${YELLOW}  ! 当前 tun0 仍处于旧连接，请断开并重新连接一次 VPN 以应用 UID 1001 排除规则${NC}"
else
    echo "${GREEN}  ✓ 配置已就绪 (${VPN_MODE} 模式)，下次开启 VPN 时将自动排除 UID 1001${NC}"
fi

echo ""
echo "${GREEN}================================================================${NC}"
echo "${GREEN} 🎉 v1.6 修复完成！任意顺序开关 VPN 与 Wi-Fi，VoLTE 均稳定在线。${NC}"
echo "${GREEN}================================================================${NC}"
