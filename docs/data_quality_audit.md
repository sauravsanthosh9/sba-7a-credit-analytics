# Data-Quality Audit & Cleaning Protocol

## 1. Why Naive Cleaning Fails (Up to 4.22× Distortion)
Raw SBA 7(a) FOIA extracts penalize standard beginner cleaning habits, creating errors ranging from an **18.3% understatement** to a **4.22× (+322%) false inflation** in headline charge-off rates:
- **Embedded Whitespace (`'P I F'` vs. `'PIF'`):** 17.6% of rows contain internal spaces in `LoanStatus`. Matching `'PIF'` without stripping spaces drops ~68K paid-in-full loans and artificially inflates default rates.
- **Opaque Active Loans (`EXEMPT`):** 62.3% of rows are `EXEMPT` with null outcome dates. Dropping null-date rows removes active non-defaulted loans and falsely inflates apparent defaults **4.22×**.
- **Unclosed Lifecycle Rows (`CANCLD` & `COMMIT`):** Leaving never-funded cancellations or pending commitments in credit denominators understates default rates by **18.3%**.

---

## 2. Mandatory Column-by-Column Cleaning Rules

| Raw Column(s) | Documented Defect / Edge Case | Mandatory SQL / Python Rule |
| :--- | :--- | :--- |
| `LoanStatus`, `Program` | Embedded spaces (`'P I F'`, `' 7A'`); `EXEMPT` null outcome dates; `COMMIT` pending rows. | Normalize with `REPLACE(TRIM(LoanStatus), ' ', '')`. Keep `EXEMPT` in funded denominators; exclude `CANCLD` from credit KPIs and `COMMIT` from both credit and PFR denominators. |
| `ApprovalDate`, `FirstDisbursementDate`, `ChargeOffDate` | Unclosed null disbursement dates; rare negative or >730-day lags; right-censoring on recent vintages. | Bound Days-to-Fund to `0 <= days <= 730`. Require `FirstDisbursementDate <= AsOfDate - 1,095 days` for **ECOR-36**; slice by `ApprovalFY` to isolate CARES Act Section 1112 relief. |
| `GrossApproval`, `InitialInterestRate`, `TermInMonths` | Zero-dollar/malformed rows; rates outside 0.5%–30%; `TermInMonths` overwritten on charge-off/modification. | Drop `GrossApproval <= 0`; quarantine rates outside `[0.5, 30.0]`, `TermInMonths > 360`, or `SBAGuaranteedApproval > GrossApproval`. Never use `TermInMonths` as default duration. |
| `BusinessAge`, `NaicsCode`, `FranchiseName` | 8.4%–16.4% blank/`Unanswered` `BusinessAge` rows are **MNAR** (4.85% 5-year charge-off rate); mixed casing in `FranchiseName`. | Recode blank/`Unanswered` `BusinessAge` as `'Missing / Unreported'`—never delete rows. Uppercase `FranchiseName`; suppress subgroup rates with `<25` seasoned loans. |
| `BankFDICNumber`, `BankName`, `LocationID` | No unique loan primary key; 391 exact duplicates (June 2026 snapshot); spelling drift and 19 inactive FDIC charters. | Group lenders hierarchically (`BankFDICNumber` → `BankNCUANumber` → standardized `BankName`). Build a composite audit hash for duplicate sensitivity testing. |
| `RevolverStatus`, `FixedorVariableInterestInd` | ~80% carry variable (`V`) rates; revolving lines do not amortize on term schedules. | Segment `V` vs. `F` by `ApprovalFY` and separate revolving lines from term loans before loss-severity diagnostics. |

---

## 3. Structural Dataset Limitations (Upfront Disclosures)
- **Outcome-Level Data Only (No Monthly Servicing Feed):** `EXEMPT` blends healthy current loans with 30/60/90-day delinquencies and loans in liquidation. CECL/IFRS 9 staging and early-delinquency roll rates require pairing this schema with internal monthly **SBA Form 1502** servicing files.
- **Day-One Principal Only:** `GrossApproval` reflects day-one approved principal rather than current amortized balance.
- **Missing Declined Applications:** Declined applications are excluded from the FOIA extract, preventing application-to-approval pull-through calculations.
- **Entity Naming & Unverified Fields:** `BorrName` often reflects a legal holding entity rather than an operating storefront, and `JobsSupported` is unverified self-reported data excluded from underwriting models.