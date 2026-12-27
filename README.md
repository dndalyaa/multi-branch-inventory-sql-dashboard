# Multi-Branch Inventory Data Pipeline and Executive Dashboard

An end-to-end data cleaning, exploratory analysis, and business intelligence project built with **Google BigQuery (SQL)** and **Google Looker Studio**. Using an open-source **Kaggle** multi-branch inventory dataset, this project consolidates 9 disconnected branch tables with inconsistent schemas into a single clean master table (`master_inventori`) and visualizes stock health, asset distribution, and stockout risks in an interactive executive dashboard.

## Tools & Technologies
- **Data Warehouse & ETL:** Google BigQuery (Standard SQL)
- **Data Visualization & BI:** Google Looker Studio
- **Dataset Source:** Open-Source Kaggle Dataset
- **Live Dashboard:** [Dashboard Looker Studio
](https://datastudio.google.com/u/0/reporting/6705fd52-1e44-4861-ae41-72f0f4a2878e/page/YE1FG/edit)
## Project Overview & Key Metrics
| Metric | Value | Note |
| :--- | :--- | :--- |
| Clean Records | 8,173 rows | 1 row = 1 branch SKU record |
| Branches Consolidated | 9 branches | `cabang1` – `cabang9` |
| Unique Products | 81 products | Counted via `DISTINCT nama_barang` |
| Total Stock Units | 311,507 units | Across all branches |
| Total Inventory Asset Value | Rp 4.14B | Sum of `harga * stok` |

## Data Quality Challenges
Before analysis, the 9 raw branch tables suffered from several structural and formatting issues:
- **Inconsistent column schemas and typos** across branches (e.g., `nmaa_barang`, `kd_rbg`, `jenis_barng`, `sotck`, `i_dproduk`, `tqy`, `prodct_name`, `jeins_barang`).
- **Mixed price formats** combining currency symbols (`Rp`), spaces, Indonesian thousand-separator dots (e.g., `67.000`, `Rp1.000`), and trailing decimal suffixes (e.g., `65000.00`).
- **Missing values** including `NULL` or empty `nama_barang` records and `NULL` category labels.
- **Unstandardized SKU codes** across branches — the exact same product could carry completely different IDs (e.g., **Beras Rojolele 5kg** appeared under **124 distinct SKU codes** across the 9 branches).

### Schema Harmonization Map
| Branch | Raw SKU Column | Raw Product Column | Raw Category Column | Raw Price Column | Raw Stock Column |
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

## SQL Data Cleaning & Transformation Pipeline
All 9 branch tables were merged via `UNION ALL` with unified column aliases, filtered to remove missing keys and blank product names, cleaned using nested `REGEXP_REPLACE` and `SAFE_CAST`, and enriched with calculated business fields (`total_nilai_stok` and `status_stok`).

```sql
-- Core cleaning and feature engineering logic (see full pipeline in /sql)
data_bersih AS (
  SELECT
    nama_cabang,
    TRIM(CAST(kode_barang AS STRING)) AS kode_barang,
    TRIM(CAST(nama_barang AS STRING)) AS nama_barang,
    TRIM(COALESCE(CAST(kategori AS STRING), 'Lainnya')) AS kategori,
    -- Strip trailing '.00' decimals first, then remove non-digit characters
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
```

### Stock Status Classification Rules
- **Out of Stock:** `stok <= 0`
- **Low Stock:** `1 <= stok <= 5`
- **Healthy:** `6 <= stok <= 49`
- **Overstock:** `stok >= 50`

## Key Findings

### Category Performance Summary
| Category | Unique Products | Stock Units | Asset Value | Out of Stock | Overstock |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Sembako | 14 | 50,531 | Rp 1.39B | 149 | 581 |
| Lainnya* | 81 | 43,021 | Rp 574.8M | 139 | 500 |
| Rokok | 5 | 20,820 | Rp 574.2M | 31 | 215 |
| Pembersih | 7 | 25,840 | Rp 379.5M | 64 | 288 |
| Perawatan Bayi | 2 | 6,833 | Rp 338.4M | 17 | 82 |
| Perawatan Pribadi | 13 | 47,651 | Rp 312.4M | 117 | 545 |
| Minuman | 19 | 68,632 | Rp 287.6M | 172 | 766 |
| Bumbu | 8 | 31,500 | Rp 236.7M | 71 | 350 |
| Makanan | 5 | 16,679 | Rp 45.8M | 51 | 198 |

*\*`Lainnya` includes records whose raw category was `NULL` and imputed using `COALESCE`, which is why all 81 unique product names appear at least once under this label.*

### Analytical Highlights
- **Asset Concentration:** **Sembako** leads total inventory value at **33.57% (Rp 1.39B)**, followed by **Lainnya (13.89%)** and **Rokok (13.87%)**.
- **Stockout & Overstock Hotspots:** **Minuman** records both the highest **Out of Stock** count (**172 records**) and the highest **Overstock** count (**766 records**), signaling uneven stock allocation across branches.
- **Branch Variance:** **Cabang 08** holds the highest asset value (**Rp 503.9M**) compared to **Cabang 04** (**Rp 408.2M**), while **Cabang 01** records **105 Out of Stock** records.
- **SKU Fragmentation:** Because raw `kode_barang` values are inconsistent across branches, tracking product diversity via `COUNT(DISTINCT nama_barang)` (**81 products**) prevents misleading inflation caused by unstandardized IDs.

## Actionable Recommendations
- Prioritize internal stock transfers by shifting Overstock items (>= 50 units) to Low or Out of Stock branches (<= 5 units) before reordering.
- Unify fragmented branch codes into one centralized Master SKU catalog across all 9 branches.
- Track high-frequency Out of Stock products dynamically using interactive Looker Studio filters.

## Executive Dashboard (Looker Studio)
Built with a clean monochrome slate-blue theme for executive readability:
- **Interactive Filter Controls:** Filter dynamically by branch (`nama_cabang`), category (`kategori`), status (`status_stok`), and product search.
- **KPI Scorecards:** Total Asset Value, Total Stock Units, Unique Products, and Total Branches.
- **Visualizations:** Horizontal Bar Chart (*Total Asset Value by Branch*), Donut Chart (*Asset Contribution by Category*), 100% Stacked Bar Chart (*Stock Health Status Distribution*), Category Performance Table, and Funnel Chart (*Top 10 Out of Stock Products*).

## Repository Structure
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
