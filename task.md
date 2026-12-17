# Task

Sisa hasil review 2026-12-17, urut prioritas. Nomor tidak berubah walau task lain selesai.

## Ketahanan

- [ ] **1. Streaming response.** `FlowPipeline.forward` mem-buffer seluruh body (maks. 100 MB), jadi SSE tidak mengalir dan download besar menjadi 502. Stream langsung saat tidak ada script yang cocok.
- [ ] **2. Backpressure tunnel.** `RawRelay` (`WebSocket.swift`) menulis ke peer tanpa menunggu, padahal dipakai semua HTTPS di luar SSL Proxying List. Client yang lambat membuat data menumpuk di memori.
- [ ] **3. Batas flow di memori.** `AppModel.flows` terus bertambah selama sesi; rotasi 50 MB hanya berlaku di disk.

## Fitur

- [ ] **5. Resend / edit & resend**, termasuk sebagai tool MCP.
- [ ] **6. Breakpoint** untuk request dan response.
- [ ] **7. Simulasi jaringan lambat**; delay sekarang baru ada di Map Local.
- [ ] **8. HTTP/2 ke client.** `CertificateAuthority.serverContext` hanya menawarkan `http/1.1`, jadi gRPC lewat HTTP/2 belum bisa diinspeksi.

## Rilis

- [ ] **9. Notice lisensi dependency** di dalam app dan DMG (`make-app.sh`, `release.yml`).
- [ ] **10. Notarization** supaya peluncuran pertama tidak diblokir macOS.
- [ ] **11. `.gitignore` untuk file sesi** (`*.chls`, `*.chlz`, `*.proxymansessionv2`) supaya traffic asli tidak ikut ter-commit.
