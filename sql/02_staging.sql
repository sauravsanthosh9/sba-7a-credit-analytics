-- Phase 3 (Task 3.1): Staging Layer (stg_sba_loans)

DROP TABLE IF EXISTS stg_sba_loans;

CREATE TABLE stg_sba_loans AS
WITH dates_and_keys AS (
    SELECT
        -- Standardized statuses & MNAR BusinessAge from Phase 2
        clean_status,
        clean_program,
        clean_business_age,
        dup_seq,

        -- Clean dates
        "AsOfDate"::DATE AS as_of_date,
        "ApprovalDate"::DATE AS approval_date,
        NULLIF(TRIM("ApprovalFY"), '')::NUMERIC::INT AS approval_fy,
        NULLIF(TRIM("FirstDisbursementDate"), '')::DATE AS first_disbursement_date,
        NULLIF(TRIM("ChargeOffDate"), '')::DATE AS charge_off_date,

        -- Clean financials
        gross_approval_num AS gross_approval,
        NULLIF(TRIM("SBAGuaranteedApproval"), '')::NUMERIC(15, 2) AS sba_guaranteed_approval,
        COALESCE(NULLIF(TRIM("GrossChargeOffAmount"), '')::NUMERIC(15, 2), 0) AS gross_charge_off_amount,
        interest_rate_num AS initial_interest_rate,
        term_months_num AS term_in_months,

        -- Hierarchical lender key: FDIC -> NCUA -> normalized BankName
        COALESCE(
            NULLIF(TRIM("BankFDICNumber"), ''),
            NULLIF(TRIM("BankNCUANumber"), ''),
            UPPER(TRIM("BankName"))
        ) AS lender_group_key,
        UPPER(NULLIF(TRIM("BankName"), '')) AS bank_name,

        -- Risk-driver & slicing columns
        UPPER(NULLIF(TRIM("FranchiseName"), '')) AS franchise_name,
        NULLIF(TRIM("FixedorVariableInterestInd"), '') AS fixed_or_variable_ind,
        NULLIF(TRIM("ProcessingMethod"), '') AS processing_method,
        NULLIF(TRIM("NaicsCode"), '') AS naics_code,
        NULLIF(TRIM("NaicsDescription"), '') AS naics_description,
        NULLIF(TRIM("CollateralInd"), '') AS collateral_ind,
        NULLIF(TRIM("RevolverStatus"), '') AS revolver_status,
        NULLIF(TRIM("SoldSecMrktInd"), '') AS sold_sec_mrkt_ind
    FROM clean_sba_7a
    WHERE NOT flag_invalid_approval
      AND NOT flag_outlier_rate
      AND NOT flag_outlier_term
)
SELECT
    *,
    -- Bounded Days-to-Fund (strictly 0 to 730 days)
    CASE
        WHEN first_disbursement_date IS NOT NULL
         AND approval_date IS NOT NULL
         AND (first_disbursement_date - approval_date) BETWEEN 0 AND 730
        THEN (first_disbursement_date - approval_date)
        ELSE NULL
    END AS days_to_fund
FROM dates_and_keys;

-- Verify row count, bounded velocity rows, and distinct lenders
SELECT
    COUNT(*) AS stg_row_count,
    COUNT(days_to_fund) AS valid_days_to_fund_rows,
    COUNT(DISTINCT lender_group_key) AS distinct_lenders
FROM stg_sba_loans;
