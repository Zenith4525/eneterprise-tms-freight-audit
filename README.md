**[Launch Live Interactive Dashboard](https://Zenith4525.github.io/enterprise-tms-freight-audit/)**
# Enterprise TMS Freight Audit, Spot Leakage & DC Detention Analytics

> **Explore the Executed Analysis Directly on GitHub:**
> - **Executed Jupyter Notebook (Tables + Inline Charts):** [Enterprise_TMS_Freight_Audit_Analysis.ipynb](Enterprise_TMS_Freight_Audit_Analysis.ipynb)
> - **PostgreSQL Portfolio Queries (with Verified Outputs):** [sql/tms_freight_audit_queries.sql](sql/tms_freight_audit_queries.sql)
> - **Power BI DAX Measures:** [powerbi/tms_dax_measures.dax](powerbi/tms_dax_measures.dax)
> - **Executive Excel Dashboard:** [excel/Enterprise_TMS_Freight_Audit_Dashboard.xlsx](excel/Enterprise_TMS_Freight_Audit_Dashboard.xlsx)

## 1. Business Problem
The Inbound Transportation & Freight Audit team at a national retail distribution network faced margin erosion despite an active Prepaid-to-Collect conversion program. This project audits **25,094 raw EDI 210 freight invoices** (**$39.16M** in all-in freight spend) to quantify:
1. Unit economics and service trade-offs across **Contract RFP**, **Vendor Prepaid**, and **Spot Market** tenders.
2. Seasonal **Q4 Spot Market leakage** caused by primary carrier tender rejections.
3. **Distribution Center yard detention bottlenecks** (>2.0-hour free-time threshold) and lane-level cost leakage.

## 2. Data Cleaning & EDI 210 Governance Audit
- **Raw Feed:** 25,094 rows × 23 columns (`data/enterprise_tms_freight_audit_raw.csv`)
- **Cleaning Rules Applied:** Removed **94** duplicate EDI 210 transmissions, quarantined **36** negative linehaul billing errors and **19** impossible `cube_util_pct > 100%` outliers, excluded **591** cancelled loads, imputed **142** missing `carrier_scac` codes as `'UNMAPPED_SCAC'`, and imputed **78** missing `dc_dwell_hours` with the median (**2.6 hrs**).
- **Clean Dataset:** **24,354** delivered loads (`data/enterprise_tms_freight_audit_clean.csv`).

## 3. Key Findings
- **Spot Market Penalty:** Spot loads cost **$3.276/mile** (+33.7% vs. Contract RFP at **$2.450/mile**) with a **58.07% OTIF** (vs. **84.60%** on Contract RFP).
- **Q4 Capacity Crunch:** Spot leakage spiked to **20.04%** of Collect loads in Q4 2025 (vs. **12.09%** non-Q4), driving **$548,117.75** in excess spot linehaul premiums.
- **DC Detention Crisis:** **$2,595,865.00** (6.63% of spend) was lost to accessorials, led by **`DC_West_Phoenix`** (**$852,507.50**, **84.72%** detention frequency, **3.21-hr** avg dwell).
- **Lane Leakage Concentration:** Top 5 lanes—led by `West_WA->DC_West_Phoenix` (**$704,837.86**)—account for **$2.87M** in combined excess linehaul and accessorial spend.

## 4. Visual Summary
![Tender Economics](charts/tms_adv_01_tender_economics.png)
![Spot Leakage](charts/tms_adv_02_spot_leakage.png)
![DC Detention](charts/tms_adv_03_dc_detention.png)
