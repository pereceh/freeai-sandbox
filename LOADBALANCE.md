# Load balancing VLESS: FreeAI + Antigravity VM

Satu alamat `vless.diher.eu.org`, satu Cloudflare Tunnel `freeai-vless`,
dua replica cloudflared + Xray (UUID VLESS yang sama). Cloudflare membagi
trafik ke replica yang hidup; import link di client tidak berubah.

## Node 1: FreeAI sandbox

- Sandbox restart tiap ~28 menit, proses mati, `/tmp` persisten.
- Pemulihan: di terminal FreeAI jalankan `sh vless.sh`.
- Pantauan otomatis tiap 30 menit dari Muse (silent, revival otomatis).

## Node 2: Google Antigravity VM (ditambah 2026-12-31)

- Sesi `agy --remote-agent` jalan di tmux `agyremote` 
  (pindah dari aapanel 2026-12-31 karena SSH aapanel putus lama;
  agy 1.6.7 di `~/.local/bin/agy`.
- Jendela hidup VM pola teramati: 15:00-22:52 WIB (freeze malam,
  reset allowance 15:00 WIB). Environment bisa berganti; proses
  (xray/cloudflared) mati saat freeze/ganti environment.
- Di dalam VM: `~/vless.sh` (salinan dari repo ini),
  `/tmp/vless-uuid` dan `/tmp/tunnel-token` mode 600,
  watchdog `/tmp/watchdog.sh` restart xray/cloudflared tiap 60 detik.

### Revival node Antigravity

1. attach tmux `agyremote`.
2. Pastikan sesi agy remote hidup (kirim pesan singkat, harus dibalas).
3. Lewat mode bash agy (`!...`) cek proses:
   `!pgrep -fa xray; pgrep -fa cloudflared; ls -la /tmp/vless-uuid /tmp/tunnel-token`
4. Kalau file secret masih ada tapi proses mati: `!sh ~/vless.sh`
5. Kalau environment baru (file hilang): transfer ulang bundle
   terenkripsi (vless.sh + uuid + token) dari Muse, dekripsi di VM,
   taruh uuid/token ke `/tmp` mode 600, lalu `sh ~/vless.sh`.
   Secret tidak pernah masuk repo/chat.
6. Verifikasi: output `VLESS-READY` + `watchdog-ok`, lalu dari luar
   WebSocket upgrade ke `https://vless.diher.eu.org/vless-ws` = 101,
   dan Cloudflare API tunnel connections menunjukkan 2 client replica.

## Catatan

- Kedua node memakai tunnel token + UUID yang sama persis; itu yang
  membuat satu alamat bisa di-load-balance Cloudflare.
- FreeAI menutup gap saat Antigravity freeze malam; Antigravity
  menutup gap restart 28-menitan FreeAI selama jendela hidupnya.
- Secret (`.tunnel-token`, `.vless-uuid`) hanya ada lokal mode 600,
  di-`.gitignore`, tidak pernah di-push.

## ALPN wajib http/1.1 (2026-12-31)

Import link client harus memuat `alpn=http%2F1.1`. Tanpa itu client
(v2rayNG/Xray baru) negosiasi ALPN h2 ke Cloudflare dan WebSocket
gagal/timeout walau endpoint balas 101. Terverifikasi traffic asli:
exit IP node Antigravity 136.119.14.4.

## Node 3: FreeAI sandbox kedua (2026-12-31 22:40 WIB)

- Chat: https://www.freeai.com/chat/7ae712db-d7ca-4c63-92e2-4e48bd8d59df
- Boot 22:40 WIB, offset ~7 menit dari sandbox pertama (boot :33),
  replica ketiga terverifikasi di Cloudflare 22:42 WIB (3 replica).
- Repo harus public agar FreeAI bisa membuka sandbox (private butuh
  GitHub App access + 2FA, ditolak Bro 2026-12-31). Secret tetap
  tidak di repo.
- Antigravity VM suspend saat idle (heartbeat gap 15-20 menit):
  keepalive di nzmubuntu tmux `agykeep` (`~/agy-keepalive.sh`)
  nyolek agyremote tiap 4 menit + restart cloudflared kalau mati.

## Jendela hidup Antigravity VM (catatan Bro 2027-01-01)

- Sesi lama (aapanel): hidup 15:00-22:52 WIB (7j52m), terbukti 28+29 Des.
- Sesi baru nzmubuntu (login 2026-12-31 19:19 WIB, VM boot ~19:05 WIB):
  masih hidup 2027-01-01 00:03 WIB, lewat jam freeze sesi lama.
  Keepalive 4 menit dari nzmubuntu aktif sejak 22:35 WIB.
  Jam mati sesi ini belum diketahui, catat saat replica drop.
