# Task

Sisa hasil review 2026-12-17. Nomor tidak berubah walau task lain selesai.

Saran urutan: 5, lalu 1 (hanya kalau stream CCTV terbukti rusak). Nomor 2 prioritas rendah.

## Ketahanan

### 1. Streaming response
- [ ] `FlowPipeline.forward` mem-buffer seluruh body (maks. 100 MB) sebelum dikirim ke client.

Terdampak: host di SSL Proxying List dan `http://` biasa. Tidak terdampak: HTTPS di luar list (diteruskan mentah) dan WebSocket.
Gejala: SSE dan live stream (MJPEG, HTTP-FLV) tidak mengalir, download di atas 100 MB menjadi 502. HLS umumnya tetap jalan.

| Opsi | Pro | Kontra |
|---|---|---|
| A. Masukkan host stream ke Exclude | Tanpa ubah kode, langsung jalan | Isi request host itu tidak terlihat |
| B. Stream hanya `text/event-stream`, `video/*`, `multipart/x-mixed-replace` | API JSON tetap lewat jalur lama, risiko kecil | Download besar bertipe lain tetap 502 |
| C. Stream semua response | Paling lengkap, batas 100 MB hilang, RAM hemat | Risiko regresi di semua traffic yang didekripsi |

Kontra B dan C: script `onResponse` tetap butuh body utuh; error di tengah stream tidak bisa menjadi 502; body di log harus dipotong; flow baru muncul setelah stream selesai kecuali UI diubah; perlu backpressure.

Keputusan sementara: A dulu kalau rusak, B kalau isi request host itu perlu dilihat, C belum sepadan.
Langkah berikut: buka CCTV di staging dengan Proxlet menyala, lalu cek format stream di log. Per 2026-12-17 belum ada traffic CCTV di log.

### 2. Backpressure tunnel (prioritas rendah)
- [ ] `RawRelay` (`WebSocket.swift`) menulis ke peer tanpa menunggu; dipakai HTTPS di luar SSL Proxying List dan WebSocket.

- Pro: RAM tetap kecil saat upload besar dari Mac, download yang di-pause, atau client lambat. Perubahan terpusat di `RawRelay`.
- Kontra: salah mengatur jeda baca bisa membuat koneksi macet. Manfaatnya kecil untuk pemakaian sekarang (testing app, bukan transfer besar).

### 3. Batas flow di memori
- [ ] `AppModel.flows` terus bertambah selama sesi; rotasi 50 MB hanya berlaku di disk.

- Pro: RAM stabil di sesi panjang. Membuang flow tertua adalah solusi termudah.
- Kontra: flow lama hilang dari daftar. Alternatifnya memuat body dari disk saat dibuka, tapi perubahannya lebih besar.

## Fitur

### 5. Resend / edit & resend
- [ ] Kirim ulang flow dari app dan sebagai tool MCP. Sekarang baru ada export cURL.

- Pro: menguji ulang API tanpa mengulang langkah di app.
- Kontra: request POST/PUT bisa menggandakan data di server. Body biner atau di atas 1 MB tidak bisa dikirim ulang karena log hanya menyimpan placeholder atau potongannya.

### 6. Breakpoint
- [ ] Tahan request atau response untuk diedit sebelum diteruskan.

- Pro: mengubah data sekali pakai tanpa menulis script.
- Kontra: butuh UI baru; client bisa timeout saat ditahan. Map Local dan script sudah menutup sebagian kebutuhan.

### 7. Simulasi jaringan lambat
- [ ] Delay sekarang baru ada di Map Local.

- Pro: menguji loading dan timeout dengan response asli. Delay tetap per request mudah ditambahkan.
- Kontra: batas kecepatan (KB/s) yang realistis butuh streaming dari nomor 1.

### 8. HTTP/2 ke client
- [ ] `CertificateAuthority.serverContext` hanya menawarkan `http/1.1`.

- Pro: gRPC lewat HTTP/2 bisa diinspeksi.
- Kontra: menambah pipeline kedua di `ProxyServer`; gRPC streaming juga butuh nomor 1. Kerjakan hanya kalau ada app yang memakai gRPC.

## Rilis

### 10. Notarization
- [ ] Supaya peluncuran pertama tidak diblokir macOS.

- Pro: pengguna baru tidak perlu menyetujui app di Privacy & Security.
- Kontra: butuh akun Apple Developer berbayar dan secret di CI. Script JavaScript harus dites ulang dengan hardened runtime.
