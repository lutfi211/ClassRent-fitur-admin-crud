# ClassRent PRD Progress - User Self-Service CRUD

Dokumen ini merangkum progres terbaru proyek ClassRent setelah penambahan fitur CRUD profil untuk user yang sedang login. Fokus dokumen ini adalah fitur end-user/customer, bukan fitur admin, super admin, agency management, room management admin, atau booking management admin.

## 1. Ringkasan Produk

ClassRent adalah aplikasi penyewaan ruangan berbasis Flutter dan Supabase. Produk saat ini mendukung tiga role utama:

- `USER`
- `ADMIN`
- `SUPER_ADMIN`

Progress terbaru berfokus pada kemampuan user biasa untuk mengelola data profilnya sendiri secara self-service.

## 2. Scope Progress Ini

Scope yang dikerjakan:

- Read profile user yang sedang login.
- Update profile user yang sedang login.
- Soft delete account user yang sedang login.
- Tampilan profile screen yang lebih lengkap.
- Provider Riverpod untuk profile user.
- Repository Supabase khusus profile user.
- Migration SQL idempotent untuk kolom profile dan soft delete.

Di luar scope:

- CRUD user oleh admin.
- User management admin.
- Role management.
- Create user via admin.
- Admin dashboard.
- Super admin dashboard.
- Agency approval.
- Room management admin.
- Booking management admin.
- Edge Function.
- Supabase Admin API.

## 3. Status Arsitektur Saat Ini

### Frontend

- Flutter.
- Riverpod.
- GoRouter.
- Struktur feature-based masih dipertahankan.
- Profile user berada di `features/profile`.
- Entity user tetap memakai `AppUser` yang sudah ada.

### Backend

- Supabase Auth untuk session user.
- Supabase Postgres untuk data profil di tabel `public.users`.
- Repository profile mengambil user berdasarkan `auth.currentUser.id`.
- Soft delete dilakukan dengan update kolom `deleted_at` dan `deletion_reason`.
- RLS tidak diubah pada progress ini.

## 4. User Flow Saat Ini

### A. Read Profile

1. User login.
2. User membuka halaman profile.
3. Aplikasi mengambil data profile dari Supabase berdasarkan user yang sedang login.
4. Data yang ditampilkan:
   - nama
   - email
   - nomor telepon
   - avatar URL / foto profil
   - role
   - status verifikasi

### B. Update Profile

1. User membuka halaman profile.
2. User memilih edit profile.
3. User dapat mengubah:
   - `full_name`
   - `phone`
   - `avatar_url`
4. Field yang tidak dapat diubah:
   - `id`
   - `email`
   - `role`
   - `created_at`
   - status admin / agency
5. Setelah berhasil, data profile direfresh.

### C. Delete Account

1. User membuka halaman profile.
2. User memilih delete account.
3. User dapat mengisi alasan penghapusan secara opsional.
4. Sistem melakukan soft delete dengan mengisi:
   - `deleted_at`
   - `deletion_reason`
5. User logout dan diarahkan ke halaman login.
6. Data booking dan histori tetap aman karena tidak ada hard delete.

## 5. Fitur yang Sudah Ada

### Profile Read

Status: selesai.

Data profile user sekarang dibaca melalui provider:

- `userProfileProvider`

Repository membaca data dari tabel `users` dengan filter:

- `id = auth.currentUser.id`
- `deleted_at is null`

### Profile Update

Status: selesai.

Update hanya mengizinkan field:

- `full_name`
- `phone`
- `avatar_url`

Validasi dasar sudah tersedia:

- nama minimal 3 karakter
- nama maksimal 80 karakter
- nomor telepon hanya karakter valid dan panjang wajar
- avatar URL harus HTTP/HTTPS

### Soft Delete Account

Status: selesai.

Soft delete dilakukan dengan update:

- `deleted_at`
- `deletion_reason`
- `fcm_token = null`

Tidak ada hard delete terhadap `auth.users` atau `public.users`.

### Profile Screen

Status: selesai.

Halaman profile sekarang memiliki:

- loading state
- error state
- empty state
- profile header
- detail data user
- edit profile modal
- delete account dialog
- logout action

## 6. File yang Ditambahkan

### Repository Contract

`lib/features/profile/domain/repositories/profile_repository.dart`

Berisi kontrak:

- `getCurrentUserProfile()`
- `updateProfile()`
- `softDeleteAccount()`

### Repository Implementation

`lib/features/profile/data/repositories/supabase_profile_repository.dart`

Berisi implementasi Supabase untuk profile user yang sedang login.

### Provider

`lib/features/profile/presentation/providers/profile_providers.dart`

Provider yang ditambahkan:

- `profileRepositoryProvider`
- `userProfileProvider`
- `profileControllerProvider`

### Migration SQL

`supabase/migrations/20260605130000_self_service_user_profile_soft_delete.sql`

Migration idempotent untuk memastikan kolom berikut tersedia:

- `phone`
- `avatar_url`
- `deleted_at`
- `deletion_reason`

Migration juga menambahkan index:

- `idx_users_active`

Catatan: migration ini belum dieksekusi.

## 7. File yang Dimodifikasi

### Profile Screen

`lib/features/profile/presentation/screens/profile_screen.dart`

Perubahan:

- mengganti tampilan profile lama menjadi profile self-service yang lengkap
- menambahkan read profile dari `userProfileProvider`
- menambahkan edit profile modal
- menambahkan delete account dialog
- menambahkan loading, error, dan empty state
- tetap memakai `RoleAwareNavBar`

## 8. Acceptance Criteria

Fitur dianggap selesai jika:

- user login dapat melihat profile sendiri
- profile menampilkan nama, email, phone, avatar, role, dan verification status
- user dapat mengubah nama, phone, dan avatar URL
- user tidak dapat mengubah email, role, id, atau status admin
- update hanya berlaku untuk user yang sedang login
- delete account tidak melakukan hard delete
- soft delete mengisi `deleted_at` dan `deletion_reason`
- setelah delete account, user logout
- fitur admin dan super admin tidak berubah
- RLS tidak diubah

## 9. Risiko dan Catatan Teknis

### A. Upload Avatar

Saat ini update foto profil memakai field `avatar_url`. Upload file ke Supabase Storage belum ditambahkan karena bucket dan policy storage belum dipastikan tersedia.

### B. Soft Delete dan Auth Session

Soft delete hanya mengarsipkan row di `public.users`, lalu user logout. Akun di `auth.users` tidak dihapus.

### C. Query User Aktif

Repository profile sudah memakai filter `deleted_at is null`. Query lain yang menampilkan user aktif sebaiknya mengikuti pola ini jika nanti dibutuhkan.

### D. Sinkronisasi Auth State Lokal

Setelah update profile, `userProfileProvider` direfresh. Jika bagian aplikasi lain perlu langsung menampilkan nama/avatar terbaru dari `currentUserProvider`, perlu sinkronisasi tambahan pada auth state.

## 10. Prioritas Lanjutan

Urutan kerja berikutnya yang aman:

1. Tambahkan upload avatar ke Supabase Storage jika bucket dan policy sudah tersedia.
2. Sinkronkan perubahan profile ke auth state lokal.
3. Tambahkan validasi tambahan untuk format nomor telepon Indonesia jika diperlukan.
4. Tambahkan halaman konfirmasi delete account yang lebih kuat bila produk sudah masuk production.
5. Pastikan semua query user aktif menggunakan `deleted_at is null`.

## 11. Progress Estimate

Estimasi progress setelah update ini:

- Foundation dan arsitektur: 90%
- Authentication dan routing: 90%
- Super admin approval flow: 85%
- Admin dashboard dan room management: 80%
- Room detail editor: 70%
- Booking flow backend: 55%
- User self-service profile CRUD: 80%
- Payments: 20%
- Reviews: 20%
- Support tickets: 20%

Overall project progress: sekitar **72-76%**.

## 12. Catatan Penutup

Progress user self-service CRUD sudah cukup untuk milestone awal profile management. Fitur ini menjaga batas akses tetap sempit: user hanya dapat membaca, mengubah, dan melakukan soft delete terhadap akun miliknya sendiri.
