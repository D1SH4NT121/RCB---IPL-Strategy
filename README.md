# RCB — IPL Strategy & Mega Auction Data Playbook

A data-driven cricket analytics and squad-building strategy project diagnosing why **Royal Challengers Bangalore (RCB)** fell short of an IPL trophy across the **2013–2016** seasons and translating ball-by-ball SQL findings into an actionable **Mega Auction Playbook**.

> **"Stars win matches; balance wins trophies."**

---

## Repository Contents

| File | Description |
| :--- | :--- |
| [`rcb_ipl_template_Answered.sql`](rcb_ipl_template_Answered.sql) | Reproducible **MySQL 8.0+** analytical script containing **15 Objective queries (`O1`–`O15`)** and **11 Subjective analytical suites (`S1`–`S11`)** built with CTEs, window functions (`RANK`, `LAG`, `ROW_NUMBER`), and `information_schema` checks. |
| [`RCB_IPL_Task_Sheet_Answered.docx`](RCB_IPL_Task_Sheet_Answered.docx) | Full written analysis report documenting every question, SQL query, verified output table, row count, and strategic takeaway. |
| [`RCB - IPL Strategy_Answered.pptx`](RCB%20-%20IPL%20Strategy_Answered.pptx) | **15-slide executive presentation** (*"From Runner-Up to Champions: A Data Playbook"*) designed for senior franchise management with KPI breakdowns, phase diagnostics, and a Retain / Buy / Avoid auction roadmap. |

---

## Dataset Scope & Analytical Conventions

All SQL queries target the `ipl` **MySQL 8.0+** relational database (20 tables). Data profiling (`S10`) establishes the following scope and cleaning rules:

- **Season Coverage:** Match-level records span **2013–2016** (`Season_Id` 6–9): **255 matches** (`76` in 2013, `60` in 2014, `59` in 2015, `60` in 2016).
- **Table Scale:** `60,223` deliveries (`Ball_by_Ball`), `2,943` dismissal rows (`Wicket_Taken`), `3,110` extras rows (`Extra_Runs`), `469` players (`Player`), and `5,610` match appearances (`Player_Match`).
- **Franchise & Home Venue IDs:** RCB is `Team_Id = 2`; home venue **M Chinnaswamy Stadium** is `Venue_Id = 1`.
- **Metric Definitions:**
  - **Batsman runs:** `Ball_by_Ball.Runs_Scored` (excludes extras; `1,584` `NULL` entries handled cleanly via `SUM`).
  - **Balls faced:** Excludes wides (`Extra_Type_Id = 2`).
  - **Bowler-credited wickets:** Excludes `Kind_Out` `3` (run out), `5` (retired hurt), and `9` (obstructing the field).
  - **No-result matches:** `2` matches with `Match_Winner IS NULL` are excluded from win-percentage calculations.

---

## Key Analytical Findings

### 1. Season Performance & Win-Rate Ceiling
RCB never crossed a 60% win rate during 2013–2016, experiencing a sharp dip in 2014:
- **2013:** `56.25%` (9 wins in 16 matches; 2,460 bat runs + 141 extras = 2,601 total)
- **2014:** `35.71%` (5 wins in 14 matches — collapse year)
- **2015:** `50.00%`
- **2016:** `56.25%` (+669 runs surge, yet bowling wicket totals remained flat)

### 2. Severe Top-Three Batting Concentration
RCB's scoring relied heavily on three stars — **V Kohli** (`2,472` runs), **AB de Villiers** (`1,968` runs), and **CH Gayle** (`1,634` runs) — alongside high boundary reliance (**63.5%** of RCB runs from 4s and 6s):
- **Top-3 share of RCB team runs:** `70.4%` (2013), `56.7%` (2014), `68.9%` (2015), and `71.8%` (2016).
- **Consistency vs. Volatility:** **V Kohli** (`39.87` runs/match) and **AB de Villiers** (`34.53` runs/match, `167.92` SR) paired volume with stability, whereas **CH Gayle** showed wide seasonal swings (`196–720` runs/season).

### 3. Phase-Level & Bowling Strike Gaps
- **Powerplay Vulnerability (Overs 1–6):** Net runs stood at `+23` (2013), `-92` (2014), `-4` (2015), and `+10` (2016), with powerplay wickets limited to `20–28` per season.
- **Death-Over Volatility (Overs 16–20):** Death-over wickets fell from `39` (2013) to `19` (2014).
- **Bowling Style Productivity:** Pace/medium-pace bowlers accounted for **1,802 of 2,654** credited wickets (**68%**). Per bowler, **Left-arm fast** (`30.33` wickets/bowler) and **Left-arm fast-medium** (`23.29` wickets/bowler) yielded the highest wicket returns, followed by **Legbreak googly** (`19.50`).

### 4. Home Advantage, Venue Fit & Toss Strategy
- **Chinnaswamy Effect:** RCB won **55.17%** (`16/29` decided) at M Chinnaswamy Stadium vs. **45.45%** (`15/33`) away. At home, RCB averaged `163.2` runs/match vs. `144.5` away (`66.7%` runs from boundaries, `474` sixes at the venue), while runs conceded stayed flat (`145.0` home vs. `146.1` away).
- **Away Weak Spots:** Struggled at **Wankhede** (`1–3`), **Uppal** (`1–3`), **Chepauk** (`0–2`), and **PCA Stadium, Mohali** (`0–2`).
- **Toss Impact:** Across `253` decided matches, toss winners won **50.6%** overall — but choosing to **field first** yielded a **55.6%** win rate (`85/153`) vs. **43.0%** (`43/100`) when batting first, driving a steady shift toward chasing (`31` field-first choices in 2013 -> `49` in 2016).

---

## Mega Auction Strategy & Recommendations

| Priority | Action | Target Profile / Players | Strategic Rationale |
| :---: | :--- | :--- | :--- |
| **Core** | **Retain** | **V Kohli**, **AB de Villiers** | Proven high-volume anchors and elite scoring rate (`167.92` SR for de Villiers). |
| **Core** | **Manage / Selective Use** | **CH Gayle** | Age (`37`) and high seasonal variance (`196–720` runs) warrant workload/matchup management. |
| **1** | **Buy Multi-Dimensional All-Rounders** | Filter: `>= 300` runs & `>= 15` wickets (e.g., **SR Watson**, **RA Jadeja**, **MC Henriques**) | Reduces top-3 batting dependency and stabilizes middle and death overs. |
| **2** | **Buy Chinnaswamy Wicket-Takers** | High wickets/match pacers & wrist-spinners (e.g., **CJ Jordan** `1.67`, **R Rampaul** `1.60`, alongside **YS Chahal** `1.50`) | Controls opposition scoring in powerplay and death overs on flat, short-boundary surfaces. |
| **3** | **Buy High-SR Finishers & Consistent Top-Order** | Finishers with `SR > 160` + low-variance batters (e.g., **DA Warner**, **RG Sharma**) | Lowers season-to-season batting variance and closes tight chases. |

---

## SQL Coverage (`rcb_ipl_template_Answered.sql`)

<details>
<summary><strong>Objective Questions (O1–O15)</strong></summary>

- **O1:** Inspect column metadata and data types of `Ball_by_Ball` via `information_schema.COLUMNS` (`11` columns).
- **O2:** Total RCB runs in 1st available season (`2013`): `2,460` bat runs + `141` extras = `2,601`.
- **O3:** Players aged over `25` in the `2014` season (`90` of `152` active players).
- **O4:** Total RCB wins in `2013` (`9` matches).
- **O5:** Top 10 batsmen by strike rate across the last 4 seasons (min `100` balls faced).
- **O6:** Career runs per match for all batsmen (`259` rows).
- **O7:** Career wickets per match for all credited bowlers (`174` rows).
- **O8:** Two-way players exceeding overall mean batting and bowling averages (`20` qualifying all-rounders).
- **O9:** Materialize `rcb_record` table summarizing RCB wins and losses across `18` venues.
- **O10:** Impact of bowling style on total wickets and wickets per bowler (`13` styles).
- **O11:** Year-over-year RCB performance status (`Better` / `Worse` / `Mixed`) using `LAG()` on runs and wickets.
- **O12:** Additional strategic KPIs (seasonal win %, boundary run share, top 5 RCB run-scorers).
- **O13:** Venue-wise bowler average wickets and within-venue ranking via `RANK() OVER (PARTITION BY Venue_Id ...)`.
- **O14:** Multi-season batting consistency (`AVG`, `MIN`, `MAX`, `STDDEV_POP` across all 4 seasons).
- **O15:** Venue-specific batting strike rates (min `60` balls faced at venue).

</details>

<details>
<summary><strong>Subjective Analytical Suites (S1–S11)</strong></summary>

- **S1:** Toss decision impact on match outcomes overall, by decision, by venue, and by season.
- **S2:** Best-fit batter (`>= 200` balls) and bowler (`>= 200` legal balls) shortlists.
- **S3:** Unified player evaluation scorecard (age, matches, runs, strike rate, boundary %, wickets, MoM awards).
- **S4:** All-rounder versatility identification (`>= 300` runs and `>= 15` wickets).
- **S5:** Player presence impact on RCB win percentage (`win_pct_with` vs. `win_pct_without`) and MoM distribution.
- **S6:** Mega auction targets — high-performing non-RCB batters (`>= 200` balls).
- **S7:** High-scoring venue drivers (runs/innings, boundary %, sixes) and top 10 highest-scoring matches.
- **S8:** Home-ground advantage analysis at M Chinnaswamy Stadium (`Venue_Id = 1`) and top Chinnaswamy wicket-takers.
- **S9:** Phase-by-phase breakdown (Powerplay `1–6`, Middle `7–15`, Death `16–20`) and top-3 batting dependency (`ROW_NUMBER()`).
- **S10:** End-to-end data profiling framework (row counts, season coverage, null audits).
- **S11:** Schema-aware data standardization query (`Team_Name` replacement for `Delhi_Capitals` -> `Delhi_Daredevils`).

</details>

---

## How to Run the SQL Script

1. Ensure **MySQL 8.0+** is installed (required for CTEs and window functions).
2. Load the `ipl` schema and dataset into your MySQL instance.
3. Open and execute [`rcb_ipl_template_Answered.sql`](rcb_ipl_template_Answered.sql) in MySQL Workbench or the MySQL CLI:
   ```sql
   SOURCE rcb_ipl_template_Answered.sql;
   ```
   > **Note:** `O9` creates/replaces the `rcb_record` table, and `S11` executes an `UPDATE Team` standardization statement (with `SQL_SAFE_UPDATES` toggled cleanly around it).

---

## Author

**Dishant Mohapatra** — [GitHub (@D1SH4NT121)](https://github.com/D1SH4NT121)
