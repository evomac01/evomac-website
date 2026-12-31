# EVOMAC Integrated System — Tahap 1

## Keputusan
- Database dan autentikasi: Supabase.
- Aplikasi utama: website EVOMAC.
- Pembuatan akun: Admin membuat akun pengguna.
- Peran: admin, coach (pelatih), parent (orang tua).
- Identitas visual: hitam, orange, putih.

## Berkas tahap pertama
- `dashboard/index.html`: kerangka dashboard responsif.
- `dashboard/login.html`: rancangan halaman login; tombol sengaja belum aktif.
- `dashboard/assets/dashboard.css`: tema dan layout.
- `dashboard/assets/dashboard.js`: pratinjau peran, bukan otorisasi sungguhan.

## Batasan keamanan
Pratinjau peran hanya untuk memeriksa desain. Ia tidak mengamankan data dan bukan kontrol akses. Autentikasi dan otorisasi wajib dilakukan melalui Supabase Auth, tabel profil peran, dan Row Level Security (RLS) pada setiap tabel sensitif. Jangan menaruh Supabase service-role key di browser.

## Tahap berikutnya
1. Buat project Supabase dan siapkan URL serta anon/publishable key untuk frontend.
2. Buat skema profiles, athletes, parents, athlete_parents, coaches, training_sessions, attendance, arrow_scores, evaluations, athlete_reports, payments, dan events.
3. Terapkan RLS: admin sesuai kebijakan admin; pelatih hanya kelompok/atlet binaannya; orang tua hanya atlet yang terhubung.
4. Buat provisioning akun oleh admin melalui backend tepercaya/Edge Function; secret hanya di server.
5. Hubungkan login, logout, pemulihan sesi, dashboard dan formulir data.
6. Uji akses positif dan negatif untuk setiap peran sebelum publikasi.

## Melihat rancangan
Buka `dashboard/index.html` pada branch pengembangan. Halaman publik utama tidak diubah pada tahap ini.
