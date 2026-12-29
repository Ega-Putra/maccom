<p align="center"><img src="../Resources/Assets/Maccom.png" alt="Ikon Maccom" width="112"></p>

# Maccom untuk macOS

Kompres PDF, dokumen Office, gambar, musik, dan video langsung dari Finder. File asli tetap di tempatnya. Kompresi menyimpan salinan yang lebih kecil. Konversi menyimpan salinan dalam format pilihanmu.

[English](../README.md) · [Unduh versi 1.2.0](https://github.com/Ega-Putra/maccom/releases/tag/v1.2.0) · [Perbandingan ukuran](../README.md#compression-results) · [Panduan build](BUILD.md)

<p align="center">
  <a href="media/maccom-demo.mp4"><img src="images/maccom-demo.gif" width="800" alt="Kompresi contoh MP4 di Finder dengan preset High, dari 39,4 MB menjadi 690 KB"></a><br>
  <a href="media/maccom-demo.mp4">Tonton demo 11 detik · MP4 · 1080p</a>
</p>

## Instalasi

**Baru di v1.2.0** · Perluasan [konversi format](#konversi-format): PDF ↔ gambar, gabung banyak gambar jadi PDF, ekspor video ke GIF/WebP/audio, ICO, dan pilihan kualitas pada **Konversi File…**.

1. Buka **Tentang Mac Ini** di menu Apple. Pilih DMG Apple Silicon untuk chip seri M atau Intel untuk prosesor Intel. Paket Universal bisa dipakai untuk keduanya. Butuh macOS 14 atau lebih baru.
2. Buka DMG dan seret Maccom ke folder Aplikasi. Keluarkan DMG lalu buka Maccom dari Aplikasi.
3. Pilih **Atur Ekstensi…** dan aktifkan **MaccomFinder** di Ekstensi Finder. Tanpa ekstensi, kamu tetap bisa memakai **Pilih File…**.

Versi pratinjau masih menggunakan tanda tangan lokal dan belum dinotarisasi Apple. macOS mungkin memblokir unduhan. Semua paket menyertakan FFmpeg, FFprobe, dan ImageMagick. Tidak perlu memasang alat tambahan.

## Penggunaan

Klik kanan file di Finder lalu pilih **Kompres PDF** atau perintah sesuai jenis file. Kamu bisa memilih beberapa format sekaligus. Setiap file diproses terpisah. Hasil seperti `Laporan - Dikompres.pdf` muncul di folder asal. Jika nama sudah ada, Maccom menambahkan nomor.

Aktifkan **Mode lanjutan** untuk memilih Rendah, Sedang, atau Tinggi. Rendah mempertahankan lebih banyak detail. Tinggi bisa mengurangi ketajaman gambar. Untuk penggunaan sekali klik, PDF dioptimalkan untuk layar, sedangkan file lain memakai Sedang.

### Konversi format

Klik kanan file di Finder, buka **Konversi ke** di bawah **Kompres**, lalu pilih format tujuan. Di aplikasi, pilih **Konversi File…**. Untuk konversi sekaligus, pilih file dari satu kategori. Format yang sudah dipakai salah satu file akan disembunyikan.

- Gambar bisa dikonversi ke JPG, JPEG, PNG, WebP, HEIC, AVIF, GIF, TIFF, BMP, JP2, QOI, ICO, atau PDF (banyak gambar sekaligus digabung menjadi satu PDF).
- Video bisa dikonversi ke MP4, MOV, M4V, MKV, WebM, AVI, animasi GIF/WebP, atau diekstrak audionya ke MP3, M4A, AAC, WAV, dan FLAC.
- Audio bisa dikonversi ke MP3, M4A, AAC, WAV, FLAC, AIFF, OGG, Opus, CAF, atau WMA.
- PDF bisa diekspor ke PNG, JPG, JPEG, WebP, HEIC, atau TIFF (satu gambar per halaman).

Maccom menyimpan salinan seperti `Foto - Dikonversi.jpg` meskipun ukurannya bertambah. Bagian transparan menjadi putih pada JPEG. Untuk animasi, pilih GIF atau WebP. Konversi video menyertakan video utama dan trek audio tanpa subtitel. Aktifkan **Mode lanjutan** untuk memilih tingkat kualitas pada **Konversi File…**. Hasil bergantung pada codec sumber.

### Kompres musik

Klik kanan lagu dan pilih **Kompres MP3** atau perintah sesuai ekstensi. Pilih beberapa format audio sekaligus untuk memunculkan **Kompres Audio**. Kamu juga bisa memakai **Pilih File…**.

Aktifkan **Mode lanjutan** untuk memilih target bitrate stereo **Rendah 256 kbps**, **Sedang 160 kbps** (default), atau **Tinggi 96 kbps**. Target mono masing-masing 128, 80, dan 48 kbps. Bitrate aktual bergantung pada encoder.

MP3, AAC, M4A, M4B, OGG, OGA, dan Opus mempertahankan ekstensi. WAV, FLAC, AIFF, CAF, WMA, dan format lain yang didukung menghasilkan M4A dengan codec AAC. Misalnya, `Konser.wav` menghasilkan `Konser - Dikompres.m4a`.

Gunakan file dengan satu trek audio. Kompresi mengurangi sebagian detail suara dan mengubah audio multikanal menjadi stereo. Tag, sampul album, atau bab bisa berubah atau hilang. File berproteksi dan codec tertentu bisa gagal diproses.

Panel progres otomatis muncul ketika proses cukup lama. Audio dan video menampilkan persentase jika durasinya tersedia. Nonaktifkan **Tampilkan dialog setelah pemrosesan** bila ingin bekerja tanpa dialog hasil. Pesan kesalahan tetap muncul.

## Format dan privasi

- PDF tetap berupa PDF. Dokumen Office modern seperti DOCX, XLSX, dan PPTX dikompresi dengan mengoptimalkan gambar di dalamnya. File teks saja mungkin tidak mengecil.
- Beberapa format berubah saat disalin. Contohnya RAW ke JPEG, PSD ke PNG datar, dan beberapa video lama ke MP4. Simpan versi asli untuk tanda tangan digital, layer, HDR, dan trek media tambahan.
- File diproses di Mac. Atur izin Downloads, Documents, atau Desktop melalui **Akses folder**. Akses disk penuh tidak diperlukan.
- Ikon Dock muncul saat pengaturan dibuka. Setelah pengaturan ditutup dan antrean serta dialog selesai, aplikasi utama keluar otomatis. Ekstensi Finder tetap tersedia.

Jika menu hilang, pastikan hanya satu Maccom terpasang, ekstensi aktif, dan semua file yang dipilih [didukung](../Sources/Shared/Menu.swift). Coba file di folder pengguna lokal. Untuk lokasi lain gunakan **Pilih File…**.

Kode Maccom memakai [GPL-3.0-only](../LICENSE). [Komponen media](../Vendor/SOURCES.md) memakai lisensinya masing-masing.
