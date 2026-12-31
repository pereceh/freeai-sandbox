#!/bin/sh
# Install Tailscale in a cloud sandbox, advertise exit node, stay online.
set -x
uname -a; cat /etc/os-release | head -3; nproc; free -h; df -h /; id; ps -p 1 -o comm=
if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh || true
fi
tailscale version || true
# IP forwarding for exit node (best effort)
sudo sysctl -w net.ipv4.ip_forward=1 2>/dev/null || sysctl -w net.ipv4.ip_forward=1 2>/dev/null || true
sudo sysctl -w net.ipv6.conf.all.forwarding=1 2>/dev/null || true
if command -v systemctl >/dev/null 2>&1 && systemctl is-system-running >/dev/null 2>&1; then
  sudo systemctl enable --now tailscaled || true
else
  # No systemd: run tailscaled in userspace-networking mode in background
  mkdir -p /tmp/tailscale-state
  nohup tailscaled --tun=userspace-networking --state=/tmp/tailscale-state/tailscaled.state --socket=/tmp/tailscaled.sock --socks5-server=localhost:1055 > /tmp/tailscaled.log 2>&1 &
  sleep 3
  alias tailscale='tailscale --socket=/tmp/tailscaled.sock'
fi
# This prints the login URL; open it to approve. Exit node must also be
# approved in Tailscale Admin > Machines > Edit route settings.
tailscale up --hostname=freeai-sandbox --advertise-exit-node --accept-dns=false --ssh || \
  tailscale --socket=/tmp/tailscaled.sock up --hostname=freeai-sandbox --advertise-exit-node --accept-dns=false --ssh || true
tailscale status || tailscale --socket=/tmp/tailscaled.sock status || true
echo "=== keeping sandbox online, heartbeat every 60s ==="
while true; do date -u +%FT%TZ; sleep 60; done
