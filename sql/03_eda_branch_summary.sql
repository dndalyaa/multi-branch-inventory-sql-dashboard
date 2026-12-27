WITH ringkasan_cabang AS (
  SELECT
    nama_cabang,
    COUNT(*) AS total_baris,
    COUNT(DISTINCT nama_barang) AS total_produk_unik,
    COUNT(DISTINCT kategori) AS total_kategori,
    SUM(stok) AS total_unit_stok,
    ROUND(AVG(stok), 1) AS rata_rata_stok_per_barang,
    ROUND(MIN(harga), 0) AS harga_termurah,
    ROUND(AVG(harga), 0) AS rata_rata_harga,
    ROUND(MAX(harga), 0) AS harga_termahal,
    CAST(ROUND(SUM(total_nilai_stok), 0) AS INT64) AS total_nilai_aset,
    COUNTIF(status_stok = 'Out of Stock') AS jml_out_of_stock,
    COUNTIF(status_stok = 'Low Stock') AS jml_low_stock,
    COUNTIF(status_stok = 'Healthy') AS jml_healthy,
    COUNTIF(status_stok = 'Overstock') AS jml_overstock
  FROM `proyek-518706.inventori_porto.master_inventori`
  GROUP BY nama_cabang),

list_barang_ekstrem AS (
  SELECT
    m.nama_cabang,
    -- Gabungkan semua nama barang unik yang harganya = harga_termurah
    STRING_AGG(
      DISTINCT CASE WHEN ROUND(m.harga, 0) = r.harga_termurah THEN m.nama_barang END,
      ', '
      ORDER BY CASE WHEN ROUND(m.harga, 0) = r.harga_termurah THEN m.nama_barang END
    ) AS barang_termurah,
    
    -- Gabungkan semua nama barang unik yang harganya = harga_termahal
    STRING_AGG(
      DISTINCT CASE WHEN ROUND(m.harga, 0) = r.harga_termahal THEN m.nama_barang END,
      ', '
      ORDER BY CASE WHEN ROUND(m.harga, 0) = r.harga_termahal THEN m.nama_barang END
    ) AS barang_termahal
  FROM `proyek-518706.inventori_porto.master_inventori` m
  JOIN ringkasan_cabang r
    ON m.nama_cabang = r.nama_cabang
  GROUP BY m.nama_cabang)

SELECT
  r.nama_cabang,
  r.total_baris,
  r.total_produk_unik,
  r.total_kategori,
  r.total_unit_stok,
  r.rata_rata_stok_per_barang,
  r.harga_termurah,
  e.barang_termurah,
  r.rata_rata_harga,
  r.harga_termahal,
  e.barang_termahal,
  r.total_nilai_aset,
  r.jml_out_of_stock,
  r.jml_low_stock,
  r.jml_healthy,
  r.jml_overstock
FROM ringkasan_cabang r
JOIN list_barang_ekstrem e
  ON r.nama_cabang = e.nama_cabang
ORDER BY r.total_nilai_aset ASC;
