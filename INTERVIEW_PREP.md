# Interview Prep Cheat Sheet — Project 2 (Customer Churn & Retention)

**Author:** Vankdoth Laxman

## 1. 60-Second Project Pitch
> "I built a Customer Churn and Retention Analytics project backed by a **4-table relational SQL database** (`customers`, `orders`, `user_journey_events`, `support_tickets`) covering **5,000 customers**, **21,330 orders**, and **20,000 user sessions**.
>
> Using SQL CTEs and `NTILE(5)` window functions, I segmented customers by **Recency, Frequency, and Monetary/Order Value (RFM)**, and used `LAG()` across a 6-stage funnel to pinpoint drop-offs. Three major findings stood out: first, **675 `At Risk (High Value)` customers** accounted for **12.68% of revenue** (`₹66.6L`) with 96% churn. Second, **Mobile Web** had a **45.7% checkout drop-off** and **28.2% payment failure drop-off**, nearly double the Mobile App's payment drop-off (16.8%). Third, customers waiting **>48 hours** on support tickets churned at **94.0%**, and single-order buyers churned at **86.8%**—so I proposed a Day-60 win-back trigger, Mobile Web UPI streamlining, a 2nd-order incentive within 14 days, and a `<24h` support SLA."

---

## 2. Exact Numbers to Remember
- **Database:** 4 tables (`customers` 5,000 | `orders` 21,330 | `user_journey_events` 52,747 | `support_tickets` 2,205).
- **Churn Definition:** No completed order in **>90 days** as of `2025-12-31`.
- **Headline KPIs:** Retention **57.46%**, Churn **42.54%**, Revenue **₹5.25 Cr**, AOV **₹2,091**.
- **RFM:** `Champions` = 26.25% of buyers, **63.64% of revenue**; `At Risk (High Value)` = 675 users, **12.68% of revenue**.
- **Funnel Leaks:** Product→Cart drop-off **47.87%**, Cart→Checkout **40.13%**, Payment→30d Repeat **58.54%**.
- **Support SLA:** `>48h` → **94.04% churn** (1.88 CSAT) vs. `<=24h` → **37.37% churn** (4.14 CSAT).

---

## 3. Likely Interview Questions & Sharp Answers

**Q1: How did you calculate RFM scores in SQL?**
* Built `vw_customer_360` by `LEFT JOIN`ing `customers` with aggregated `orders` (`MAX(order_date)` for Recency via `JULIANDAY('2025-12-31') - JULIANDAY(last_order_date)`, `COUNT` for Frequency, `SUM`/`AVG` for Monetary).
* Applied `NTILE(5) OVER (ORDER BY recency_days DESC)` (so lowest recency gets score `5`), `NTILE(5) OVER (ORDER BY frequency ASC)`, and `NTILE(5) OVER (ORDER BY monetary_total ASC)`, then grouped into segments via `CASE WHEN`.

**Q2: How did you calculate stage-to-stage funnel drop-off in SQL?**
* Grouped `user_journey_events` by `stage_order` and `funnel_stage` counting `DISTINCT session_id`, then used `LAG(sessions) OVER (ORDER BY stage_order)` to compute `(prev_stage_sessions - sessions) * 100.0 / prev_stage_sessions`.

**Q3: What retention strategies did you propose and why?**
* **Target 1→2nd order transition:** Since 1-order buyers have **86.77% churn** vs. **25.87%** for 2–4 order buyers, a Day-14 second-order discount pays for itself in LTV (`₹1,290` → `₹6,020`).
* **Fix Mobile Web checkout/payment:** Cutting Mobile Web payment drop-off (`28.18%`) down toward App levels (`16.81%`) recovers immediate conversion without extra ad spend.
* **Pro vs. Free Plan:** `Pro` users churn at ~18–21% vs. ~58–64% on `Free`, supporting a free-trial/loyalty bundle upgrade campaign.
