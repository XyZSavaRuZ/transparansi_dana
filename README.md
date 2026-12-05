# Transparansi Dana

Aplikasi **Transparansi Dana** merupakan aplikasi berbasis Ruby on Rails untuk mengelola data panti asuhan dan permintaan donasi secara terstruktur, aman, dan transparan.

Project ini dikembangkan sebagai capstone project dengan fokus pada implementasi CRUD, pagination, optimasi database, autentikasi, otorisasi berbasis peran, serta pengujian keamanan.

## Teknologi

- Ruby 4.0.7
- Ruby on Rails 8.2.0.alpha
- PostgreSQL
- Active Record
- Minitest
- Cookie-based session authentication

## Fitur Utama

### 1. Pengelolaan Permintaan Donasi

Aplikasi menyediakan operasi CRUD untuk data permintaan donasi:

- Create: membuat permintaan donasi.
- Index: menampilkan daftar permintaan donasi.
- Show: melihat detail permintaan donasi.
- Update: memperbarui data permintaan donasi.
- Delete: menghapus permintaan donasi.

### 2. Filter, Sorting, dan Pagination

Endpoint daftar permintaan donasi mendukung:

- Filter berdasarkan status.
- Filter berdasarkan nama donor.
- Sorting menggunakan parameter yang diizinkan.
- Pagination dengan batas maksimum `per_page` sebesar 100.
- Metadata pagination: `page`, `per_page`, `total_pages`, dan `total_items`.

### 3. Optimasi Database

Optimasi query dilakukan menggunakan eager loading untuk mengurangi masalah N+1 query.

Berdasarkan hasil pengujian:

| Pengukuran | Sebelum | Sesudah |
|---|---:|---:|
| Query Orphanage pada index | 3 | 1 |
| Query Orphanage pada show | - | 0 |

### 4. Autentikasi dan Keamanan

Aplikasi menerapkan:

- Login menggunakan email dan password.
- Cookie-based session authentication.
- Batas masa aktif session selama 30 menit.
- Session invalidation melalui `auth_version`.
- Proteksi CSRF.
- Strong parameters.
- Parameter filtering untuk data sensitif.
- Pembatasan akses berdasarkan role pengguna.

### 5. Role dan Authorization

| Fitur | Admin | Staff |
|---|---|---|
| Melihat permintaan donasi | Semua data | Panti asuhan sendiri |
| Membuat permintaan donasi | Ya | Ya |
| Memperbarui permintaan donasi | Ya | Data sendiri |
| Menghapus permintaan donasi | Ya | Tidak |
| Melihat data panti asuhan | Ya | Ya |
| Membuat data panti asuhan | Ya | Tidak |
| Menghapus data panti asuhan | Ya, dengan syarat | Tidak |

Staff hanya dapat mengakses permintaan donasi yang terkait dengan panti asuhannya sendiri.

## Persyaratan Sistem

Pastikan perangkat sudah memiliki:

- Ruby 4.0.7.
- Bundler.
- PostgreSQL.
- Git.

## Instalasi dan Konfigurasi

### 1. Clone repository

```bash
git clone https://github.com/XyZSavaRuZ/transparansi_dana.git
cd transparansi_dana
```

### 2. Install dependencies

```bash
bundle install
```

### 3. Konfigurasi database

Aplikasi menggunakan environment variable `DB_PASSWORD` untuk password PostgreSQL.

Contoh konfigurasi pada terminal Linux:

```bash
export DB_PASSWORD="password_postgresql_anda"
```

Sesuaikan nilainya dengan password PostgreSQL pada lingkungan masing-masing.

Pastikan konfigurasi database lokal sudah sesuai sebelum menjalankan migrasi.

### 4. Persiapkan database

```bash
bin/rails db:prepare
```

### 5. Jalankan aplikasi

```bash
bin/rails server
```

Aplikasi dapat diakses melalui:

```text
http://localhost:3000
```

## Endpoint Aplikasi

Endpoint utama yang tersedia:

| Method | Endpoint | Keterangan |
|---|---|---|
| POST | `/login` | Login pengguna |
| DELETE | `/logout` | Logout pengguna |
| GET | `/donation_requests` | Daftar permintaan donasi |
| POST | `/donation_requests` | Membuat permintaan donasi |
| GET | `/donation_requests/:id` | Detail permintaan donasi |
| PATCH/PUT | `/donation_requests/:id` | Memperbarui permintaan donasi |
| DELETE | `/donation_requests/:id` | Menghapus permintaan donasi |
| GET | `/orphanages` | Daftar panti asuhan |

Akses ke endpoint yang dilindungi memerlukan autentikasi. Hak akses ditentukan berdasarkan role pengguna.

Untuk melihat seluruh route yang tersedia:

```bash
bin/rails routes
```

## Menjalankan Test Suite

Jalankan seluruh pengujian menggunakan:

```bash
bin/rails test
```

Pengujian mencakup:

- CRUD dan validasi data.
- Pagination, filtering, dan sorting.
- Strong parameters.
- Authorization dan pembatasan akses.
- Session lifecycle.
- Proteksi CSRF.
- Transaction rollback.
- Optimasi N+1 query.

### Hasil Pengujian

Hasil pengujian lokal yang telah didokumentasikan:

```text
47 runs
198 assertions
0 failures
0 errors
0 skips
```

## Dokumentasi Keamanan

Dokumentasi threat model, autentikasi, otorisasi, dan keputusan keamanan tersedia di:

```text
docs/security-authentication-authorization.md
```

Bukti hasil pengujian tersedia di:

```text
evidence/full_test_output.txt
```

## Struktur Direktori Penting

```text
app/
  controllers/
  models/
  serializers/

config/
  environments/
  initializers/
  routes.rb

db/
  migrate/
  schema.rb

docs/
  security-authentication-authorization.md

evidence/
  full_test_output.txt

test/
  controllers/
  integration/
  fixtures/
```

## Catatan Keamanan

- Jangan menyimpan password, master key, token, atau kredensial pribadi ke repository.
- Gunakan environment variable untuk konfigurasi rahasia.
- Jangan membagikan file `config/master.key`.
- Pastikan konfigurasi production menggunakan HTTPS.
- Sesuaikan konfigurasi database dengan lingkungan deployment.

---

**Project:** Transparansi Dana
**Repository:** https://github.com/XyZSavaRuZ/transparansi_dana
**Framework:** Ruby on Rails
