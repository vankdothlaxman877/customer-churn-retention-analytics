# Customer Churn and Retention Analytics Dashboard

**Tools:** SQL (SQLite / Relational Joins, CTEs, `NTILE` Window Functions) · Power BI (Star Schema & DAX) · Python (Data Pipeline)

## Project Overview
A relational database and retention analytics project tracking **5,000 customers**, **21,330 orders**, **52,747 user journey funnel events** (20,000 sessions), and **2,205 support tickets**. The pipeline segments users by **Recency, Frequency, and Monetary/Order Value (RFM)**, maps funnel drop-offs across 6 stages, and quantifies churn drivers to propose targeted retention actions.

---

## Key Retention KPIs
| Metric | Value |
| :--- | :--- |
| Total Customers | **5,000** |
| Active Buyers (1+ Orders) | 4,590 |
| Overall Retention Rate | **57.46%** |
| Overall Churn Rate (>90d Inactive) | **42.54%** (2,127 customers) |
| Total Completed Revenue | **₹5.25 Crores** (`₹52,499,185`) |
| Overall Average Order Value (AOV) | **₹2,091.20** |
| Historical Revenue from Churned Base | **₹82.41 Lakhs** |

---

## Relational Schema & Repository Structure
```text
customer-churn-retention-analytics/
├── data/
│   ├── customers.csv                     # 5,000 customer profiles (channel, city tier, plan)
│   ├── orders.csv                        # 21,330 order transactions
│   ├── user_journey_events.csv           # 52,747 6-stage funnel events across 20,000 sessions
│   └── support_tickets.csv               # 2,205 support tickets with SLA hours & CSAT
├── sql/
│   ├── 01_schema_and_joins.sql           # 4-table DDL + vw_customer_360 multi-join view
│   ├── 02_rfm_segmentation.sql           # CTE + NTILE(5) RFM scoring & plan/tier churn
│   └── 03_funnel_dropoff_and_retention.sql # LAG() funnel drop-off, SLA & cohort churn
├── exports/                              # SQL output CSVs ready for Power BI import
├── powerbi/
│   ├── dax_measures.md                   # Churn, CLV, AOV & Funnel Drop-off DAX measures
│   └── dashboard_architecture.md         # Star schema & 3-page dashboard blueprint
├── dashboard/
│   ├── index.html                        # Interactive 3-page HTML dashboard preview
│   └── dashboard_data.json               # SQL-verified aggregate JSON
├── scripts/
│   └── build_project.py                  # Reproducible database & SQL execution script
└── INTERVIEW_PREP.md                     # Walkthrough & interview Q&A cheat sheet
```

---

## Key Findings

### 1. RFM Customer Segmentation (`sql/02_rfm_segmentation.sql`)
| RFM Segment | Customers | Revenue Share | Avg Recency | Avg Freq | Avg Order Value | Churn Rate |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Champions** | 1,205 | **63.64%** | 17.6 days | 8.63 | ₹3,113.89 | 0.0% |
| **At Risk (High Value)** | 675 | **12.68%** | 146.4 days | 4.51 | ₹2,213.33 | **96.0%** |
| **Hibernating / Churned** | 1,436 | 7.54% | 161.3 days | 1.71 | ₹1,452.33 | 74.44% |
| **Loyal Customers** | 294 | 7.34% | 43.9 days | 6.05 | ₹2,160.23 | 0.0% |
| **Potential Loyalists** | 568 | 6.35% | 27.5 days | 3.18 | ₹1,815.07 | 0.0% |
| **Need Attention** | 412 | 2.45% | 62.2 days | 2.14 | ₹1,458.14 | 0.0% |

* **Priority Win-Back Target:** **675 `At Risk (High Value)`** customers already averaged 4.51 orders and ₹2,213 AOV (₹66.58L revenue), making them far cheaper to reactivate than acquiring new users.

### 2. User Journey Funnel Drop-Off (`sql/03_funnel_dropoff_and_retention.sql`)
| Stage | Sessions | % of Initial Visits | Step Drop-Off % |
| :--- | :---: | :---: | :---: |
| 1 - App / Site Visit | 20,000 | 100.0% | — |
| 2 - Product Viewed | 14,979 | 74.89% | 25.11% |
| 3 - Added to Cart | 7,808 | 39.04% | **47.87%** |
| 4 - Checkout Started | 4,675 | 23.38% | **40.13%** |
| 5 - Payment Completed | 3,736 | 18.68% | 20.09% |
| 6 - Repeat Purchase (30d) | 1,549 | 7.75% | **58.54%** |

* **Mobile Web Friction:** Mobile Web checkout abandonment is **45.72%** and payment drop-off is **28.18%** (compared to **16.81%** payment drop-off on Mobile App).

### 3. Operational Churn Drivers & Proposed Retention Steps
* **Support SLA Cliff:** Customers with slow ticket resolution (**>48 hours**) had a **94.04% churn rate** and **1.88 CSAT**, versus **37.37% churn** and **4.14 CSAT** when resolved within **24 hours**.
* **One-Time Buyer Cliff:** Single-order buyers (`1 Order`) churn at **86.77%**, whereas reaching `2–4 Orders` cuts churn to **25.87%** and lifts LTV from ₹1,290 to ₹6,020.
* **Proposed Actions:**
  1. Automated Day-60 win-back offers for `At Risk (High Value)` users.
  2. One-tap UPI intent & streamlined checkout on Mobile Web.
  3. 14-day post-delivery 2nd-order incentive to convert single-order buyers into repeat buyers.
  4. Priority routing for delivery/payment support tickets to enforce a `<24h` SLA.

---

## How to Reproduce
```bash
python scripts/build_project.py
```
Open `dashboard/index.html` in any browser to view the interactive dashboard.
