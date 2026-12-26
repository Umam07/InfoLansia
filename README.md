# Info Lansia

**Layanan Lansia RW 06** — Khusus Kader & Tenaga Kesehatan Posyandu Sakura RW 06.

Info Lansia adalah aplikasi mobile berbasis Flutter yang dirancang untuk mendukung proses skrining, pencatatan, pemantauan, dan pelaporan kesehatan lanjut usia secara digital, terstruktur, dan andal di lingkungan Posyandu Sakura RW 06.

---

## Ringkasan

Aplikasi ini menggantikan proses pencatatan manual berbasis kertas menjadi sistem digital terpadu dengan dukungan penyimpanan lokal (*offline-first*) dan sinkronisasi ke cloud. Dengan demikian, kegiatan pelayanan kesehatan di posyandu tetap berjalan lancar meskipun koneksi internet tidak stabil, sekaligus memudahkan kader dan tenaga kesehatan dalam menelusuri riwayat pemeriksaan serta menyusun laporan bulanan.

---

## Fitur Utama

1. **Autentikasi dan Hak Akses**
   - Masuk menggunakan akun Google melalui Supabase Auth.
   - Pembatasan akses khusus bagi Kader dan Tenaga Kesehatan Posyandu Sakura RW 06 yang terdaftar.

2. **Beranda (Dashboard)**
   - Ringkasan aktivitas layanan dan jumlah pasien lansia terdaftar.
   - Akses cepat menuju modul skrining, layanan pemeriksaan, dan data pasien.
   - Indikator status koneksi jaringan dan status sinkronisasi data.

3. **Manajemen Data Lansia**
   - Pendaftaran dan pembaruan profil pasien lansia.
   - Pencarian dan penyaringan data pasien secara cepat.
   - Impor data pasien secara massal menggunakan berkas Excel (`.xlsx`).

4. **Layanan Pemeriksaan dan Skrining**
   - Input skrining kesehatan terpadu pada satu formulir pemeriksaan baru.
   - Modul pemantauan **Tekanan Darah (Tensi)**, **Gula Darah**, **Kolesterol**, dan **Asam Urat**.
   - Kategorisasi otomatis berdasarkan pedoman medis yang digunakan aplikasi, dilengkapi kartu penafian (*disclaimer*) medis.

5. **Riwayat, Tren, dan Pelaporan**
   - Riwayat pemeriksaan historis per pasien.
   - Visualisasi tren kesehatan individu dan rekapitulasi tahunan.
   - Ekspor laporan pemeriksaan bulanan dalam format Excel (`.xlsx`) yang dapat dibagikan langsung dari perangkat.

6. **Arsitektur Offline-First dan Sinkronisasi**
   - Penyimpanan data lokal menggunakan SQLite melalui Drift sehingga aplikasi tetap dapat digunakan tanpa koneksi internet.
   - Sinkronisasi data otomatis dan manual dengan backend Supabase saat perangkat kembali terhubung.

7. **Pembaruan Aplikasi Langsung (In-App Update)**
   - Pemeriksaan versi terbaru secara otomatis melalui GitHub Releases.
   - Tampilan catatan pembaruan (*changelog*) terformat Markdown, progres unduhan APK, serta pemicu instalasi langsung di perangkat Android.

---

## Sistem Desain

Antarmuka **Info Lansia** menerapkan prinsip desain modern minimalis yang mengutamakan keterbacaan dan kenyamanan penggunaan dalam operasional lapangan:

- **Warna Utama**: Hijau zamrud solid (`#006B47`) sebagai identitas visual utama, dipadukan dengan permukaan putih (`#FFFFFF`) dan latar belakang netral (`#FCF8FB` / `#F8F9FA`).
- **Tipografi**: Font **Plus Jakarta Sans** untuk hierarki teks yang tegas dan mudah dibaca di berbagai ukuran layar.
- **Komponen Tombol Utama**: Bentuk *squircle* dengan `borderRadius: 16`, tinggi `52px`, warna solid tanpa efek gradien maupun bayangan berlebih.
- **Spasi dan Hierarki**: Penggunaan ruang kosong yang konsisten dan kartu bertepi halus untuk mengurangi beban visual petugas saat menginput data.

---

## Spesifikasi Teknologi

| Komponen | Teknologi / Paket |
| --- | --- |
| Framework & Bahasa | Flutter, Dart SDK `>=3.0.0 <4.0.0` |
| Backend & Autentikasi | `supabase_flutter`, `google_sign_in` |
| Basis Data Lokal | `drift`, `sqlite3_flutter_libs`, `shared_preferences` |
| Konektivitas & Jaringan | `connectivity_plus`, `dio` |
| Impor / Ekspor Berkas | `excel`, `file_picker`, `share_plus`, `path_provider` |
| Pembaruan Aplikasi | `package_info_plus`, `open_filex` |
| Antarmuka & Aset | `google_fonts`, `lottie`, `material_ui` |
| Kualitas Kode & Pengujian | `flutter_lints`, `flutter_test`, `drift_dev`, `build_runner` |

---

## Struktur Direktori

```text
lib/
├── main.dart                          # Titik masuk aplikasi
├── theme.dart                         # Token warna, tipografi, dan tema aplikasi
├── constants/
│   ├── medical_guidelines.dart        # Acuan kategori pemeriksaan medis
│   └── supabase_config.dart           # Konfigurasi koneksi Supabase
├── database/
│   ├── app_database.dart              # Skema dan query Drift (SQLite)
│   └── app_database.g.dart            # Berkas hasil kode-generator Drift
├── screens/
│   ├── splash_screen.dart
│   ├── welcome_screen.dart
│   ├── login_screen.dart
│   ├── dashboard_screen.dart
│   ├── layanan_screen.dart
│   ├── skrining_screen.dart
│   ├── pasien_screen.dart
│   ├── profil_screen.dart
│   ├── layanan/
│   │   ├── layanan_tensi_screen.dart
│   │   ├── layanan_gula_darah_screen.dart
│   │   ├── layanan_kolesterol_screen.dart
│   │   ├── layanan_asam_urat_screen.dart
│   │   └── visualisasi_tahunan_screen.dart
│   ├── pasien/
│   │   ├── tambah_lansia_screen.dart
│   │   ├── edit_lansia_screen.dart
│   │   ├── detail_pasien_screen.dart
│   │   ├── import_pasien_screen.dart
│   │   ├── riwayat_pemeriksaan_screen.dart
│   │   └── tren_kesehatan_screen.dart
│   └── skrining/
│       └── skrining_baru_screen.dart
├── services/
│   ├── app_update_service.dart        # Pemeriksaan & pengunduhan rilis GitHub
│   ├── excel_monthly_report_service.dart
│   ├── excel_patient_import_service.dart
│   ├── kader_auth_service.dart        # Validasi akses kader & tenaga kesehatan
│   ├── network_connectivity_service.dart
│   └── sync_service.dart              # Sinkronisasi data lokal ke Supabase
├── utils/
│   └── uuid_generator.dart
└── widgets/
    ├── app_pull_to_refresh.dart
    ├── app_toast.dart
    ├── app_update_dialog.dart         # Dialog pembaruan & perender changelog
    ├── kader_access_denied_sheet.dart
    ├── layanan_detail_components.dart
    ├── medical_disclaimer_card.dart
    ├── sync_status_badge.dart
    └── sync_status_banner.dart
```

Pengujian otomatis berada pada direktori `test/`:
- `test/excel_monthly_report_service_test.dart`
- `test/excel_patient_import_service_test.dart`

---

## Panduan Pengembangan Lokal

### Prasyarat

Pastikan lingkungan pengembangan Anda telah terpasang:
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (saluran `stable`, Dart SDK `>=3.0.0 <4.0.0`)
- Java Development Kit (JDK) 17 (sesuai konfigurasi Gradle dan CI)
- Android Studio / Android SDK atau perangkat Android fisik dengan mode pengembang aktif

### Langkah Instalasi

1. Kloning repositori:
   ```bash
   git clone https://github.com/Umam07/InfoLansia.git
   cd InfoLansia
   ```

2. Unduh seluruh dependensi:
   ```bash
   flutter pub get
   ```

3. Jika terdapat perubahan pada skema basis data Drift, jalankan generator kode:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. Jalankan aplikasi pada emulator atau perangkat yang terhubung:
   ```bash
   flutter run
   ```

---

## Pemeriksaan Kualitas Kode dan Pengujian

Proyek ini menjalankan pemeriksaan otomatis melalui GitHub Actions (`.github/workflows/ci.yml`) pada setiap *push* dan *pull request* ke branch `main`. Sebelum mengirim perubahan, jalankan perintah berikut secara lokal:

```bash
flutter analyze
flutter test
```

---

## Panduan Build dan Rilis APK (Android)

Aplikasi menggunakan mekanisme pembaruan langsung (*in-app update*) dari GitHub Releases. Agar pengguna dapat memperbarui aplikasi secara langsung tanpa galat *"Aplikasi tidak diinstal"*, ikuti ketentuan berikut secara konsisten.

### 1. Perbarui Versi di `pubspec.yaml`

Naikkan `versionName` dan `versionCode` (angka setelah tanda `+`), misalnya:

```yaml
version: 2.1.2+4
```

### 2. Build APK Menggunakan `--split-per-abi`

Rilis sebelumnya (`v2.0.0+1`, `v2.1.0+2`, `v2.1.1+3`) dibangun menggunakan `--split-per-abi`, sehingga Flutter memberi offset `versionCode` per arsitektur (`arm64-v8a` = `2000 + buildNumber`). **Jangan** mengunggah APK universal (tanpa `--split-per-abi`) untuk menggantikan rilis `split-per-abi`, karena `versionCode`-nya akan lebih kecil dan ditolak oleh Android sebagai *downgrade*.

```bash
flutter build apk --release --split-per-abi --target-platform android-arm64
```

Hasil build akan tersedia di:
```text
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

### 3. Verifikasi APK Sebelum Diunggah

Pastikan `package`, `versionCode`, `versionName`, dan `native-code` sudah sesuai menggunakan `aapt2`:

```powershell
aapt2 dump badging build\app\outputs\flutter-apk\app-arm64-v8a-release.apk | Select-String "package:|native-code:"
```

Pastikan tanda tangan (sertifikat SHA-256) sama dengan rilis sebelumnya menggunakan `apksigner`:

```powershell
apksigner verify --print-certs build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
```

### 4. Unggah ke GitHub Releases

- Buat rilis baru dengan tag versi (misalnya `v2.1.2`) dan unggah satu berkas `.apk` yang sudah diverifikasi.
- Aplikasi membaca rilis terbaru melalui endpoint GitHub Releases dan memilih aset pertama berakhiran `.apk`.
- Tulis catatan pembaruan (*changelog*) dalam format Markdown yang rapi (heading, poin daftar, teks tebal) karena dialog pembaruan aplikasi akan merendernya secara otomatis.

> **Catatan Keamanan Rilis**: Saat ini konfigurasi `release` pada `android/app/build.gradle.kts` masih menggunakan `signingConfigs.getByName("debug")`. Untuk distribusi jangka panjang, disarankan menyiapkan *release keystore* khusus agar konsistensi tanda tangan aplikasi tetap terjaga di berbagai lingkungan build.

---

## Kontributor

- **Umam07** — [github.com/Umam07](https://github.com/Umam07)
