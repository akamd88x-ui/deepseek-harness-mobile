# S2C DSH · Direct API

<img src="logo.jpg" width="108" alt="S2C DSH">

Chat langsung dari Android dan iOS ke provider pilihan Anda. Mulai versi 0.3, tidak perlu memasang Node.js, mengelola server Harness, atau memasukkan URL. Aplikasi komunitas independen ini berfokus pada percakapan teks. Fitur agen desktop seperti terminal, plugin dan pengelolaan proyek di server tidak dijalankan oleh aplikasi ini.

## Cara menggunakan

1. Unduh versi **Direct API** di [GitHub Releases](https://github.com/akamd88x-ui/deepseek-harness-mobile/releases). Android memakai APK uji dengan sertifikat sementara per build. Hapus aplikasi lama jika terjadi konflik tanda tangan. IPA iOS arm64 harus ditandatangani ulang dengan sertifikat dan provisioning profile yang sesuai sebelum dipasang.
2. Buka S2C DSH dan pilih provider. Tempel API key milik provider tersebut. Jangan bagikan kunci di GitHub atau di percakapan.
3. Tekan **Ambil daftar model** lalu pilih model yang mendukung chat. Sebagian API juga mengembalikan model audio, gambar, atau embedding. Jika daftar tidak tersedia, masukkan ID model secara manual.
4. Tekan **Buka chat** dan kirim pesan. Gunakan **Provider** untuk berganti provider atau model, **Chat baru** untuk mengosongkan percakapan model aktif.
5. Gunakan **Hapus semua kunci dan chat** untuk membersihkan sesi. Aplikasi tidak menulis kunci atau chat ke penyimpanan permanen. Berpindah akun dengan mengganti kunci menghapus sesi provider tersebut. Menutup aplikasi ke latar belakang dapat membiarkan sesi tetap berjalan.

| Provider | Host API |
| --- | --- |
| DeepSeek | api.deepseek.com |
| OpenAI | api.openai.com |
| Claude | api.anthropic.com |
| Gemini | generativelanguage.googleapis.com |
| Groq | api.groq.com |
| OpenRouter | openrouter.ai |
| Mistral | api.mistral.ai |
| xAI | api.x.ai |

## Custom Provider

Pilih **Custom Provider** dan format **OpenAI Chat Completions** atau **Anthropic Messages**. Isi Base URL HTTPS, misalnya https://api.contoh.com/v1, sesuai dokumentasi layanan. Periksa alamat dan centang persetujuan sebelum memasukkan kunci khusus provider itu. Mengubah alamat atau format akan menghapus kunci, daftar model, dan percakapan kustom. Endpoint yang mengalihkan permintaan tidak diikuti.

Aplikasi menambahkan /models saat mengambil daftar model. Jika tidak didukung, isi ID model sendiri lalu buka chat. Untuk chat, format OpenAI menggunakan /chat/completions dengan Bearer. Format Anthropic menggunakan /messages dengan x-api-key dan anthropic-version 2023-06-01. Format lain, URL HTTP, parameter query dan header autentikasi khusus belum didukung.

## Privasi dan batasan

Kunci dikirim langsung lewat HTTPS untuk daftar model dan percakapan. Permintaan chat menyertakan maksimal 20 pesan sebelumnya di model dan provider yang sama. Provider menerapkan kebijakan, biaya, dan kuota sendiri. Layanan agregator seperti OpenRouter dapat meneruskan percakapan ke penyedia model. Aplikasi tidak mengirim permintaan ke server pengembang. Hindari perangkat bersama dan clipboard yang tersinkronisasi saat memasukkan rahasia.

## Pengembangan

- Android 8+ dengan WebView terbaru. Gunakan JDK 17, ANDROID_HOME, Android SDK platform 35 dan build-tools 35.0.0 lalu jalankan bash android/build.sh dari root.
- iOS 16+ dengan Xcode dan iPhoneOS SDK. Jalankan bash ios/build.sh di macOS untuk membuat arsip unsigned. Hasil build disimpan di out/.
- UI lokal di ui/. Java dan Swift menyediakan transport HTTPS native ke provider bawaan atau endpoint kustom yang Anda setujui. Tidak ada halaman web pihak ketiga yang dimuat.
- Uji simulasi lokal dengan npm install --no-save playwright, npx playwright install chromium, lalu node tests/chat.cjs. Salin logo.jpg ke ui/ sebelum uji tampilan. Skrip build menyertakannya secara otomatis.
- GitHub Actions Mobile menangani build dan prerelease melalui dispatch manual atau tag v*. SHA256SUMS disertakan di halaman unduhan.
