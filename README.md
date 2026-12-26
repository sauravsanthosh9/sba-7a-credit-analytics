# SBA 7(a) Fintech Credit & Origination Analytics (FY2020–FY2026)

> **Executive Summary:** End-to-end credit risk and pipeline audit of **403,644 SBA 7(a) FOIA loan records** under **2026 SOP 50 10 8.1** and **SOP 50 57 4** rules. While overall credit loss remains within policy (**1.72% ECOR-36**, **26.8 bps NRDLR**), post-approval cancellations (**13.85% PFR**) breach the **8.0%** ceiling—representing **\$731K–\$1.17M/year** in avoidable underwriting waste (on 5,000 approvals/year at \$2,500–\$4,000/file).

🔗 **[View Executive Deck (PDF)](docs/sba_7a_executive_deck.pdf)** · **[Open Power BI File (.pbix)](dashboard/SBA_Credit_Analysis.pbix)** · **[Live Dashboard](YOUR_LIVE_POWERBI_OR_PORTFOLIO_URL)**

---

## 1. Headline Portfolio KPIs

| KPI | Definition | Portfolio Result | Target Benchmark | Status |
| :--- | :--- | :---: | :---: | :---: |
| **ECOR-36 %** | 36-Month Seasoned Early Charge-Off Rate | **1.72%** | ≤ 2.5% overall (≤ 4.0% ≤\$150K) | Within Target *(10 NAICS sectors breach)* |
| **NRDLR (bps)** | Net Retained Dollar Loss Rate | **26.8 bps** | ≤ 75.0 bps (0.75%) | Within Target *(Express ≤\$150K breaches)* |
| **PFR %** | Post-Approval Pipeline Fall-Through Rate | **13.85%** | ≤ 8.0% | **Breach** *(18.86% peak in FY2025)* |

---

## 2. Visual Diagnostics & Business Recommendations

### 1. Credit Risk (`ECOR-36 %`) — Tighten Pre-Funding DSCR Underwriting
![Top 10 NAICS Industries Breach 2.5% ECOR-36](dashboard/Top_10_NAICS_Industries_Breach_two_Point_five_percent_ECOR_36_Tighten_Pre_Funding_Underwriting.png)
* **Finding:** All top 10 NAICS sectors (25+ seasoned loans) exceed the **2.5%** floor, led by **Solar Electric Power Generation (13.64%)**, **Men's & Boys' Clothing Wholesalers (12.82%)**, and **Electronic Shopping (11.02%)**.
* **Action:** Enforce **SOP 50 10 8.1** pre-funding checks (**1.10x DSCR** general; **1.25x** acquisitions) verified against **2 months of bank statements**, and pause auto-delegated approvals in breaching NAICS codes.

### 2. Capital Loss (`NRDLR bps`) — Reprice Express Spreads or Shift to 85% Standard 7(a)
![Small-Ticket & Express Loans Breach 75 bps NRDLR](dashboard/Small_Ticket_and_Express_Loans_Breach_75_bps_NRDLR.png)
* **Finding:** Loans **>\$350K** stay safely under **75 bps**, while **≤\$150K** and **\$150K–\$350K** surge—peaking at **387.5 bps** (Community Advantage Int'l Trade), **264.4 bps** (Export Express), and **241.5 bps** (SBA Express ≤\$150K).
* **Action:** Because **SBA Express** covers only **50%** of losses vs. **85%** on Standard 7(a) ≤\$150K (**300 bps vs. 90 bps** retained loss at a 6.0% gross default rate), reprice `InitialInterestRate` spreads, require collateral, or route eligible deals into Standard 7(a).

### 3. Origination Velocity (`PFR %`) — Deploy 15/30-Day Closing SLAs
![Cancellations Breach 8.0% PFR as Funding Lag Doubles](dashboard/Cancellations_Breach_8_percent_PFR_as_Funding_Lag_Doubles.png)
* **Finding:** Cancellations improved to **10.11%** in FY2023 (**13.0** median days-to-fund) before jumping to **18.86%** (**14,124** cancelled loans) in FY2025 as funding lag climbed to **23.0 days**.
* **Action:** Mandate pre-closing checklists, upfront lien/title clearance, and automated **15-day / 30-day closing SLA alerts**—freeing **\$731K–\$1.17M/year** at the portfolio level (up to **\$1.36M–\$2.17M/year** at FY2025's peak rate).

---

## 3. Data-Quality Audit & Scope Limitations

Raw SBA FOIA extracts contain structural traps that distort default rates from an **18.3% understatement** to a **4.22× false inflation** if left uncleaned. This pipeline enforces:
* **Status Standardization:** Strips embedded spaces (e.g., `'P I F'` → `'PIF'`) and separates lifecycle `COMMIT` rows from funded/cancelled cohorts.
* **Denominator Integrity:** Retains `EXEMPT` loans in seasoned funded denominators rather than dropping active non-defaulted loans.
* **Missing-Not-at-Random (MNAR) Handling:** Preserves blank `BusinessAge` flags rather than imputing or dropping records.
* **Known Limitations:** Outcome-level FOIA data lacks monthly **SBA Form 1502** servicing feeds (`EXEMPT` blends current and delinquent loans), `GrossApproval` reflects day-one principal rather than amortized balance, declined applications are excluded, and `JobsSupported` is unverified.

---

## 4. Repository Structure

```text
├── dashboard/              # Power BI workbook (.pbix) & exported chart PNGs
├── docs/                   # Exported PDF executive deck, Problem Brief & audit notes
├── python/                 # Data ingestion, hygiene & MNAR validation scripts
├── sql/                    # PostgreSQL schema & KPI mart queries (ECOR-36, NRDLR, PFR)
└── README.md               # Executive summary & recruiter-ready overview