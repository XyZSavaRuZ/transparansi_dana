# Security: Authentication and Authorization

## 1. Tujuan dan ruang lingkup

Dokumen ini menjelaskan penerapan autentikasi, otorisasi,
perlindungan sesi, CSRF, dan pengamanan parameter pada aplikasi
Transparansi Dana berbasis Ruby on Rails.

Alur sensitif yang menjadi fokus adalah pengelolaan
DonationRequest (pengajuan donasi), karena alur ini membaca,
membuat, memperbarui, dan menghapus data pengajuan donasi.

Implementasi saat ini menggunakan Rails sebagai aplikasi utama.
Belum terdapat frontend Next.js atau aplikasi frontend terpisah.

## 2. Aset yang dilindungi

Aset utama:
- Kredensial akun pengguna (email dan password).
- Cookie sesi autentikasi.
- Identitas dan role pengguna.
- Data DonationRequest.
- Hubungan DonationRequest dengan Orphanage.
- Data Orphanage.
- Informasi sensitif yang dapat muncul dalam log aplikasi.

## 3. Aktor dan kewenangan

### Admin
- Dapat melihat seluruh DonationRequest.
- Dapat membuat pengajuan untuk orphanage yang ditentukan.
- Dapat memperbarui dan menghapus DonationRequest.
- Dapat melihat data Orphanage.
- Dapat membuat dan menghapus Orphanage.

### Staff
- Dapat melihat DonationRequest milik orphanage sendiri.
- Saat membuat DonationRequest, orphanage_id ditentukan
  dari akun staff di server.
- Dapat memperbarui pengajuan milik orphanage sendiri.
- Tidak dapat menghapus DonationRequest.
- Dapat melihat daftar dan detail Orphanage.
- Tidak dapat membuat atau menghapus Orphanage.

## 4. Trust boundary

Batas kepercayaan utama berada di antara:
1. Browser pengguna yang mengirimkan request.
2. Rails controller sebagai lapisan validasi autentikasi
   dan otorisasi.
3. Active Record dan database sebagai penyimpan identitas,
   role, auth_version, dan data domain.

Semua parameter dari browser dianggap tidak tepercaya.
Keputusan role dan kepemilikan data dilakukan di server,
bukan berdasarkan klaim dari browser.

## 5. Abuse path dan mitigasi

| Potensi penyalahgunaan | Mitigasi |
|---|---|
| Mengakses endpoint tanpa login | authenticate_user! |
| Menggunakan sesi kedaluwarsa | Pemeriksaan SESSION_TTL |
| Menggunakan sesi lama setelah logout | Pemeriksaan auth_version |
| Mengakses pengajuan milik panti lain | Pencarian melalui orphanage milik staff |
| Memalsukan orphanage_id saat create | Server memaksakan orphanage_id staff |
| Mengubah status melalui update | status tidak diizinkan dalam update parameters |
| Menghapus pengajuan sebagai staff | Pemeriksaan role admin |
| Mengirim parameter yang tidak diizinkan | Strong parameters |
| Mengirim request cookie tanpa token CSRF valid | Proteksi CSRF Rails |

## 6. Siklus hidup autentikasi dan sesi

### Login
Endpoint:
- POST /login

Rails mencari pengguna berdasarkan email yang dinormalisasi
dan memverifikasi password menggunakan has_secure_password.

Jika berhasil:
- reset_session dipanggil untuk merotasi sesi.
- user_id disimpan dalam sesi.
- auth_version akun disimpan dalam sesi.
- authenticated_at disimpan sebagai waktu autentikasi.

Jika gagal, aplikasi memberikan pesan umum:
"Email atau password salah."

Pesan ini tidak membedakan email yang tidak terdaftar
dengan password yang salah.

### Validasi sesi

Sesi dianggap valid jika:
- Pengguna masih ditemukan di database.
- auth_version dalam sesi sama dengan auth_version pengguna.
- authenticated_at merupakan timestamp integer yang valid.
- Waktu autentikasi tidak berada di masa depan.
- Umur sesi tidak melebihi 30 menit.

Batas 30 menit bersifat absolut sejak login, bukan sliding timeout.

### Logout
Endpoint:
- DELETE /logout

Saat logout:
- auth_version pengguna dinaikkan.
- Sesi browser saat ini di-reset.

Peningkatan auth_version membuat sesi lain milik akun
yang sama tidak lagi memenuhi pemeriksaan validasi.

## 7. Cookie dan perlindungan CSRF

Session store menggunakan cookie bernama
_aplikasi_session dengan pengaturan:
- HttpOnly.
- SameSite=Lax.
- Secure hanya pada production.
- expire_after 30 menit.

Cookie tidak dapat dibaca melalui JavaScript ketika
HttpOnly aktif.

SameSite=Lax membantu mengurangi pengiriman cookie
pada sebagian request lintas situs.

Rails mengaktifkan:
protect_from_forgery with: :exception

Karena aplikasi saat ini berjalan sebagai aplikasi Rails
tanpa frontend terpisah, konfigurasi CORS lintas origin
belum diperlukan.

Jika kelak frontend terpisah ditambahkan, kebijakan origin,
credentialed requests, cookie, dan CSRF harus ditinjau
kembali berdasarkan topologi deployment yang sebenarnya.

## 8. Otorisasi dan kepemilikan objek

DonationRequest:
- Admin dapat mencari objek secara global.
- Staff hanya mencari objek melalui
  current_user.orphanage.donation_requests.
- Objek milik panti lain atau objek yang tidak ditemukan
  menghasilkan respons 404 untuk staff.
- Penghapusan hanya diperbolehkan bagi admin dan staff
  menerima respons 403.

Orphanage:
- Semua pengguna terautentikasi dapat membaca index dan show.
- Hanya admin yang dapat mengakses new, create, dan destroy.
- Penghapusan dibatasi oleh dependent: :restrict_with_error
  jika masih terdapat user atau DonationRequest terkait.

## 9. Strong parameters

Pembuatan DonationRequest mengizinkan:
- orphanage_id
- request_code
- donor_name
- donor_email
- proposed_amount

Untuk staff, orphanage_id yang dikirim browser ditimpa
dengan orphanage_id dari akun yang sedang login.

Pembaruan DonationRequest hanya mengizinkan:
- request_code
- donor_name
- donor_email
- proposed_amount

Dengan demikian, status dan orphanage_id tidak dapat
diubah melalui endpoint update tersebut.

Orphanage hanya mengizinkan:
- name
- address
- phone
- email
- description

## 10. Logging dan pengelolaan rahasia

Rails filter_parameters mencakup parameter sensitif seperti:
- password
- email
- secret
- token
- authorization
- cookie
- session
- certificate
- OTP dan beberapa data sensitif lainnya

Pemeriksaan konfigurasi dan perilaku parameter filter
telah dilakukan.

Nilai rahasia deployment seperti password database
tidak boleh disimpan di repository. Gunakan environment
variables atau mekanisme secret management deployment.

Dokumen ini tidak menyatakan bahwa seluruh log aktual
telah diaudit satu per satu.

## 11. Bukti pengujian

Pengujian yang telah dijalankan mencakup:

### Authentication dan session
- Login berhasil.
- Password salah ditolak.
- Email tidak dikenal ditolak.
- Logout berhasil.
- Sesi kedaluwarsa ditolak.
- Cookie sesi lama setelah logout ditolak.
- Respons login tidak memuat password atau metadata sesi.

### Authorization
- Pengguna tanpa login ditolak.
- Staff dapat mengakses pengajuan milik panti sendiri.
- Staff tidak dapat mengakses pengajuan panti lain.
- Staff tidak dapat menghapus pengajuan.
- Admin dapat menghapus pengajuan.
- Staff tidak dapat membuat atau menghapus Orphanage.

### CSRF
- Request login dengan token CSRF tidak valid ditolak
  ketika proteksi CSRF diaktifkan dalam pengujian.

### Strong parameters dan integritas data
- Atribut terlarang tidak mengubah status.
- Staff tidak dapat menentukan orphanage_id milik panti lain.
- Kegagalan validasi tidak mengubah data yang sudah ada.
- Kegagalan operasi transaksi diuji dengan rollback.

### Hasil test suite

Hasil full test suite terakhir yang tercatat:

47 runs, 198 assertions, 0 failures, 0 errors, 0 skips.

Hasil tersebut merupakan hasil pengujian pada saat dijalankan.
Jalankan kembali seluruh test suite sebelum pengumpulan akhir.

## 12. Batasan dan tindak lanjut

- Belum ada frontend Next.js atau CORS lintas origin.
- Pengujian CSRF dilakukan dengan mengaktifkan proteksi
  secara khusus dalam test.
- Audit seluruh log aktual dan konfigurasi secret deployment
  production masih perlu dilakukan sebelum deployment.
- Kebijakan akses Orphanage saat ini mengizinkan semua
  pengguna terautentikasi membaca daftar dan detailnya.
