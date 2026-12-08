-- ============================================================================
-- Project 2: Customer Churn and Retention Analytics Dashboard
-- File: 02_rfm_segmentation.sql
-- Purpose: Group customers by Purchase Recency, Frequency, and Monetary/Order
--          Value using CTEs and NTILE(5) window functions.
-- ============================================================================

-- 1. Executive Retention & Churn KPIs
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN frequency > 0 THEN 1 ELSE 0 END) AS active_buyers_ever,
    SUM(is_churned) AS churned_customers,
    ROUND(SUM(is_churned) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND((COUNT(*) - SUM(is_churned)) * 100.0 / COUNT(*), 2) AS retention_rate_pct,
    ROUND(SUM(monetary_total), 2) AS total_revenue,
    ROUND(AVG(NULLIF(avg_order_value, 0)), 2) AS overall_aov,
    ROUND(SUM(CASE WHEN is_churned = 1 THEN monetary_total ELSE 0 END), 2) AS churned_historical_revenue
FROM vw_customer_360;

-- 2. RFM Scoring & Customer Segmentation Summary
WITH rfm_base AS (
    SELECT
        customer_id,
        acquisition_channel,
        city_tier,
        subscription_plan,
        recency_days,
        frequency,
        monetary_total,
        avg_order_value,
        is_churned
    FROM vw_customer_360
    WHERE frequency > 0
),
rfm_scores AS (
    SELECT
        *,
        -- Lower recency_days = better score (5 is most recent)
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary_total ASC) AS m_score
    FROM rfm_base
),
rfm_labeled AS (
    SELECT
        *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN f_score >= 4 AND r_score >= 3 THEN 'Loyal Customers'
            WHEN r_score >= 4 AND f_score BETWEEN 2 AND 3 THEN 'Potential Loyalists'
            WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk (High Value)'
            WHEN r_score = 3 AND f_score <= 2 THEN 'Need Attention'
            ELSE 'Hibernating / Churned'
        END AS rfm_segment
    FROM rfm_scores
)
SELECT
    rfm_segment,
    COUNT(*) AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS customer_share_pct,
    ROUND(AVG(recency_days), 1) AS avg_recency_days,
    ROUND(AVG(frequency), 2) AS avg_frequency,
    ROUND(AVG(avg_order_value), 2) AS avg_order_value,
    ROUND(SUM(monetary_total), 2) AS segment_revenue,
    ROUND(SUM(monetary_total) * 100.0 / SUM(SUM(monetary_total)) OVER (), 2) AS revenue_share_pct,
    ROUND(SUM(is_churned) * 100.0 / COUNT(*), 2) AS churn_rate_pct
FROM rfm_labeled
GROUP BY rfm_segment
ORDER BY segment_revenue DESC;

-- 3. Churn Rate by Subscription Plan & City Tier
SELECT
    subscription_plan,
    city_tier,
    COUNT(*) AS customers,
    SUM(is_churned) AS churned_customers,
    ROUND(SUM(is_churned) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(AVG(avg_order_value), 2) AS avg_order_value
FROM vw_customer_360
GROUP BY subscription_plan, city_tier
ORDER BY churn_rate_pct DESC;
