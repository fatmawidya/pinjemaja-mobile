# Pinjem Aja Mobile

Aplikasi mobile **Pinjem Aja** dibangun dengan Flutter sebagai versi mobile dari situs web Pinjem Aja (Proyek Tengah Semester). Data tetap disimpan di situs web Django (PWS) dan diakses aplikasi melalui web service Django REST Framework.

Proyek Akhir Semester — Pemrograman Berbasis Platform, Fasilkom UI, Gasal 2026/2027.

## Anggota Kelompok

| NPM | Nama |
|-----|------|
| 2506656614 | Della Permata Prasilda |
| 2506656835 | Joceline Nadine Immanuella |
| 2506533614 | Fatma Widya Rachma |
| 2506589755 | Khanyfatul Muflikhat |
| 2506604573 | Nafeeza Arwatabina |

## Tautan Penting

| Keterangan | Tautan |
|------------|--------|
| Situs web (PWS) | [PinjemAja PWS](https://khanyfatul-muflikhat-pinjemaja.pws.cs.ui.ac.id/) |
| Repositori situs web Django | [pbp-kelompok-a8/PinjemAja](https://github.com/pbp-kelompok-a8/PinjemAja) |
| Desain Figma | [PinjemAja Mobile – Figma](https://www.figma.com/design/DkVn4enZ1G8sJXer3BpGQb/PinjemAja-Mobile) *(versi web: [Wireframe-PinjemAja](https://www.figma.com/design/6dKz48JAYCguCmL9fVptaa/Wireframe-PinjemAja))* |
| APK (Release GitHub) | [Download APK v1.0.0](https://github.com/pbp-kelompok-a8/pinjemaja-mobile/releases#release-v1.0.0) |
| APK (Bitrise) | [Download APK dari Bitrise](https://app.bitrise.io/app/62fef1bc-0fa4-4d23-bd16-5c2d8bb0c1a7/installable-artifacts/3d7efdd47689eec4/public-install-page/5f98a43254409d1293e237dcce83b086) |

## Deskripsi Aplikasi

**Nama aplikasi:** Pinjem Aja

**Topik utama:** Sustainable Consumption

Pinjem Aja adalah platform berbasis komunitas yang memungkinkan pengguna meminjam dan meminjamkan barang. Pengguna dapat mengunggah barang yang sedang tidak dipakai beserta informasi dan harganya. Pengguna lain yang membutuhkan dapat mencari barang berdasarkan kategori, lokasi, ketersediaan, dan kondisi barang, lalu mengajukan peminjaman.

**Masalah yang diselesaikan:**
- Barang sering dibeli meski hanya digunakan sesekali (kalkulator, setrika, speaker, dll.).
- Banyak barang milik orang lain belum dimanfaatkan secara maksimal.
- Sulit menemukan barang yang bisa dipinjam dari orang di sekitar (tetangga, teman, komunitas).

**Public API:**
- **API Wilayah Indonesia** ([emsifa.com/api-wilayah-indonesia](https://emsifa.com/api-wilayah-indonesia/)) — dipakai untuk dropdown alamat bertingkat (provinsi, kota/kabupaten, kecamatan, kelurahan).

## Peran / Aktor Pengguna

| Aktor | Keterangan |
|-------|------------|
| Peminjam | Mahasiswa atau individu yang membutuhkan suatu barang. Mencari barang dan mengajukan peminjaman atau barter. |
| Pemilik Barang | Pengguna yang mengunggah barang, menyetujui atau menolak pengajuan, dan mengatur jadwal ambil-kembali. |

## Daftar Modul dan Pembagian Kerja

| No | Modul | Deskripsi | Anggota |
|----|-------|-----------|---------|
| 1 | Barang (Item Listing) | Listing barang: kategori, foto, deskripsi, harga, status ketersediaan | Della |
| 2 | Transaksi Pinjam & Barter | Pengajuan, persetujuan, jadwal ambil-kembali, status transaksi | Nafeeza |
| 3 | Pencarian & Filter | Pencarian berdasarkan kata kunci, kategori, lokasi kota (termasuk kota terdekat), kondisi barang, rentang harga, pengurutan, dan riwayat pencarian | Joceline |
| 4 | Profil | Profil pengguna, autentikasi, info pembayaran, dan riwayat transaksi | Khanyfatul |
| 5 | Chat | Komunikasi teks antarpengguna terkait barang | Fatma |

### Pembagian Tugas Bersama (Checkpoint 1)

| Anggota | Tugas bersama |
|---------|---------------|
| Della | Struktur project Flutter, push skeleton ke repo, kerangka README |
| Nafeeza | Tema Flutter dan kerangka navigasi (bottom navigation bar) |
| Joceline | Desain Figma versi mobile, palet warna, dan komponen referensi |
| Khanyfatul | Setup Django REST Framework, CORS, autentikasi, dan deploy ulang PWS |
| Fatma | Halaman contoh yang mengambil data dari API dengan tema dan komponen bersama |

## Alur Integrasi Data dengan Situs Web (PWS)

1. Data aplikasi disimpan di database situs web Django yang sudah di-deploy di PWS (Proyek Tengah Semester). Aplikasi Flutter tidak menyimpan data statis.
2. Di proyek Django, setiap modul menyediakan endpoint **Django REST Framework** (serializer dan view/viewset) yang mengembalikan data dalam format JSON.
3. Aplikasi Flutter memanggil endpoint tersebut secara asinkron lewat HTTP (`http` dan `pbp_django_auth`), dengan alamat dasar yang diatur di `lib/config/api_config.dart`.
4. Respons JSON diubah menjadi objek Dart (model) di `lib/features/<modul>/models/`, lalu ditampilkan di halaman Flutter.
5. Untuk aksi tambah, ubah, dan hapus data, Flutter mengirim request ke endpoint yang sesuai. Perubahan langsung tersimpan di database Django, sehingga data di aplikasi mobile dan situs web selalu sama.
6. Endpoint yang butuh login (misalnya tambah barang, transaksi, profil pribadi, riwayat pencarian, dan chat) memakai autentikasi sesi Django lewat `pbp_django_auth`.

## Konvensi API (untuk semua modul)

- **Format respons JSON seragam:** `{"status": true/false, "message": "...", ...}`. Kalau validasi gagal, tambahkan `"errors": {"field": ["pesan"]}` dengan status HTTP 400.
- **Autentikasi:** session cookie Django. CSRF dinonaktifkan khusus untuk jalur API (`CsrfExemptSessionAuthentication`) karena klien adalah aplikasi mobile, jadi Flutter tidak perlu mengirim CSRF token.
- **Default endpoint privat:** semua view DRF butuh login. Endpoint yang harus bisa diakses tanpa login (misalnya daftar barang) wajib diberi `@permission_classes([AllowAny])`.
- **Data privat:** jangan kirim alamat detail dan data pembayaran di endpoint publik.
- **Prefix:** tiap modul memakai `/api/<nama-modul>/`.

## Daftar Endpoint Django REST Framework (DRF)

Base URL produksi: `https://khanyfatul-muflikhat-pinjemaja.pws.cs.ui.ac.id`

### 1. Autentikasi & Profil (`userprofile` — Khanyfatul)
| Method | Endpoint | Auth | Status | Keterangan |
|--------|----------|------|--------|------------|
| `POST` | `/api/auth/register/` | Tidak | Aktif | Registrasi akun baru. Respons `201` atau `400` (berisi `errors` per field) |
| `POST` | `/api/auth/login/` | Tidak | Aktif | Login dan mulai sesi. Respons `200` atau `401` |
| `POST` | `/api/auth/logout/` | Tidak | Aktif | Logout dan akhiri sesi |
| `GET` | `/api/auth/status/` | Tidak | Aktif | Cek apakah sesi masih login (`is_authenticated`) |
| `GET` | `/api/profile/me/` | Ya | Dikerjakan | Ambil profil pengguna login (termasuk alamat & rekening) |
| `PUT` / `PATCH` | `/api/profile/me/` | Ya | Dikerjakan | Perbarui profil, domisili, dan info pembayaran |
| `GET` | `/api/profile/<user_id>/` | Tidak | Dikerjakan | Profil publik (tanpa alamat detail dan data pembayaran) |
| `DELETE` | `/api/profile/avatar/` | Ya | Dikerjakan | Hapus foto avatar |
| `POST` | `/api/profile/delete/` | Ya | Dikerjakan | Hapus akun (soft/hard) dengan konfirmasi password |

### 2. Barang / Item Listing (`item` — Della)
| Method | Endpoint | Auth | Keterangan |
|--------|----------|------|------------|
| `GET` | `/api/items/` | Tidak | Daftar seluruh barang tersedia (mendukung filter `?category=`) |
| `POST` | `/api/items/` | Ya | Tambah barang baru beserta foto (wajib punya info pembayaran) |
| `GET` | `/api/items/my/` | Ya | Daftar barang milik pengguna yang sedang login |
| `GET` | `/api/items/<uuid:id>/` | Tidak | Detail 1 barang beserta seluruh foto carousel |
| `PUT` / `PATCH` | `/api/items/<uuid:id>/` | Ya | Edit detail barang milik sendiri |
| `DELETE` | `/api/items/<uuid:id>/` | Ya | Hapus barang milik sendiri |
| `DELETE` | `/api/items/<uuid:id>/images/<int:image_id>/` | Ya | Hapus satu foto dari barang milik sendiri |

> **Catatan implementasi modul `item`:**
> - **Halaman & Widget (`lib/features/item/`):** `ItemHomeScreen` (beranda & kategori), `ItemListScreen` (katalog & filter kategori), `MyItemsScreen` (etalase barang saya dengan aksi Edit/Hapus), `ItemDetailScreen` (carousel foto, detail, info pemilik ke `PublicProfileScreen`, tombol Chat Pemilik & Ajukan Pinjaman), `ItemFormScreen` (tambah/edit barang + upload maks. 5 foto <= 5 MB; foto minimal 1, nama, kategori, harga, dan deskripsi wajib diisi, dengan validasi client/server), serta `ItemCard`, `ItemStatusBadge`, dan dialog konfirmasi hapus / `payment_info_required`.
> - **Model & Service:** `ItemSummary`, `ItemDetail`, `ItemImageModel`, `ItemOwner`, `ItemImageUpload` (`models/item.dart`), serta `ItemService` (`services/item_service.dart`) dan `item_auth_helper.dart` untuk autentikasi token (`Authorization: Token <token>` via `TokenStore.authHeaders`) serta penanganan `401` (bersihkan token dan arahkan ke `AuthScreen` tanpa retry).
> - **Format respons JSON:**
>   - Endpoint daftar (`GET /api/items/`, `GET /api/items/my/`): mengembalikan `{"status": true, "count": <int>, "items": [...]}` (memakai key `items`, bukan `data`).
>   - Endpoint detail/tambah/ubah (`GET /api/items/<uuid:id>/`, `POST /api/items/`, `PUT`/`PATCH /api/items/<uuid:id>/`): mengembalikan `{"status": true, "message": "...", "item": {...}}` (memakai key `item`, bukan `data`).
>   - Endpoint hapus (`DELETE /api/items/<uuid:id>/`, `DELETE /api/items/<uuid:id>/images/<int:image_id>/`): mengembalikan `{"status": true, "message": "..."}`.
>   - Respons error: `{"status": false, "message": "...", "code": "...", "errors": {...}}` (`code` dan `errors` opsional, misalnya `payment_info_required` atau `item_locked`).

### 3. Pencarian & Filter (`search` — Joceline)
| Method | Endpoint | Auth | Status | Keterangan |
|--------|----------|------|--------|------------|
| `GET` | `/api/search/` | Opsional | Aktif | Pencarian & filter barang (`q`, `category`, `location`, `condition`, `min_price`, `max_price`, `sort`, `nearby=1`). Validasi harga memakai `Decimal` + `is_finite()`. Mengembalikan `items`, `count`, `user_city`, dan 5 riwayat terakhir (`[]` untuk tamu). |
| `GET` | `/api/search/locations/` | Opsional | Aktif | Daftar lokasi kota unik (sudah dinormalisasi agar tidak duplikat seperti `Kota Depok` vs `Depok`), pilihan kategori, kondisi, dan `user_city`. |
| `GET` | `/api/search/history/` | Opsional | Aktif | Ambil maksimal 5 riwayat pencarian terakhir user login (`[]` bila belum login). |
| `DELETE` | `/api/search/history/<int:id>/` | Ya | Aktif | Hapus satu riwayat pencarian milik user login (`401` bila belum login, `404` bila milik user lain). |
| `DELETE` | `/api/search/history/clear/` | Ya | Aktif | Hapus seluruh riwayat pencarian milik user login (`401` bila belum login). |

> **Catatan format respons modul `search`:**
> - `GET /api/search/`: mengembalikan `{"status": true, "message": "...", "count": <int>, "user_city": "<kota>|null", "filters": {...}, "items": [...], "history": [...]}` (memakai key `items` dan `history`, bukan `data`).
> - `GET /api/search/locations/`: mengembalikan `{"status": true, "message": "...", "locations": [...], "user_city": "<kota>|null", "categories": [...], "conditions": [...]}`.
> - `GET /api/search/history/` & `DELETE /api/search/history/<int:id>/`: mengembalikan `{"status": true, "message": "...", "history": [...]}`.
> - `DELETE /api/search/history/clear/`: mengembalikan `{"status": true, "message": "...", "deleted_count": <int>, "history": []}`.
> - Respons error: `{"status": false, "message": "...", "errors": {...}}` (`errors` muncul pada validasi parameter harga `400`).
> - Autentikasi memakai header `Authorization: Token <token>` lewat `TokenStore.authHeaders`; jika menerima `401`, sesi dibersihkan dan pengguna diarahkan ke halaman login tanpa *retry* otomatis.

### 4. Transaksi Pinjam & Barter (`transaction` — Nafeeza)
| Method | Endpoint | Auth | Keterangan |
|--------|----------|------|------------|
| `GET` | `/api/transactions/borrowed/` | Ya | Riwayat peminjaman saya (sebagai peminjam) |
| `GET` | `/api/transactions/incoming/` | Ya | Daftar permintaan peminjaman masuk (sebagai pemilik barang) |
| `POST` | `/api/transactions/create/<uuid:item_id>/` | Ya | Ajukan peminjaman barang |
| `GET` | `/api/transactions/<uuid:id>/` | Ya | Detail transaksi |
| `PUT` / `PATCH` | `/api/transactions/<uuid:id>/` | Ya | Ubah jadwal/detail transaksi |
| `POST` | `/api/transactions/<uuid:id>/upload-proof/` | Ya | Upload atau ubah bukti pembayaran |
| `POST` | `/api/transactions/<uuid:id>/action/` | Ya | Ubah status transaksi (terima, tolak, konfirmasi bayar, batalkan, selesai) |
| `POST` | `/api/transactions/<uuid:id>/rating/` | Ya | Beri rating ke pemilik barang setelah transaksi selesai |

### 5. Chat (`chat` — Fatma)
| Method | Endpoint | Auth | Keterangan |
|--------|----------|------|------------|
| `GET` | `/api/chat/conversations/` | Ya | Daftar percakapan (inbox) pengguna |
| `POST` | `/api/chat/start/<uuid:item_id>/` | Ya | Mulai atau buka percakapan terkait barang tertentu |
| `GET` | `/api/chat/conversations/<int:id>/messages/` | Ya | Ambil daftar pesan dalam percakapan |
| `POST` | `/api/chat/conversations/<int:id>/messages/` | Ya | Kirim pesan baru |
| `PUT` / `PATCH` | `/api/chat/messages/<int:id>/` | Ya | Edit pesan milik sendiri |
| `DELETE` | `/api/chat/messages/<int:id>/` | Ya | Hapus pesan milik sendiri |

> **Catatan:** Endpoint autentikasi sudah di-deploy dan dapat diakses dari luar jaringan. Endpoint modul lain dapat disesuaikan sebelum pengumpulan akhir; tanda ✅/🚧 di tabel menunjukkan statusnya.

## Struktur Project

```text
lib/
├── main.dart                  # ThemeData & AppColors
├── menu.dart                  # Bottom Navigation Bar 5 modul
├── config/
│   └── api_config.dart        # base URL API
├── core/                      # bagian bersama
│   ├── config/
│   ├── theme/
│   ├── widgets/               # widget bersama (card, tombol, badge)
│   └── services/              # client API bersama / autentikasi
└── features/
    ├── item/                  # Barang
    ├── transaction/           # Transaksi
    ├── search/                # Pencarian & Filter
    ├── profile/               # Profil
    └── chat/                  # Chat
        ├── models/
        ├── services/
        ├── screens/
        └── widgets/
```

## Deployment

- APK diunggah sebagai **Release** di repositori GitHub ini dan di platform **Bitrise**.
- Aplikasi memakai logo buatan kelompok sendiri.
- Tautan APK ada di bagian [Tautan Penting](#tautan-penting).

## Menjalankan Proyek

```bash
git clone https://github.com/pbp-kelompok-a8/pinjemaja-mobile.git
cd pinjemaja-mobile
flutter pub get
flutter run -d chrome
```

Atur alamat server di `lib/config/api_config.dart`. Untuk emulator Android yang mengakses Django lokal, gunakan `http://10.0.2.2:8000`.

## Workflow Git

- Satu branch per modul atau fitur, misalnya `feat/search-screen`.
- Perubahan masuk ke `main` lewat Pull Request.
- Pesan commit memakai prefix `feat`, `fix`, `docs`, `chore`, atau `test`.

## Keterbatasan yang Diketahui

- CSRF dinonaktifkan di jalur API, dan CORS hanya mengizinkan origin `localhost` untuk keperluan development (Flutter Web di Chrome).
- Autentikasi mendukung session cookie (`CookieRequest`) serta API token untuk modul tertentu.

## Tangkapan Layar & Demo Modul

### Modul Barang / Item Listing (`item` — Della Permata Prasilda)

**Ringkasan fitur:**
- **Beranda** (`ItemHomeScreen`): *search bar* yang membuka tab Search, banner utama, tiga keunggulan, grid **KATEGORI** responsif (4 kolom di ponsel, 6 kolom di layar lebar), seksi **REKOMENDASI BARANG** dengan tautan "Lihat Semua", banner "Tentang PinjemAja", dan kartu "Cara Pinjam di PinjemAja".
- **Katalog** (`ItemListScreen`): daftar "Rekomendasi Barang" dengan filter kategori, kartu barang berstatus (*Sedang diproses* / *Sedang dipinjam*), dan tombol **+ Tambah Barang**.
- **Detail Produk** (`ItemDetailScreen`): carousel foto dengan penanda halaman dan penghitung, spesifikasi (kategori, kondisi, lokasi), kartu pemilik yang membuka profil publik (`PublicProfileScreen`), serta tombol bawah sesuai peran: pemilik (Edit/Hapus Barang), peminjam yang login (Chat Pemilik dan Ajukan Pinjaman), dan tamu (Masuk untuk Meminjam).
- **Tambah / Edit Barang** (`ItemFormScreen`): unggah maksimal 5 foto (<= 5 MB per foto), dengan foto minimal 1, nama, kategori, harga per hari, dan deskripsi **wajib diisi** (pesan error muncul per kolom). Kondisi dan status bisa diatur, lokasi diambil otomatis dari profil, dan pengguna tanpa info pembayaran mendapat dialog `payment_info_required`.
- **Hapus barang** lewat dialog konfirmasi "Hapus barang?".
- Terintegrasi dengan **Profile/Auth** (`TokenStore` dengan header `Authorization: Token <token>`, dan sesi `401` membersihkan token lalu membuka `AuthScreen` tanpa *retry* otomatis), **Search** (kartu barang membuka `ItemDetailScreen`), dan **Chat** (`ChatThreadScreen.openForItem`).
- Diuji lewat unit dan widget test di `test/features/item/item_module_test.dart` (parsing model, `ItemService`, layar Item, validasi form, dan alur sesi habis).

| Beranda | Katalog Rekomendasi Barang | Detail Produk |
| :---: | :---: | :---: | 
| <img src="docs/item/01_item_home.gif" width="190" alt="Beranda modul Barang" /> | <img src="docs/item/02_item_catalog.gif" width="190" alt="Katalog Rekomendasi Barang" /> | <img src="docs/item/03_item_detail.png" width="190" alt="Detail Produk dengan carousel foto" /> | 

| Tambah/Edit Barang | Validasi Kolom Wajib | Dialog Hapus Barang |
| :---: | :---: | :---: |
| <img src="docs/item/04_item_form.png" width="190" alt="Form Tambah / Edit Barang" /> | <img src="docs/item/05_item_form_validation.png" width="190" alt="Pesan error kolom wajib pada form barang" /> | <img src="docs/item/06_delete_dialog.png" width="190" alt="Dialog konfirmasi hapus barang" /> |

### Modul Pencarian & Filter (`search` — Joceline Nadine Immanuella)

**Ringkasan fitur:**
- Pencarian kata kunci real-time (*debounce* 400ms) pada nama dan deskripsi barang dari database produksi PWS.
- Filter cepat multi-kategori (chip horizontal) dan *bottom sheet* **Filter Barang** (urutkan, multi-kategori, lokasi kota + **Kota Terdekat** berbasis profil user login, kota kustom, kondisi barang, serta rentang harga dengan validasi client & server).
- Riwayat pencarian (CRUD) khusus user login (tersimpan otomatis maks. 255 karakter, tampil 5 terakhir, hapus satuan & hapus semua via `DELETE`).
- Terintegrasi dengan modul **Item** (`ItemDetailScreen` saat kartu ditekan + auto-refresh) dan **Profile/Auth** (`AuthProvider`, `TokenStore` dengan header `Authorization: Token <token>`, serta penanganan sesi `401` ke halaman login), dengan tinggi kartu yang menyesuaikan font sistem (`MediaQuery.textScalerOf(context)`).

| Halaman Cari Barang (Live PWS) | Bottom Sheet Filter Barang | Hasil Filter Aktif | Demo Alur Pencarian & Filter (GIF) |
| :---: | :---: | :---: | :---: |
| <img src="docs/search/01_search_home.png" width="190" alt="Halaman Cari Barang live PWS" /> | <img src="docs/search/02_filter_sheet.png" width="190" alt="Bottom Sheet Filter Barang" /> | <img src="docs/search/03_filtered_results.png" width="190" alt="Hasil filter aktif Bandung dan Termurah" /> | <img src="docs/search/search_demo.gif" width="190" alt="GIF demo alur modul Pencarian & Filter" /> |

## Pengungkapan Penggunaan AI (AI Disclosure)

### Modul Barang / Item Listing (`item` — Della)

- **Alat yang digunakan:** Claude (Anthropic) melalui antarmuka chat claude.ai sebagai asisten untuk menulis dan merapikan kode, test, serta dokumentasi.
- **Tujuan penggunaan:** Memperbarui UI modul Item sesuai desain (beranda, katalog, detail, etalase, dan form), menambah validasi kolom wajib pada form barang, menulis unit/widget test, menyelesaikan *merge conflict* di `item_detail_screen.dart`, serta menyusun pesan commit, deskripsi Pull Request, draf komentar review PR, dan dokumentasi README modul Item.
- **Strategi prompt:** Membatasi ruang lingkup ke folder `lib/features/item/` beserta test-nya agar tidak bentrok dengan modul anggota lain, menyertakan potongan kode asli, pesan error, atau tangkapan layar sebagai konteks, meminta perubahan sekecil mungkin pada file yang sudah ada, dan meninjau setiap keluaran AI secara manual sebelum di-commit.

#### Keterbatasan AI & Perbaikan Manual

| No | Masalah pada Kode Awal / Saran AI | Cara Terdeteksi | Perbaikan yang Dilakukan |
|----|-----------------------------------|------------------|--------------------------|
| 1 | Form tambah barang menetapkan kategori pertama (`camping`) sebagai nilai awal dan tidak memeriksa foto di sisi klien, sehingga barang bisa dikirim tanpa foto dan dengan kategori yang tidak dipilih sadar. | Pemeriksaan manual terhadap kebutuhan form (foto, nama, kategori, harga, dan deskripsi wajib diisi). | Kategori dibuat tanpa nilai awal dengan validator `Kategori wajib dipilih.`, minimal 1 foto diperiksa sebelum kirim (layar otomatis menggulir ke bagian foto dan kotak unggah berubah merah), kolom wajib diberi tanda `*`, serta test lama diperbarui dan test `ItemFormScreen mewajibkan foto, nama, kategori, harga, dan deskripsi` ditambahkan. |
| 2 | Saran penyelesaian conflict di `item_detail_screen.dart` mengasumsikan import `chat_thread_screen.dart` sudah ada dan modul chat belum tersedia, sehingga setelah conflict diselesaikan muncul error `ChatThreadScreen` tidak dikenali. | Garis merah dari analyzer di editor dan pengecekan keberadaan method `openForItem`. | Import ditambahkan kembali, memastikan `ChatThreadScreen.openForItem` tersedia setelah merge `main`, lalu tombol `Chat Pemilik` memakai `OutlinedButton.icon` dengan teks dipindah ke `label` (karena `OutlinedButton.icon` tidak punya parameter `child`). |
| 3 | `ItemService` awal memakai `CookieRequest`, tidak selaras dengan modul profil yang sudah beralih ke autentikasi token. | Evaluasi pola autentikasi modul profil dan koordinasi dengan anggota tim. | `ItemService` mengirim `Authorization: Token <token>` lewat `TokenStore` dengan fallback `CookieRequest`, dan `item_auth_helper.dart` menangani `401` dengan membersihkan token lalu membuka `AuthScreen` tanpa *retry* otomatis, lengkap dengan test header token dan test sesi habis. |
| 4 | Logo di banner "Tentang PinjemAja" berwarna kuning dan menyatu dengan latar banner yang juga kuning, sehingga bentuk logo tidak terlihat jelas. | Pemeriksaan visual langsung pada tangkapan layar aplikasi. | Logo `assets/images/logo.png` diletakkan di dalam kotak putih membulat 64x64 dengan `errorBuilder` berupa ikon cadangan, sehingga kontras dengan latar banner. |

### Modul Pencarian & Filter (`search` — Joceline)

- **Alat yang digunakan:** Asisten AI (Gemini / Antigravity) untuk bantuan perancangan awal endpoint DRF, implementasi widget Flutter, dan penulisan unit/widget test; serta **GitHub Copilot Code Review** pada Pull Request (`PinjemAja#59`).
- **Tujuan penggunaan:** Mempercepat pembuatan boilerplate serializer DRF, struktur widget (`SearchScreen`, `SearchFilterSheet`, `SearchItemCard`), dan skenario test otomatis sesuai konvensi tim.
- **Strategi prompt:** Membatasi ruang lingkup ke folder modul `search` agar tidak bentrok dengan modul anggota lain, mengacu pada konvensi respons JSON tim (`{"status", "message", "errors"}`) serta desain Figma mobile, dan selalu memverifikasi perubahan melalui unit/widget test serta *code review*.

#### Keterbatasan AI & Perbaikan Manual / Hasil Code Review

| No | Masalah pada Kode Awal / Saran AI | Cara Terdeteksi | Perbaikan yang Dilakukan |
|----|-----------------------------------|------------------|--------------------------|
| 1 | Riwayat pencarian anonim (`user=None`) dipakai bersama dan endpoint hapus/clear memakai `AllowAny`, sehingga klien anonim dapat menghapus riwayat klien lain. | Peer review dari Khanyfatul pada `PinjemAja#59`. | Membatasi riwayat pencarian hanya untuk user login (`IsAuthenticated` pada endpoint `DELETE`, `_get_recent_history` mengembalikan `[]` untuk tamu, dan `save_search_history` hanya dipanggil saat `request.user.is_authenticated`). |
| 2 | Validasi harga awal memakai `float()` yang meloloskan `"nan"`/`"inf"` (berisiko HTTP 500) dan menyimpan riwayat sebelum validasi selesai. | Peer review dari Khanyfatul pada `PinjemAja#59`. | Mengganti validasi ke `Decimal` + `is_finite()` + batas maksimum, menambah `.order_by('-created_at', '-pk')` eksplisit, memindah `save_search_history` setelah validasi harga, dan menormalisasi prefix `Kota`/`Kabupaten` agar daftar kota tidak duplikat. |
| 3 | Kata kunci tanpa batas panjang berisiko memicu `DataError` pada `SearchHistory.keyword` (`max_length=255`) di PostgreSQL, dan endpoint hapus masih menerima `POST` tanpa CSRF. | **GitHub Copilot Code Review** pada `PinjemAja#59`. | Membatasi panjang keyword riwayat maksimal 255 karakter (`query[:255]`), mengunci endpoint hapus/clear ke `@api_view(['DELETE'])` saja, dan menambah unit test (`20/20` lulus). |
| 4 | `SearchService` awal memakai `CookieRequest` langsung (kurang stabil untuk status HTTP `401`/`400`/`502`, respons `204` pada `DELETE`, dan perlu diselaraskan ke autentikasi token tim). | Evaluasi pola `ProfileService` tim + review Khanyfatul (`pinjemaja-mobile#15`) & update migrasi token. | Memindahkan `SearchService` ke `TokenStore.authHeaders` (`Authorization: Token <token>`), meneruskan status HTTP asli, mengizinkan respons `204`/body kosong pada `DELETE`, serta menangani `401` dengan membersihkan sesi dan mengarahkan ke login tanpa *retry* otomatis. |
| 5 | Tinggi kartu grid tetap (`mainAxisExtent: 236`) dan `Row` header `Barang Ditemukan` berisiko *overflow* pada layar kecil (`320px`) dengan font sistem besar (`1.3x`–`1.5x`). | Peer review Khanyfatul pada `pinjemaja-mobile#15` & pembuktian langsung lewat widget test `TextScaler.linear(1.3)`. | Menghitung `mainAxisExtent` dan tinggi chip kategori secara dinamis memakai `MediaQuery.textScalerOf(context)`, membungkus judul header dengan `Expanded`, serta menambah widget test `320px` + `1.3x` dengan `expect(tester.takeException(), isNull)`. |
| 6 | Environment lokal sempat gagal memuat foto karena storage default memakai Cloudinary tanpa kredensial `.env`. | Uji coba lokal langsung (`runserver` + Flutter). | Menambahkan fallback ke `MEDIA_URL` lokal pada `SearchItemSerializer.get_image_url()` tanpa mengubah konfigurasi produksi PWS. |
