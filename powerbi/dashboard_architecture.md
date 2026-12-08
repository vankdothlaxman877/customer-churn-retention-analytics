# Power BI Dashboard Architecture — Customer Churn & Retention

## Relational Star Schema

- **Dimension Tables:**
  - `dim_customers`: `customer_id`, `signup_date`, `acquisition_channel`, `city_tier`, `subscription_plan`, `rfm_segment`.
  - `dim_date`: Calendar date dimension linked to `fact_orders[order_date]` (`1:*`).
- **Fact Tables:**
  - `fact_orders`: Order-level transactions (`order_id`, `customer_id`, `order_date`, `order_status`, `order_value`, `payment_method`).
  - `fact_journey_events`: 6-stage funnel events (`event_id`, `session_id`, `customer_id`, `stage_order`, `funnel_stage`, `device_type`).
  - `fact_support_tickets`: Customer service interactions (`ticket_id`, `customer_id`, `issue_category`, `resolution_hours`, `csat_score`).

## Dashboard Pages (3 Views)

### Page 1: Executive Retention & Churn Overview
- **KPI Cards:** Total Customers, Retention Rate %, Churn Rate %, Overall AOV, Revenue from Churned Base.
- **Clustered Column Chart:** Churn Rate % by Subscription Plan & City Tier.
- **Donut / Bar Chart:** Purchase Cohort Breakdown (`0 Orders`, `1 Order`, `2–4 Orders`, `5+ Orders`) vs. Churn Rate %.

### Page 2: RFM Customer Segmentation
- **Treemap / Bar Chart:** Customer Count & Revenue Share by RFM Segment (`Champions`, `Loyal Customers`, `Potential Loyalists`, `At Risk (High Value)`, `Need Attention`, `Hibernating / Churned`).
- **Matrix Table:** Average Recency (Days), Average Frequency, Average Order Value, and Churn Rate % per RFM Segment.

### Page 3: User Journey Drop-Off & Retention Action Plan
- **Funnel Chart:** 6-Stage User Journey (`Visit` → `Product View` → `Add to Cart` → `Checkout` → `Payment` → `Repeat 30d`) with step-to-step Drop-Off %.
- **Bar Chart:** Churn Rate % by Support Ticket SLA (`No Tickets`, `<=24h`, `25–48h`, `>48h`).
- **Action Cards:** Targeted retention playbook mapped to the largest drop-off stages and At-Risk RFM segments.
