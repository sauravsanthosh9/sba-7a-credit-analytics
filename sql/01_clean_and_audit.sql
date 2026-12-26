--Raw Cleaning, Quarantine Log, & Audit Table

-- 1. Cleaned raw layer with Tasks 2.2, 2.3, and 2.4 flags
DROP TABLE IF EXISTS clean_sba_7a;

CREATE TABLE clean_sba_7a AS
WITH base AS (
    SELECT
        *,
        -- 1.1 Standardise LoanStatus & Program whitespace
        REPLACE(TRIM("LoanStatus"), ' ', '') AS clean_status,
        REPLACE(TRIM("Program"), ' ', '') AS clean_program,

        -- Task 2.3: Recode MNAR BusinessAge blanks / Unanswered
        CASE
            WHEN NULLIF(TRIM("BusinessAge"), '') IS NULL
              OR UPPER(TRIM("BusinessAge")) = 'UNANSWERED'
            THEN 'Missing / Unreported'
            ELSE TRIM("BusinessAge")
        END AS clean_business_age,

        -- 1.2 Cast numeric fields needed for Task 2.4 checks
        NULLIF(TRIM("GrossApproval"), '')::NUMERIC(15, 2) AS gross_approval_num,
        NULLIF(TRIM("InitialInterestRate"), '')::NUMERIC(6, 3) AS interest_rate_num,
        NULLIF(TRIM("TermInMonths"), '')::NUMERIC::INT AS term_months_num,

        -- 1.3 Composite audit hash for exact duplicate flagging
        MD5(
            COALESCE(TRIM("BorrName"), '') || '|' ||
            COALESCE(TRIM("BankName"), '') || '|' ||
            COALESCE(TRIM("ApprovalDate"), '') || '|' ||
            COALESCE(TRIM("GrossApproval"), '') || '|' ||
            COALESCE(TRIM("TermInMonths"), '')
        ) AS composite_audit_hash
    FROM raw_sba_7a
)
SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY composite_audit_hash ORDER BY "ApprovalDate") AS dup_seq,
    (gross_approval_num IS NULL OR gross_approval_num <= 0) AS flag_invalid_approval,
    (interest_rate_num IS NOT NULL AND (interest_rate_num < 0.5 OR interest_rate_num > 30.0)) AS flag_outlier_rate,
    (term_months_num IS NOT NULL AND term_months_num > 360) AS flag_outlier_term
FROM base;

-- 2. Quarantine impossible/out-of-bounds values to an exception log
DROP TABLE IF EXISTS dq_sba_7a_exceptions;

CREATE TABLE dq_sba_7a_exceptions AS
SELECT *
FROM clean_sba_7a
WHERE flag_invalid_approval
   OR flag_outlier_rate
   OR flag_outlier_term;

-- 3. Persist Data-Quality Audit summary table
DROP TABLE IF EXISTS dq_sba_7a_audit;

CREATE TABLE dq_sba_7a_audit AS
SELECT
    COUNT(*) AS total_raw_rows,
    COUNT(*) FILTER (WHERE clean_status = 'PIF') AS normalized_pif_rows,
    COUNT(*) FILTER (WHERE clean_business_age = 'Missing / Unreported') AS mnar_business_age_rows,
    COUNT(*) FILTER (WHERE dup_seq > 1) AS composite_hash_duplicates,
    COUNT(*) FILTER (WHERE flag_invalid_approval) AS excluded_invalid_approval_rows,
    COUNT(*) FILTER (WHERE flag_outlier_rate) AS quarantined_outlier_rate_rows,
    COUNT(*) FILTER (WHERE flag_outlier_term) AS quarantined_outlier_term_rows
FROM clean_sba_7a;

-- 4. View audit counts
SELECT * FROM dq_sba_7a_audit;