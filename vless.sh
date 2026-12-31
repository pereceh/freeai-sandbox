#!/bin/sh
set -x
if [ ! -s /tmp/vless-uuid ] || [ ! -s /tmp/tunnel-token ]; then
  echo "File /tmp/vless-uuid dan /tmp/tunnel-token belum ada (sandbox baru?)."
  echo "Buat dulu dua file itu (chmod 600), lalu jalankan lagi: sh vless.sh"
  exit 1
fi
UUID=$(cat /tmp/vless-uuid)
TOKEN=$(cat /tmp/tunnel-token)
mkdir -p /tmp/xray /tmp/cloudflared
if [ ! -x /tmp/xray/xray ]; then
  curl -fsSL -o /tmp/xray.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip
  cd /tmp/xray && unzip -o /tmp/xray.zip xray geoip.dat geosite.dat >/dev/null && chmod +x xray
fi
if [ ! -x /tmp/cloudflared/cloudflared ]; then
  curl -fsSL -o /tmp/cloudflared/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  chmod +x /tmp/cloudflared/cloudflared
fi
cat > /tmp/xray/config.json <<EOF
{"log":{"loglevel":"warning"},"inbounds":[{"listen":"127.0.0.1","port":10000,"protocol":"vless","settings":{"clients":[{"id":"$UUID"}],"decryption":"none"},"streamSettings":{"network":"ws","wsSettings":{"path":"/vless-ws"}}}],"outbounds":[{"protocol":"freedom"}]}
EOF
pkill -f 'xray run' || true
pkill cloudflared || true
sleep 1
nohup /tmp/xray/xray run -c /tmp/xray/config.json > /tmp/xray.log 2>&1 &
nohup /tmp/cloudflared/cloudflared tunnel --no-autoupdate --protocol http2 run --token "$TOKEN" > /tmp/cloudflared.log 2>&1 &
sleep 8
ss -tlnp | grep 10000 || netstat -tlnp 2>/dev/null | grep 10000 || true
curl -s -o /dev/null -w "local-ws:%{http_code}\n" -H "Connection: Upgrade" -H "Upgrade: websocket" -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" http://127.0.0.1:10000/vless-ws
tail -5 /tmp/xray.log; tail -10 /tmp/cloudflared.log
echo VLESS-READY
cat > /tmp/watchdog.sh <<'WDEOS'
#!/bin/sh
while true; do
  pgrep -f 'xray run' >/dev/null || nohup /tmp/xray/xray run -c /tmp/xray/config.json >> /tmp/xray.log 2>&1 &
  pgrep cloudflared >/dev/null || nohup /tmp/cloudflared/cloudflared tunnel --no-autoupdate --protocol http2 run --token "$(cat /tmp/tunnel-token)" >> /tmp/cloudflared.log 2>&1 &
  date -u +%FT%TZ >> /tmp/heartbeat.log
  sleep 60
done
WDEOS
chmod +x /tmp/watchdog.sh
pgrep -f watchdog.sh >/dev/null || nohup /tmp/watchdog.sh > /dev/null 2>&1 &
echo watchdog-ok
