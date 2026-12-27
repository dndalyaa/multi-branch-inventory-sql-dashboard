WITH status_per_barang_cabang AS (
  SELECT
    nama_barang,
    kategori,
    nama_cabang,
    SUM(stok) AS total_stok_cabang
  FROM `proyek-518706.inventori_porto.master_inventori`
  GROUP BY nama_barang, kategori, nama_cabang 
)

SELECT
  nama_barang,
  kategori,
  -- Daftar cabang yang kekurangan stok (<= 5 unit)
  STRING_AGG(
    CASE WHEN total_stok_cabang <= 5 THEN CONCAT(nama_cabang, ' (', total_stok_cabang, ')') END,
    ', '
    ORDER BY total_stok_cabang ASC
  ) AS cabang_butuh_stok,
  
  -- Daftar cabang yang kelebihan stok (>= 50 unit)
  STRING_AGG(
    CASE WHEN total_stok_cabang >= 50 THEN CONCAT(nama_cabang, ' (', total_stok_cabang, ')') END,
    ', '
    ORDER BY total_stok_cabang DESC
  ) AS cabang_overstock
FROM status_per_barang_cabang
GROUP BY nama_barang, kategori
HAVING cabang_butuh_stok IS NOT NULL
   AND cabang_overstock IS NOT NULL
ORDER BY nama_barang
LIMIT 30;
