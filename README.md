# HireDrill

**Bahasa Indonesia** · [English](README.en.md)

<img src="assets/branding/icon.png" alt="Ikon HireDrill" width="96" />

HireDrill adalah aplikasi Android gratis dan bersumber terbuka untuk latihan psikotes kerja. Ada 20 jenis latihan berbahasa Indonesia. Kamu bisa meninjau jawaban dan melihat perkembangan latihanmu.

Dukung proyek ini lewat [![Trakteer](https://img.shields.io/badge/Trakteer-D32F2F?style=for-the-badge)](https://trakteer.id/haradoni/support)

## Unduh untuk Android

[![Unduh HireDrill untuk Android](https://img.shields.io/badge/Unduh_HireDrill_untuk_Android-1865D8?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Haradoni/HireDrill/releases/latest/download/HireDrill-Android.apk)

Butuh Android 7.0 atau lebih baru. Buka file APK di HP dan ikuti petunjuk pemasangan. Versi rilis GitHub bisa dipakai offline sebagai tamu. [Catatan rilis](https://github.com/Haradoni/HireDrill/releases)

[![Pemeriksaan CI](https://github.com/Haradoni/HireDrill/actions/workflows/checks.yml/badge.svg)](https://github.com/Haradoni/HireDrill/actions/workflows/checks.yml)
[![Lisensi Apache-2.0](https://img.shields.io/badge/lisensi-Apache--2.0-blue)](LICENSE)

## Latihan

| Bidang | Contoh |
| --- | --- |
| Numerik | Deret angka, aritmetika, persentase, dan rasio |
| Logika | Deret huruf, silogisme, dan penalaran deduktif |
| Visual | Rotasi, pencerminan, dan deret bentuk |
| Kecepatan dan ketelitian | Tes Koran, pencarian karakter, dan pencocokan kode |
| Verbal | Kata Serupa |

Pilih tingkat Easy, Hard, Insane, atau Nightmare. Sebagian besar latihan punya mode dengan dan tanpa batas waktu. Tinjau jawaban di Riwayat dan lihat XP, level, serta aktivitas mingguan di Profil. Soal dibuat di perangkat. Skor mencerminkan hasil latihan.

<a id="development"></a>

## Pengembangan

Gunakan Flutter **3.50.0**. Jalankan dari folder utama repositori.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run
```

Jalankan `dart pub get --enforce-lockfile`, `dart analyze`, dan `dart test` di [packages/hiredrill_engine](packages/hiredrill_engine). Setelah itu, jalankan `flutter analyze` dan `flutter test` dari folder utama. Build Android membutuhkan Android SDK dan JDK yang kompatibel. Build iOS membutuhkan macOS dan Xcode.

### Pratinjau web lokal

```sh
dart run sqflite_common_ffi_web:setup
flutter build web --release --no-web-resources-cdn
node tool/serve_preview.cjs
```

Buka alamat yang ditampilkan server. Browser menyimpan progres secara lokal untuk alamat tersebut. Memuat ulang tab akan menghentikan sesi berwaktu yang sedang berjalan.

<a id="optional-google-sync"></a>

## Sinkronisasi Google opsional

Terapkan [migrasi SQL](supabase/migrations) ke proyek Supabase. Aktifkan Google di Supabase Auth dan daftarkan URL callback Supabase di Google Cloud. Simpan Google Client Secret di pengaturan Supabase Auth.

Tambahkan `hiredrill://auth/callback` untuk Android dan alamat asal aplikasi web ke daftar URL pengalihan Supabase. Untuk pengujian lokal, tambahkan juga `http://localhost:8767`.

```sh
flutter run -d chrome --web-port=8767 \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Gunakan konfigurasi build yang sama untuk Android dan web yang dihosting. Pakai kunci publik untuk aplikasi dan simpan kunci server secara pribadi. Masuk dengan Google saat pendaftaran awal atau dari Profil. Sesi yang selesai beserta jawabannya disinkronkan lewat Supabase. XP dan level dihitung dari sesi unik. Nama panggilan, pengaturan tampilan, dan sesi yang belum selesai tetap di perangkat. Progres tamu bisa disalin lewat Profil. Menghapus riwayat saat masuk akan menghapus sesi terkait di cloud setelah sinkronisasi. HireDrill tidak memakai SDK analitik.

Sebelum merilis build dengan sinkronisasi, selesaikan satu sesi offline di Android. Setelah tersambung lagi, pastikan hasilnya muncul sekali di web meski sinkronisasi diulang. Cek juga bahwa progres tamu dan akun yang berbeda tersimpan terpisah.

## Proyek dan dukungan

- [Arsitektur](docs/ARCHITECTURE.md) · [Desain](docs/DESIGN.md) · [Peta jalan](ROADMAP.md) · [Panduan rilis](docs/RELEASE.md)
- [Panduan kontribusi](CONTRIBUTING.md) · [Kode etik](CODE_OF_CONDUCT.md) · [Pelaporan keamanan](SECURITY.md)
- [Laporkan masalah](https://github.com/Haradoni/HireDrill/issues)

HireDrill dikelola oleh [Haradoni](https://github.com/Haradoni) dan menggunakan lisensi [Apache-2.0](LICENSE). Aplikasi ini memakai [Flutter](https://flutter.dev/), [Dart](https://dart.dev/), [SQLite](https://sqlite.org/), dan [Supabase](https://supabase.com/). Aset dan dependensi pihak ketiga mengikuti lisensinya masing-masing, termasuk [Inter](assets/fonts/inter-OFL.txt) dan [Plus Jakarta Sans](assets/fonts/plusjakartasans-OFL.txt).
