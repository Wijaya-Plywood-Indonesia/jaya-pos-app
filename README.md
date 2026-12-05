# Mawra POS (aplikasi kasir)

Aplikasi kasir Android untuk Mawra POS. Bisa dipakai tanpa internet (offline-first): transaksi disimpan di perangkat lalu disinkronkan ke server saat koneksi tersedia.

Server (API dan panel admin): repositori `jaya-pos-api`, berjalan di <https://mawra.id>.

## Fitur utama

- Aktivasi perangkat dengan kode sekali pakai dari owner (menu Perangkat di panel admin)
- Login staf dengan PIN
- Kasir, shift, dan status dapur
- Mode offline dengan sinkronisasi otomatis (shift dahulu, lalu pesanan)
- Cetak struk Bluetooth
- Tema warna mengikuti pengaturan cafe
- Pop up pembaruan aplikasi otomatis

## Teknologi

Flutter, Riverpod, Dio, sqflite (database lokal), flutter_secure_storage.

## Menjalankan untuk pengembangan

```bash
flutter pub get
flutter run
```

Tanpa pengaturan tambahan, app mengarah ke `http://10.0.2.2:8000` (komputer lokal dari dalam emulator Android).

Opsi saat build atau run (`--dart-define`):

| Opsi | Fungsi |
|---|---|
| `JAYA_SERVER_URL=https://mawra.id` | Alamat server. Wajib untuk build rilis. |
| `JAYA_ADVANCED=true` | Menampilkan "Ubah alamat server" dan "Pakai kode cafe" di layar aktivasi. Hanya untuk pengembangan. |

Contoh emulator dengan server lokal dan opsi lanjutan:

```bash
flutter run --dart-define=JAYA_SERVER_URL=http://10.0.2.2:8000 --dart-define=JAYA_ADVANCED=true
```

## Build rilis

```powershell
powershell -ExecutionPolicy Bypass -File .\build-mawra.ps1 -Universal
```

Hasil: `dist\Mawra-POS-v<versi>.apk`. Versi diambil dari `pubspec.yaml`. Satu APK universal berjalan di semua perangkat Android.

Tanpa `-Universal`, script membuat APK per jenis prosesor (lebih kecil). Alamat server bawaan script adalah `https://mawra.id`, dan bisa diganti dengan `-Server "https://alamat-lain"`.

Perintah manual yang setara:

```bash
flutter build apk --release --dart-define=JAYA_SERVER_URL=https://mawra.id
```

> File tanda tangan rilis (`*.jks`, `key.properties`) jangan pernah masuk ke repositori. Simpan cadangannya di tempat aman. Jika hilang, aplikasi tidak bisa lagi diperbarui di atas versi lama.

## Rilis pembaruan

Aplikasi mengecek `https://mawra.id/api/v1/app-version` setiap dibuka. Jika versi terpasang lebih lama, muncul pop up pembaruan. Rilis versi baru (contoh 1.1.1):

1. **Ubah kode**, lalu naikkan versi di `pubspec.yaml`:
   ```yaml
   version: 1.1.1+3
   ```
   - Angka sebelum `+` adalah versi yang tampil: perbaikan kecil naikkan angka ketiga, fitur baru angka kedua, perubahan besar angka pertama.
   - Angka setelah `+` (build number) **wajib naik setiap rilis**. Android menolak pemasangan di atas versi lama jika angkanya tidak lebih besar.
2. **Build**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\build-mawra.ps1 -Universal
   ```
3. **Upload** `dist\Mawra-POS-v1.1.1.apk` ke `mawra-pos/public/downloads/` di server (cPanel File Manager). Lakukan ini sebelum langkah 4.
4. **Ubah `.env` di server** (`~/mawra-pos/.env`):
   ```
   JAYA_APP_URL=https://mawra.id/downloads/Mawra-POS-v1.1.1.apk
   JAYA_APP_VERSION=1.1.1
   JAYA_APP_NOTES=Ringkasan perubahan untuk pengguna
   ```
5. **Terapkan**:
   ```bash
   cd ~/mawra-pos
   php artisan config:cache
   ```
6. **Periksa** `https://mawra.id/api/v1/app-version`: harus menampilkan `"latest":"1.1.1"`. Buka juga link APK-nya untuk memastikan file bisa diunduh.
7. Tablet yang online dan membuka app akan melihat pop up **Pembaruan tersedia**. Kasir menekan **Perbarui**, mengunduh, lalu **Instal**.

Tombol "Unduh aplikasi" di halaman depan mawra.id memakai `JAYA_APP_URL`, jadi otomatis ikut ke versi terbaru.

### Update wajib (jarang dipakai)

Isi `JAYA_APP_MIN_VERSION=1.1.1` di `.env` (lalu `php artisan config:cache`) untuk memaksa semua perangkat di bawah versi itu memperbarui aplikasi (dialog tanpa tombol "Nanti"). Pakai hanya jika versi lama benar-benar tidak kompatibel dengan server. Pastikan APK baru sudah bisa diunduh sebelum mengisinya. Jika salah isi, tablet terkunci.

Perubahan di server saja (tanpa perubahan app) tidak perlu langkah di atas. Cukup `git pull` dan `php artisan config:cache` di server.

## Catatan

- Jangan ubah `applicationId` Android setelah app dipakai. Android menganggapnya aplikasi lain dan tidak bisa menimpa yang lama.
- Pop up pembaruan hanya muncul saat perangkat online. Jika offline, pengecekan dilewati.
