# S2C DSH

<img src="logo.jpg" width="110" alt="S2C DSH">

Klien komunitas untuk [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) (MIT). Tidak berafiliasi dengan DeepSeek. Android WebView dan iOS WKWebView menampilkan Web UI dari server Anda. Tidak ada Node.js, terminal lokal, model atau kunci API yang dibundel di ponsel.

## Unduh

Buka [Releases](https://github.com/akamd88x-ui/deepseek-harness-mobile/releases). Cocokkan SHA256SUMS dengan sha256sum atau shasum -a 256.

- Android 8+ • APK uji dengan tanda tangan sementara yang berbeda setiap build. Hapus instalasi lama jika tanda tangan tidak cocok. Gunakan WebView terbaru.
- iOS 16+ • IPA arm64 **unsigned** untuk penandatanganan mandiri. Untuk perangkat fisik gunakan sertifikat Apple Development, App ID yang Anda kuasai, dan provisioning profile yang mencakup perangkat. Bukan distribusi App Store atau TestFlight.

## Hubungkan

1. Jalankan DeepSeek Harness di mesin terisolasi yang Anda kelola. Baca [peringatan keamanan](https://github.com/deepseek-ai/deepseek-harness/blob/master/SAFETY.md). Agen dapat menjalankan perintah dan mengubah file di mesin itu.
2. Siapkan domain HTTPS privat yang dapat diakses ponsel melalui jaringan tepercaya. Ikuti [panduan proxy](https://github.com/deepseek-ai/deepseek-harness/blob/master/docs/user/guide/public-deployments.md). Contoh setelah proxy dikonfigurasi untuk meneruskan Host, cookie dan WebSocket ke loopback port 3080:

   ```sh
   npx @deepseek-ai/dsh web --no-open --public-url https://harness.example.org/ --trusted-host harness.example.org
   ```

3. Ganti domain contoh dengan milik Anda. Tempel URL peluncuran HTTPS lengkap dari terminal termasuk token ke aplikasi. URL ini rahasia. Jangan mengirimkannya ke pihak lain atau menyimpannya di Git. Alamat localhost di ponsel menunjuk ke ponsel itu sendiri.
4. Periksa host, sambungkan, lalu atur model dan workspace di Web UI. Tinjau setiap permintaan izin. Tombol Putus menutup tampilan dan membersihkan sesi browser aplikasi. Proses di server dapat tetap berjalan.
5. Bila gagal, periksa sertifikat, VPN, konfigurasi proxy, trusted host dan masa berlaku token. Gunakan tautan peluncuran baru. Login yang mengalihkan ke domain berbeda tidak didukung.

## Pengembangan

- Linux dengan JDK 17, Android SDK platform 35 dan build-tools 35.0.0. Jalankan bash android/build.sh dari root dengan ANDROID_HOME aktif.
- macOS dengan Xcode dan SDK iPhoneOS. Jalankan bash ios/build.sh dari root. Untuk pengujian lewat Xcode, buat target iOS UIKit, ganti berkas Swift bawaan dengan ios/Main.swift, hapus konfigurasi scene dan storyboard awal, lalu pilih Team dan bundle ID unik.
- GitHub Actions membangun kedua paket dan memublikasikan prerelease saat tag v* didorong atau workflow dijalankan manual. Tidak ada signing key permanen di repositori.

Batasan versi awal meliputi mode daring saja, tanpa unggah berkas native, notifikasi push atau dukungan semua plugin desktop. Uji perangkat dan server sendiri sebelum menggunakan data riil.
