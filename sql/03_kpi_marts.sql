-- Phase 3 (Tasks 3.2 - 3.5): KPI Marts & Data Quality Assertions

-- Task 3.2: mart_kpi_ecor36 (36-Month Seasoned Early Charge-Off Rate)
-- Target Benchmark: <= 2.5% overall; <= 4.0% on loans <= $150K
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS mart_kpi_ecor36;

CREATE TABLE mart_kpi_ecor36 AS
WITH seasoned_cohort AS (
    SELECT
        approval_fy,
        COALESCE(processing_method, 'Unknown') AS processing_method,
        CASE
            WHEN gross_approval <= 150000 THEN '<= $150K'
            WHEN gross_approval <= 350000 THEN '$150K - $350K'
            WHEN gross_approval <= 1000000 THEN '$350K - $1M'
            ELSE '> $1M'
        END AS loan_size_band,
        COALESCE(naics_code, 'Unknown') AS naics_code,
        COALESCE(naics_description, 'Unknown') AS naics_description,
        COALESCE(collateral_ind, 'Unknown') AS collateral_ind,
        COALESCE(revolver_status, 'Unknown') AS revolver_status,
        COALESCE(fixed_or_variable_ind, 'Unknown') AS fixed_or_variable_ind,
        CASE
            WHEN clean_status = 'CHGOFF'
             AND charge_off_date IS NOT NULL
             AND (charge_off_date - first_disbursement_date) BETWEEN 0 AND 1095
            THEN 1 ELSE 0
        END AS is_early_chgoff_36
    FROM stg_sba_loans
    WHERE clean_status IN ('EXEMPT', 'PIF', 'CHGOFF')
      AND gross_approval > 0
      AND first_disbursement_date IS NOT NULL
      AND first_disbursement_date <= (as_of_date - INTERVAL '1095 days')::DATE
)
SELECT
    approval_fy,
    processing_method,
    loan_size_band,
    naics_code,
    naics_description,
    collateral_ind,
    revolver_status,
    fixed_or_variable_ind,
    COUNT(*) AS seasoned_loan_count,
    SUM(is_early_chgoff_36) AS early_chgoff_36_count,
    -- Suppress rates for small subgroups (< 25 loans)
    CASE
        WHEN COUNT(*) >= 25
        THEN ROUND(SUM(is_early_chgoff_36) * 100.0 / COUNT(*), 2)
        ELSE NULL
    END AS ecor_36_pct
FROM seasoned_cohort
GROUP BY 1, 2, 3, 4, 5, 6, 7, 8;

-- -----------------------------------------------------------------------------
-- Task 3.3: mart_kpi_nrdlr (Net Retained Dollar Loss Rate)
-- Target Benchmark: <= 0.75% (75 bps) of seasoned funded dollars
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS mart_kpi_nrdlr;

CREATE TABLE mart_kpi_nrdlr AS
WITH seasoned_dollars AS (
    SELECT
        approval_fy,
        COALESCE(processing_method, 'Unknown') AS processing_method,
        CASE
            WHEN gross_approval <= 150000 THEN '<= $150K'
            WHEN gross_approval <= 350000 THEN '$150K - $350K'
            WHEN gross_approval <= 1000000 THEN '$350K - $1M'
            ELSE '> $1M'
        END AS loan_size_band,
        COALESCE(naics_code, 'Unknown') AS naics_code,
        COALESCE(collateral_ind, 'Unknown') AS collateral_ind,
        COALESCE(revolver_status, 'Unknown') AS revolver_status,
        COALESCE(fixed_or_variable_ind, 'Unknown') AS fixed_or_variable_ind,
        gross_approval,
        CASE
            WHEN clean_status = 'CHGOFF'
            THEN gross_charge_off_amount * (1.0 - COALESCE(sba_guaranteed_approval / NULLIF(gross_approval, 0), 0))
            ELSE 0
        END AS lender_retained_loss
    FROM stg_sba_loans
    WHERE clean_status IN ('EXEMPT', 'PIF', 'CHGOFF')
      AND gross_approval > 0
      AND first_disbursement_date IS NOT NULL
      AND first_disbursement_date <= (as_of_date - INTERVAL '1095 days')::DATE
)
SELECT
    approval_fy,
    processing_method,
    loan_size_band,
    naics_code,
    collateral_ind,
    revolver_status,
    fixed_or_variable_ind,
    COUNT(*) AS seasoned_loan_count,
    ROUND(SUM(gross_approval), 2) AS seasoned_funded_dollars,
    ROUND(SUM(lender_retained_loss), 2) AS lender_retained_loss_dollars,
    CASE
        WHEN COUNT(*) >= 25
        THEN ROUND(SUM(lender_retained_loss) * 100.0 / NULLIF(SUM(gross_approval), 0), 2)
        ELSE NULL
    END AS nrdlr_pct,
    CASE
        WHEN COUNT(*) >= 25
        THEN ROUND(SUM(lender_retained_loss) * 10000.0 / NULLIF(SUM(gross_approval), 0), 1)
        ELSE NULL
    END AS nrdlr_bps
FROM seasoned_dollars
GROUP BY 1, 2, 3, 4, 5, 6, 7;

-- -----------------------------------------------------------------------------
-- Task 3.4: mart_kpi_pfr (Post-Approval Fall-Through & Closing Velocity)
-- Target Benchmark: PFR <= 8.0%; Median <= 14 days (P90 <= 45 days)
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS mart_kpi_pfr;

CREATE TABLE mart_kpi_pfr AS
WITH finalized_approvals AS (
    SELECT
        approval_fy,
        COALESCE(processing_method, 'Unknown') AS processing_method,
        CASE
            WHEN gross_approval <= 150000 THEN '<= $150K'
            WHEN gross_approval <= 350000 THEN '$150K - $350K'
            WHEN gross_approval <= 1000000 THEN '$350K - $1M'
            ELSE '> $1M'
        END AS loan_size_band,
        lender_group_key,
        clean_status,
        days_to_fund
    FROM stg_sba_loans
    -- Strictly exclude pending COMMIT rows from the PFR denominator
    WHERE clean_status IN ('CANCLD', 'EXEMPT', 'PIF', 'CHGOFF')
)
SELECT
    approval_fy,
    processing_method,
    loan_size_band,
    lender_group_key,
    COUNT(*) AS finalized_approval_count,
    COUNT(*) FILTER (WHERE clean_status = 'CANCLD') AS cancelled_count,
    CASE
        WHEN COUNT(*) >= 25
        THEN ROUND(COUNT(*) FILTER (WHERE clean_status = 'CANCLD') * 100.0 / COUNT(*), 2)
        ELSE NULL
    END AS pfr_pct,
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY days_to_fund)::NUMERIC, 1) AS median_days_to_fund,
    ROUND(PERCENTILE_CONT(0.90) WITHIN GROUP (ORDER BY days_to_fund)::NUMERIC, 1) AS p90_days_to_fund
FROM finalized_approvals
GROUP BY 1, 2, 3, 4;

-- -----------------------------------------------------------------------------
-- Task 3.5: Portfolio Headline Summary & Automated Quality Assertions
-- -----------------------------------------------------------------------------
-- 1) Quality Assertions (all counts must be 0)
SELECT
    (SELECT COUNT(*) FROM stg_sba_loans WHERE gross_approval <= 0 OR gross_approval IS NULL) AS err_invalid_gross_approval,
    (SELECT COUNT(*) FROM stg_sba_loans WHERE gross_charge_off_amount < 0) AS err_negative_charge_off,
    (SELECT COUNT(*) FROM mart_kpi_ecor36 WHERE ecor_36_pct IS NOT NULL AND seasoned_loan_count < 25) AS err_unsuppressed_ecor36,
    (SELECT COUNT(*) FROM mart_kpi_nrdlr WHERE nrdlr_pct IS NOT NULL AND seasoned_loan_count < 25) AS err_unsuppressed_nrdlr,
    (SELECT COUNT(*) FROM mart_kpi_pfr WHERE pfr_pct IS NOT NULL AND finalized_approval_count < 25) AS err_unsuppressed_pfr;

-- 2) Headline Portfolio KPIs (for quick validation)
SELECT
    (SELECT ROUND(SUM(early_chgoff_36_count) * 100.0 / SUM(seasoned_loan_count), 2) FROM mart_kpi_ecor36) AS headline_ecor36_pct,
    (SELECT ROUND(SUM(lender_retained_loss_dollars) * 10000.0 / SUM(seasoned_funded_dollars), 1) FROM mart_kpi_nrdlr) AS headline_nrdlr_bps,
    (SELECT ROUND(SUM(cancelled_count) * 100.0 / SUM(finalized_approval_count), 2) FROM mart_kpi_pfr) AS headline_pfr_pct;