# Pipeline Data Inventori Multi-Cabang dan Dashboard Eksekutif

Proyek *end-to-end* pembersihan data, analisis eksploratif, dan *business intelligence* yang dibangun menggunakan Google BigQuery (SQL) dan Google Looker Studio. Memanfaatkan dataset inventori multi-cabang *open-source* dari Kaggle, proyek ini menyatukan 9 tabel cabang yang terpisah dengan skema tidak konsisten ke dalam satu tabel master yang bersih (`master_inventori`), lalu memvisualisasikan kesehatan stok, distribusi aset, dan risiko kekosongan stok dalam dashboard eksekutif interaktif.

## Alat & Teknologi
- **Data Warehouse & ETL:** Google BigQuery (Standard SQL)
- **Visualisasi Data & BI:** Google Looker Studio
- **Sumber Dataset:** Dataset Open-Source Kaggle
- **Dashboard Interaktif:** [Dashboard Looker Studio](https://datastudio.google.com/u/0/reporting/6705fd52-1e44-4861-ae41-72f0f4a2878e/page/YE1FG/edit)

## Ringkasan Proyek & Metrik Utama
| Metrik | Nilai | Keterangan |
| :--- | :--- | :--- |
| Data Bersih | 8.173 baris | 1 baris = 1 catatan SKU cabang |
| Cabang yang Digabung | 9 cabang | `cabang1` sampai `cabang9` |
| Produk Unik | 81 produk | Dihitung melalui `DISTINCT nama_barang` |
| Total Unit Stok | 311.507 unit | Di seluruh cabang |
| Total Nilai Aset Inventori | Rp 4,14 miliar | Penjumlahan `harga * stok` |

## Tantangan Kualitas Data
Sebelum dianalisis, 9 tabel cabang mentah memiliki beberapa kendala struktur dan format:
- **Skema kolom tidak konsisten dan salah ketik** antar cabang (contoh: `nmaa_barang`, `kd_rbg`, `jenis_barng`, `sotck`, `i_dproduk`, `tqy`, `prodct_name`, `jeins_barang`).
- **Format harga bercampur** antara simbol mata uang Rp, spasi, titik pemisah ribuan (contoh: 67.000, Rp1.000), dan akhiran desimal (contoh: 65000.00).
- **Nilai kosong (*missing values*)** termasuk `NULL` atau teks kosong pada `nama_barang` serta label kategori yang bernilai `NULL`.
- **Kode SKU tidak seragam** antar cabang, sehingga produk yang sama persis bisa memiliki ID berbeda (contoh: Beras Rojolele 5kg muncul dalam 124 kode SKU berbeda di 9 cabang).

### Peta Penyeragaman Skema
| Cabang | Kolom SKU Mentah | Kolom Produk Mentah | Kolom Kategori Mentah | Kolom Harga Mentah | Kolom Stok Mentah |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Cabang 01 | `kd_brg` | `nmaa_barang` | `category` | `price` | `stock` |
| Cabang 02 | `id_produk` | `item` | `kategori` | `harga_jual` | `stock` |
| Cabang 03 | `product_id` | `item` | `ktg` | `price` | `stok_sisa` |
| Cabang 04 | `kd_rbg` | `product_name` | `kategori` | `price` | `jumlah_stk` |
| Cabang 05 | `id_produk` | `product_name` | `jenis_barng` | `nominal` | `sotck` |
| Cabang 06 | `i_dproduk` | `nm_brg` | `ktg` | `hrg` | `tqy` |
| Cabang 07 | `barcode` | `product_name` | `category` | `harga_jual` | `qty` |
| Cabang 08 | `product_id` | `prodct_name` | `jenis_barang` | `harga_jual` | `qty` |
| Cabang 09 | `barcode` | `nma_produk` | `jeins_barang` | `nominal` | `stok_sisa` |

## Pipeline Pembersihan & Transformasi Data
Seluruh 9 tabel cabang digabungkan menggunakan `UNION ALL` dengan alias kolom yang seragam, disaring untuk menghapus kunci atau nama produk yang kosong, dibersihkan memakai `REGEXP_REPLACE` bersarang dan `SAFE_CAST` (menghapus akhiran .00 lebih dulu lalu karakter non-angka), serta diperkaya dengan kolom bisnis turunan (`total_nilai_stok` dan `status_stok`). Skrip lengkapnya tersedia di folder `sql/`.

### Aturan Klasifikasi Status Stok
- **Out of Stock:** `stok` ≤ 0
- **Low Stock:** 1 ≤ `stok` ≤ 5
- **Healthy:** 6 ≤ `stok` ≤ 49
- **Overstock:** `stok` ≥ 50

## Temuan Utama

### Ringkasan Performa per Kategori
| Kategori | Produk Unik | Unit Stok | Nilai Aset | Out of Stock | Overstock |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Sembako | 14 | 50.531 | Rp 1,39 miliar | 149 | 581 |
| Lainnya* | 81 | 43.021 | Rp 574,8 juta | 139 | 500 |
| Rokok | 5 | 20.820 | Rp 574,2 juta | 31 | 215 |
| Pembersih | 7 | 25.840 | Rp 379,5 juta | 64 | 288 |
| Perawatan Bayi | 2 | 6.833 | Rp 338,4 juta | 17 | 82 |
| Perawatan Pribadi | 13 | 47.651 | Rp 312,4 juta | 117 | 545 |
| Minuman | 19 | 68.632 | Rp 287,6 juta | 172 | 766 |
| Bumbu | 8 | 31.500 | Rp 236,7 juta | 71 | 350 |
| Makanan | 5 | 16.679 | Rp 45,8 juta | 51 | 198 |

*\*`Lainnya` mencakup catatan yang kategori aslinya bernilai `NULL` lalu diisi menggunakan `COALESCE`, sehingga seluruh 81 nama produk unik muncul setidaknya satu kali di bawah label ini.*

### Poin Analisis Penting
- **Konsentrasi Aset:** Sembako memimpin total nilai inventori sebesar 33,57% (Rp 1,39 miliar), diikuti Lainnya (13,89%) dan Rokok (13,87%).
- **Titik Rawan Stok Kosong & Berlebih:** Minuman mencatat jumlah Out of Stock tertinggi (172 baris) sekaligus Overstock tertinggi (766 baris), menandakan alokasi stok yang belum merata antar cabang.
- **Variasi Antar Cabang:** Cabang 08 memegang nilai aset tertinggi (Rp 503,9 juta) dibandingkan Cabang 04 (Rp 408,2 juta), sementara Cabang 01 mencatat 105 baris Out of Stock.
- **Fragmentasi SKU:** Karena nilai `kode_barang` mentah tidak konsisten antar cabang, penghitungan keragaman produk menggunakan `COUNT(DISTINCT nama_barang)` (81 produk) mencegah penggelembungan angka akibat ID yang belum terstandarisasi.

## Rekomendasi Tindak Lanjut
- Memprioritaskan transfer stok internal dengan memindahkan barang Overstock (≥ 50 unit) ke cabang yang berstatus Low Stock atau Out of Stock (≤ 5 unit) sebelum melakukan pemesanan ulang.
- Menyatukan kode cabang yang terpecah ke dalam satu katalog Master SKU terpusat di seluruh 9 cabang.
- Memantau produk yang sering mengalami Out of Stock secara dinamis menggunakan filter interaktif di Looker Studio.

## Dashboard Eksekutif (Looker Studio)
Dibangun dengan tema monokrom biru-slate agar mudah dibaca oleh manajemen:
- **Kontrol Filter Interaktif:** filter dinamis berdasarkan cabang (`nama_cabang`), kategori (`kategori`), status (`status_stok`), dan pencarian produk.
- **Kartu Skor KPI:** Total Nilai Aset, Total Unit Stok, Produk Unik, dan Total Cabang.
- **Visualisasi:** Horizontal Bar Chart (*Total Asset Value by Branch*), Donut Chart (*Asset Contribution by Category*), 100% Stacked Bar Chart (*Stock Health Status Distribution*), tabel performa kategori, dan Funnel Chart (*Top 10 Out of Stock Products*).

## Struktur Repository
```text
multi-branch-inventory-sql-dashboard/
├── sql/
│   ├── 01_pipeline_master_inventori.sql
│   ├── 02_eda_branch_summary.sql
│   ├── 03_category_and_stock_transfer.sql
│   └── 04_data_quality_audit.sql
├── dashboard_preview.png
└── README.md
```
