# Enzio Official – Proyek APK Android

## Yang sudah disiapkan
- Halaman login email/password melalui Supabase Auth.
- Sesi login disimpan oleh SDK Supabase.
- Setelah login, aplikasi membaca `profiles.role` dan `profiles.full_name` berdasarkan `profiles.id = auth.uid()`.
- Role yang diterima: `admin`, `employee`, atau `karyawan`.
- Tombol keluar mengakhiri sesi Supabase.
- Aplikasi HTML Enzio lama tetap menjadi tampilan utama di WebView.
- Untuk role selain admin, menu Keuangan disembunyikan di tampilan.

## Konfigurasi
URL dan publishable key proyek saat ini sudah dimasukkan sebagai nilai default di `lib/main.dart`. Publishable key boleh berada di aplikasi klien; jangan pernah memasukkan `service_role` atau secret key ke aplikasi.

Jika ingin mengganti konfigurasi saat build:
`--dart-define=SUPABASE_URL=https://PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=sb_publishable_...`

## Build APK melalui GitHub Actions
1. Unggah seluruh isi folder `enzio_official_flutter` ke repository GitHub.
2. Pastikan branch bernama `main`.
3. Buka tab Actions dan jalankan workflow `Build Enzio Official APK` (atau push commit ke main).
4. Unduh artifact `enzio-official-debug-apk` setelah workflow sukses.

## Catatan penting
Ini adalah tahap login Supabase + pembungkus HTML. Integrasi sinkronisasi data pelanggan/pekerjaan, pembayaran, stok, antrean offline, serta pembatasan data di database belum diimplementasikan/diuji. Menyembunyikan menu di antarmuka bukan pengamanan database; RLS Supabase tetap wajib benar. Role admin/karyawan harus sudah ada di tabel `profiles`, dengan `id` sama dengan UUID pengguna Auth.
