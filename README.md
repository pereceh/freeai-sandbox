# freeai-sandbox

VLESS di `vless.diher.eu.org` lewat Cloudflare Tunnel `freeai-vless`,
load balancing dua node: FreeAI sandbox + Google Antigravity VM.
Detail arsitektur dan revival: [LOADBALANCE.md](LOADBALANCE.md).

- `vless.sh` — jalanin Xray (VLESS WS `/vless-ws`, 127.0.0.1:10000)
  + cloudflared replica + watchdog. Butuh `/tmp/vless-uuid` dan
  `/tmp/tunnel-token` (mode 600, tidak ada di repo).
- `run.sh` — eksperimen lama Tailscale exit node di FreeAI sandbox
  (control plane Tailscale terfilter di sana, tidak dipakai lagi).
