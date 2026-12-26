# 1-Page Problem Brief: SBA 7(a) Credit & Origination Analytics

- **Target Industry:** Fintech — Small Business Credit, Underwriting & Origination Analytics (SBA 7(a) Lending)
- **Target Stakeholders:** Chief Credit Officer, VP of Lending Operations, and Portfolio Risk Committee
- **Core Mandate:** Stem early-life underwriting failures triggering federal guaranty denials, reprice unhedged small-ticket credit risk, and eliminate post-approval origination funnel burn under 2026 SBA rules (**SOP 50 10 8.1** and **SOP 50 57 4**).

---

## Business Problems, Actionable KPIs & Portfolio Results

| # | Business Problem | Actionable KPI | Target Benchmark | Portfolio Result | Decision Lever |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **1** | **Delegated Underwriting Failures:** 95.0% of FY2025 approvals used delegated authority, shifting early-default guaranty denial risk onto lenders. | **ECOR-36 %** (36-Month Seasoned Early Charge-Off Rate) | ≤ 2.5% overall (≤ 4.0% ≤ \$150K) | **1.72%** *(Top 10 NAICS breach up to 13.64%)* | Enforce **SOP 50 10 8.1** DSCR checks (1.10x–1.25x) via 2 months of bank statements; pause auto-delegation in breaching NAICS codes. |
| **2** | **Unhedged Small-Ticket & Express Loss:** Count-based rates mask that Express carries a 50% guaranty vs. 85% on Standard 7(a) ≤ \$150K. | **NRDLR (bps)** (Net Retained Dollar Loss Rate) | ≤ 75.0 bps (0.75%) | **26.8 bps** *(Express ≤ \$150K hits 241.5 bps)* | Reprice `InitialInterestRate` spreads, require collateral (`CollateralInd = 'Y'`), or shift eligible deals to 85% Standard 7(a). |
| **3** | **Post-Approval Pipeline Burn:** Cancelled approvals (`CANCLD`) forfeit \$2,500–\$4,000/file in underwriting labor as funding lag climbs. | **PFR %** & **Median Days-to-Fund** | PFR ≤ 8.0% / ≤ 14 days | **13.85%** *(18.86% / 23.0 days in FY2025)* | Deploy pre-closing checklists, upfront lien/title clearance, and automated **15/30-day closing SLA alerts** (\$731K–\$1.17M/yr savings at 5,000 approvals/yr). |

---

## Dataset Specification
- **Source:** U.S. Small Business Administration (SBA) 7(a) FOIA Loan-Level Data (`FOIA_7a_FY2020_Present_asof_260930.csv`)
- **Portal:** https://data.sba.gov/dataset/7a-504-foia
- **Scope:** **403,644 rows** (42 columns) covering FY2020–FY2026 approvals through September 30, 2026.