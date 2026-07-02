#!/bin/bash
# 办公工具箱守护脚本 - 保持服务器和隧道运行
# 由 Hermes cronjob 定期调用

SITE_DIR="/d/Hermes/office-toolbox"
LOG_FILE="/tmp/toolbox_watchdog.log"
TUNNEL_LOG="/tmp/localtunnel.log"

echo "[$(date)] Watchdog check..." >> "$LOG_FILE"

# 1. 检查 HTTP Server
if ! curl -s -o /dev/null http://localhost:8080/ 2>/dev/null; then
    echo "  HTTP Server DOWN, restarting..." >> "$LOG_FILE"
    cd "$SITE_DIR" && python -m http.server 8080 > /tmp/httpserver.log 2>&1 &
    sleep 2
fi

# 2. 检查 Tunnel — 用保存的隧道 URL 做健康检查
if [ -f /tmp/current_tunnel_url.txt ]; then
    TUNNEL_URL=$(cat /tmp/current_tunnel_url.txt)
    if ! curl -s -o /dev/null "$TUNNEL_URL" 2>/dev/null; then
        echo "  Tunnel DOWN (URL: $TUNNEL_URL), restarting..." >> "$LOG_FILE"
        pkill -f "localtunnel" 2>/dev/null || true
        cd "$SITE_DIR" && npx localtunnel --port 8080 > "$TUNNEL_LOG" 2>&1 &
        sleep 5
    fi
else
    echo "  No tunnel URL on file, starting tunnel..." >> "$LOG_FILE"
    cd "$SITE_DIR" && npx localtunnel --port 8080 > "$TUNNEL_LOG" 2>&1 &
    sleep 5
fi

SITE_KEYWORD="政企办公效能工具集"

# 3. 获取当前隧道URL（从日志中提取）并保存
TUNNEL_URL=$(grep -oP 'your url is: \K\S+' "$TUNNEL_LOG" 2>/dev/null || grep -oP 'https://[a-z-]+\.loca\.lt' "$TUNNEL_LOG" 2>/dev/null)
if [ -n "$TUNNEL_URL" ]; then
    echo "  Tunnel URL: $TUNNEL_URL" >> "$LOG_FILE"
    echo "$TUNNEL_URL" > /tmp/current_tunnel_url.txt
fi

echo "[$(date)] Done." >> "$LOG_FILE"
