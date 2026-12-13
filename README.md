# SportApp — Flutter Mobile Client

Paket integrasi Flutter untuk backend Express UAS SportApp. Tidak berisi Flutter SDK atau hasil `flutter create`. Target utama: Android (emulator/HP), dari laptop berbeda melalui HTTPS Ngrok. Tidak memakai database lokal. Tidak menyertakan password, JWT, authtoken, maupun JWT secret. Token disimpan di memori aplikasi selama sesi; aplikasi harus login ulang setelah ditutup/restart. Backend tetap memvalidasi JWT dan role pada setiap request.

## 1. Persiapan Windows

Pastikan Flutter SDK dan Android SDK tersedia (Android Studio atau VS Code dengan extension Flutter). Jalankan `flutter doctor -v`. Pada laptop backend, nyalakan MySQL Laragon, `npm run dev` dan Ngrok untuk port 3000. Uji URL publik `/api` dari laptop Flutter.

## 2. Buat project

```cmd
flutter create sportapp_mobile
cd sportapp_mobile
flutter pub add http
```

Ekstrak ZIP ini ke folder terpisah. Salin folder `lib` dan `test` dari paket ini ke root `sportapp_mobile`, timpa `lib/main.dart`. Hapus `test/widget_test.dart` bawaan (masih menguji aplikasi counter). Jangan timpa `pubspec.yaml` atau folder Android yang dihasilkan Flutter.

Buka `android/app/src/main/AndroidManifest.xml` dan tambahkan tepat di bawah tag pembuka `<manifest ...>` (sebelum `<application>`):

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Izin akses internet sudah cukup untuk HTTPS; tidak perlu mengaktifkan cleartext traffic atau menonaktifkan SSL verification.

## 3. Jalankan

```cmd
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run
```

Jika terdapat banyak perangkat, `flutter run -d DEVICE_ID` (ganti DEVICE_ID dari `flutter devices`). Jika perangkat fisik, aktifkan USB debugging dan izinkan koneksi komputer. Untuk Windows desktop, gunakan `flutter run -d windows` apabila toolchain desktop sudah tersedia. Flutter Web tidak menjadi target pengujian paket ini (browser memerlukan konfigurasi CORS/preflight yang sesuai).

Base URL default: `https://antibody-figure-anyplace.ngrok-free.dev/api` di `lib/api.dart`. Jika domain berubah, jalankan:

```cmd
flutter run --dart-define=SPORTAPP_API_URL=https://DOMAIN-BARU.ngrok-free.dev/api
```

Ganti DOMAIN-BARU sesuai Forwarding. Jangan tulis `/api` dua kali. Build APK setelah pengujian berhasil: `flutter build apk --release` (tambahkan dart-define yang sama jika domain berubah). File APK: `build/app/outputs/flutter-apk/app-release.apk`.

## 4. Fitur dan endpoint

| Fitur | Endpoint | Akses |
|---|---|---|
| Register | POST /api/auth/register | Publik; role user |
| Login | POST /api/auth/login | Publik; token data.token |
| Profil | GET /api/auth/me | JWT |
| Daftar | GET /api/lapangan | JWT |
| Detail | GET /api/lapangan/:id | JWT |
| Tambah | POST /api/lapangan | Admin |
| Edit | PUT /api/lapangan/:id | Admin |
| Hapus | DELETE /api/lapangan/:id | Admin |
| Logout | Hapus JWT lokal | Sesi aktif |

Gunakan akun admin yang sudah dibuat pada backend (jangan hardcode password di aplikasi). Akun user baru dapat didaftarkan dari aplikasi. Hak akses UI hanya untuk kemudahan; Express adalah sumber otorisasi. Tidak ada endpoint logout backend; logout lokal tidak membatalkan JWT yang sudah diterbitkan. Rotasi JWT_SECRET di backend diperlukan jika token bocor. Semua request menggunakan header ngrok-skip-browser-warning, timeout 60 detik, Bearer untuk endpoint terlindungi. Tidak ada retry otomatis untuk operasi tulis agar menghindari duplikasi.

## 5. Demonstrasi interoperabilitas

1. Login akun admin di Laravel dan Flutter (dua laptop atau HP berbeda).
2. Tambah lapangan dari Laravel, lalu tarik ke bawah atau klik Refresh di Flutter; data baru tampil.
3. Edit harga lapangan dari Flutter (pilih detail > Edit), refresh Laravel; data berubah.
4. Hapus hanya data demo dari Flutter, lalu refresh Laravel; data hilang.
5. Register akun user melalui Flutter, login dengan akun yang sama di Laravel, pastikan akun user tidak dapat melakukan CRUD tulis.
6. Uji API admin/user lewat Postman dan dokumentasikan screenshot tanpa password/JWT.

## 6. Troubleshooting

- Tidak dapat dihubungi: cek URL `/api` di browser, Express, MySQL, status Ngrok, jaringan. API harus memberikan JSON. Periksa Traffic Inspector di laptop backend (http://127.0.0.1:4040).
- 401: login kembali; kredensial salah atau token kedaluwarsa. 403: user bukan admin atau role berubah. 500: cek log Express/database. 502/503/non-JSON: cek Ngrok/upstream.
- Jika timeout saat tambah/edit/hapus, refresh data sebelum mengulang; server mungkin telah memproses request.
- Jika instalasi SDK/Android gagal, jalankan `flutter doctor -v` dan ikuti petunjuk. Jangan menonaktifkan validasi TLS.

## 7. Status validasi

Kontrak request, endpoint, tipe data dan envelope respons dicocokkan dengan source code backend-express-uas.zip. Tiga unit test berbasis MockClient disertakan untuk dijalankan dengan `flutter test`; tidak dieksekusi di lingkungan pembuatan paket karena Flutter/Dart SDK tidak tersedia. Build APK, runtime emulator, akses live Ngrok dan integrasi end-to-end belum diverifikasi. Tidak ada klaim bahwa CRUD sudah diuji langsung. UI dibuat dengan Material 3 dan warna hijau agar konsisten dengan Laravel SportApp.
