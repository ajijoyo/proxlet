# Task

Sisa hasil review 2026-12-17, urut prioritas.

## Ketahanan

- [ ] **Streaming response.** `FlowPipeline.forward` mem-buffer seluruh body (maks. 100 MB), jadi SSE tidak mengalir dan download besar menjadi 502. Stream langsung saat tidak ada script yang cocok.
- [ ] **Backpressure tunnel.** `RawRelay` (`WebSocket.swift`) menulis ke peer tanpa menunggu, padahal dipakai semua HTTPS di luar SSL Proxying List. Client yang lambat membuat data menumpuk di memori.
- [ ] **Batas flow di memori.** `AppModel.flows` terus bertambah selama sesi; rotasi 50 MB hanya berlaku di disk.
- [ ] **File yatim saat rotasi log.** `FlowStore.rotateIfNeeded` membuang `flows.1.jsonl` lama tanpa menghapus file `bodies/` dan `websockets/` miliknya. Clear sudah membersihkannya, tapi tanpa Clear file terus bertambah.

## Fitur

- [ ] **Resend / edit & resend**, termasuk sebagai tool MCP.
- [ ] **Breakpoint** untuk request dan response.
- [ ] **Simulasi jaringan lambat**; delay sekarang baru ada di Map Local.
- [ ] **HTTP/2 ke client.** `CertificateAuthority.serverContext` hanya menawarkan `http/1.1`, jadi gRPC lewat HTTP/2 belum bisa diinspeksi.

## Rilis

- [ ] **Notice lisensi dependency** di dalam app dan DMG (`make-app.sh`, `release.yml`).
- [ ] **Notarization** supaya peluncuran pertama tidak diblokir macOS.
- [ ] **`.gitignore` untuk file sesi** (`*.chls`, `*.chlz`, `*.proxymansessionv2`) supaya traffic asli tidak ikut ter-commit.
