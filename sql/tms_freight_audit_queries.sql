-- ============================================================================
-- ENTERPRISE TMS FREIGHT AUDIT, SPOT LEAKAGE & DC DETENTION ANALYTICS
-- Dialect: PostgreSQL | Table: project_data (24,354 cleaned delivered loads)
-- ============================================================================

-- QUERY 1: Monthly Spend, Spot Market Leakage %, MoM Variance (LAG), & Running Total
WITH monthly_kpi AS (
    SELECT
        DATE_TRUNC('month', ship_date)::DATE AS month_start,
        COUNT(*) AS delivered_loads,
        ROUND(SUM(total_billed_usd) / 1000000.0, 2) AS total_spend_m,
        ROUND(
            SUM(CASE WHEN tender_type = 'Spot_Market' THEN 1 ELSE 0 END) * 100.0 /
            NULLIF(SUM(CASE WHEN freight_term = 'Collect' THEN 1 ELSE 0 END), 0),
            2
        ) AS spot_leakage_pct
    FROM project_data
    GROUP BY 1
)
SELECT
    month_start,
    delivered_loads,
    total_spend_m,
    spot_leakage_pct,
    ROUND(total_spend_m - LAG(total_spend_m) OVER (ORDER BY month_start), 2) AS spend_mom_delta_m,
    ROUND(SUM(total_spend_m) OVER (ORDER BY month_start), 2) AS cumulative_spend_m
FROM monthly_kpi
ORDER BY month_start;

/* EXECUTED OUTPUT (Sample First 3 & Final 3 Months):
---------------------------------------------------------------------------------------
month_start  delivered_loads  total_spend_m  spot_leakage_pct  spend_mom_delta_m  cum_m
 2025-01-01             1436           2.35             13.47               NULL   2.35
 2025-02-01             1260           2.12             11.49              -0.23   4.47
 2025-03-01             1451           2.40             12.68               0.28   6.87
 ...
 2026-04-01             1294           1.99             10.94              -0.16  34.96
 2026-05-01             1349           2.13             11.96               0.14  37.09
 2026-06-01             1345           2.06             13.21              -0.07  39.15
---------------------------------------------------------------------------------------
*/

-- QUERY 2: Freight Term & Tender Type Unit Economics
SELECT
    freight_term,
    tender_type,
    COUNT(*) AS loads,
    ROUND(SUM(total_billed_usd) / 1000000.0, 2) AS total_spend_m,
    ROUND(SUM(total_billed_usd) / SUM(distance_miles), 3) AS all_in_cpm_usd,
    ROUND(SUM(billed_linehaul_usd - contract_linehaul_usd), 2) AS rate_variance_usd,
    ROUND(SUM(accessorial_usd) * 100.0 / SUM(total_billed_usd), 2) AS accessorial_share_pct,
    ROUND(AVG(otif_flag) * 100.0, 2) AS otif_pct
FROM project_data
GROUP BY freight_term, tender_type
ORDER BY all_in_cpm_usd ASC;

/* EXECUTED OUTPUT:
--------------------------------------------------------------------------------------------------------
freight_term    tender_type  loads  total_spend_m  all_in_cpm_usd  rate_variance_usd  acc_pct  otif_pct
     Collect   Contract_RFP  11317          16.15           2.450         -527360.32     3.96     84.60
     Prepaid Vendor_Prepaid  11277          19.67           3.009         2153199.96     8.39     71.76
     Collect    Spot_Market   1760           3.34           3.276          548117.75     9.17     58.07
--------------------------------------------------------------------------------------------------------
*/

-- QUERY 3: Distribution Center Detention & Accessorial Bottleneck Audit
WITH dc_audit AS (
    SELECT
        dest_dc,
        COUNT(*) AS inbound_loads,
        ROUND(AVG(dc_dwell_hours), 2) AS avg_dwell_hrs,
        ROUND(SUM(CASE WHEN dc_dwell_hours > 2.0 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS detention_freq_pct,
        ROUND(SUM(accessorial_usd), 2) AS total_accessorial_usd,
        ROUND(AVG(otif_flag) * 100.0, 2) AS otif_pct
    FROM project_data
    GROUP BY dest_dc
)
SELECT
    dest_dc,
    inbound_loads,
    avg_dwell_hrs,
    detention_freq_pct,
    total_accessorial_usd,
    otif_pct,
    CASE
        WHEN avg_dwell_hrs >= 3.0 THEN 'Critical Detention Bottleneck'
        WHEN avg_dwell_hrs >= 2.3 THEN 'Elevated Dwell'
        ELSE 'Optimal Yard Flow'
    END AS yard_status,
    RANK() OVER (ORDER BY total_accessorial_usd DESC) AS cost_rank
FROM dc_audit
ORDER BY cost_rank;

/* EXECUTED OUTPUT:
-----------------------------------------------------------------------------------------------------------
         dest_dc  inbound_loads  avg_dwell_hrs  detention_pct  total_accessorial_usd  otif_pct  cost_rank
 DC_West_Phoenix           6412           3.21          84.72              852507.50     76.84          1
 DC_South_Dallas           7308           2.45          60.00              714979.50     76.41          2
DC_East_Columbus           6046           2.46          60.47              582823.50     76.43          3
DC_North_Toronto           4588           2.46          60.33              445554.50     77.51          4
-----------------------------------------------------------------------------------------------------------
*/

-- QUERY 4: Top 5 Highest Cost-Leakage Lanes for Network Optimization
WITH lane_perf AS (
    SELECT
        lane_id,
        COUNT(*) AS loads,
        ROUND(AVG(cube_util_pct), 1) AS avg_cube_util_pct,
        ROUND(SUM(total_billed_usd) / SUM(distance_miles), 3) AS all_in_cpm_usd,
        ROUND(SUM(billed_linehaul_usd - contract_linehaul_usd), 2) AS excess_linehaul_usd,
        ROUND(SUM(accessorial_usd), 2) AS accessorial_usd
    FROM project_data
    GROUP BY lane_id
),
ranked AS (
    SELECT
        *,
        ROUND(excess_linehaul_usd + accessorial_usd, 2) AS total_leakage_usd,
        RANK() OVER (ORDER BY (excess_linehaul_usd + accessorial_usd) DESC) AS leakage_rank
    FROM lane_perf
)
SELECT leakage_rank, lane_id, loads, avg_cube_util_pct, all_in_cpm_usd, excess_linehaul_usd, accessorial_usd, total_leakage_usd
FROM ranked
WHERE leakage_rank <= 5
ORDER BY leakage_rank;

/* EXECUTED OUTPUT:
--------------------------------------------------------------------------------------------------------------------
rank                      lane_id  loads  cube_pct  all_in_cpm  excess_linehaul  accessorial_usd  total_leakage_usd
   1     West_WA->DC_West_Phoenix   2007      78.4       2.679        438175.36        266662.50          704837.86
   2     West_CA->DC_West_Phoenix   2984      78.6       2.952        181644.46        394420.00          576064.46
   3  Midwest_IL->DC_South_Dallas   2451      78.5       2.679        333688.88        240453.50          574142.38
   4 Midwest_IL->DC_East_Columbus   3659      78.5       2.857        209411.98        354615.00          564026.98
   5    South_TX->DC_South_Dallas   3392      77.9       2.988        123994.74        331884.00          455878.74
--------------------------------------------------------------------------------------------------------------------
*/
