CREATE OR REPLACE TABLE `proyek-518706.inventori_porto.master_inventori` AS

WITH data_gabungan AS (
  -- Cabang 1
  SELECT 'Cabang 01' AS nama_cabang, kd_brg AS kode_barang, nmaa_barang AS nama_barang, category AS kategori, price AS harga_raw, stock AS stok_raw
  FROM `proyek-518706.inventori_porto.cabang1`
  UNION ALL
  -- Cabang 2
  SELECT 'Cabang 02', id_produk, item, kategori, harga_jual, stock
  FROM `proyek-518706.inventori_porto.cabang2`
  UNION ALL
  -- Cabang 3
  SELECT 'Cabang 03', product_id, item, ktg, price, stok_sisa
  FROM `proyek-518706.inventori_porto.cabang3`
  UNION ALL
  -- Cabang 4
  SELECT 'Cabang 04', kd_rbg, product_name, kategori, price, jumlah_stk
  FROM `proyek-518706.inventori_porto.cabang4`
  UNION ALL
  -- Cabang 5
  SELECT 'Cabang 05', id_produk, product_name, jenis_barng, nominal, sotck
  FROM `proyek-518706.inventori_porto.cabang5`
  UNION ALL
  -- Cabang 6
  SELECT 'Cabang 06', i_dproduk, nm_brg, ktg, hrg, tqy
  FROM `proyek-518706.inventori_porto.cabang6`
  UNION ALL
  -- Cabang 7
  SELECT 'Cabang 07', barcode, product_name, category, harga_jual, qty
  FROM `proyek-518706.inventori_porto.cabang7`
  UNION ALL
  -- Cabang 8
  SELECT 'Cabang 08', product_id, prodct_name, jenis_barang, harga_jual, qty
  FROM `proyek-518706.inventori_porto.cabang8`
  UNION ALL
  -- Cabang 9
  SELECT 'Cabang 09', barcode, nma_produk, jeins_barang, nominal, stok_sisa
  FROM `proyek-518706.inventori_porto.cabang9`),

data_bersih AS (
  SELECT
    nama_cabang,
    TRIM(CAST(kode_barang AS STRING)) AS kode_barang,
    TRIM(CAST(nama_barang AS STRING)) AS nama_barang,
    TRIM(COALESCE(CAST(kategori AS STRING), 'Lainnya')) AS kategori,
    -- 1) Buang '.00' di akhir string (format desimal CSV)
    -- 2) Buang semua karakter selain angka ('Rp', titik ribuan, spasi)
    SAFE_CAST(
      REGEXP_REPLACE(
        REGEXP_REPLACE(TRIM(CAST(harga_raw AS STRING)), r'\.00$', ''),
        r'[^0-9]', ''
      ) AS FLOAT64
    ) AS harga,
    SAFE_CAST(stok_raw AS INT64) AS stok
  FROM data_gabungan
  WHERE kode_barang IS NOT NULL
    AND nama_barang IS NOT NULL
    AND TRIM(CAST(nama_barang AS STRING)) != '')

SELECT
  nama_cabang,
  kode_barang,
  nama_barang,
  kategori,
  harga,
  stok,
  (COALESCE(harga, 0) * COALESCE(stok, 0)) AS total_nilai_stok,
  CASE
    WHEN stok <= 0 THEN 'Out of Stock'
    WHEN stok <= 5 THEN 'Low Stock'
    WHEN stok >= 50 THEN 'Overstock'
    ELSE 'Healthy'
  END AS status_stok
FROM data_bersih;
