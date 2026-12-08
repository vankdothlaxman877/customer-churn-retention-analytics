-- ============================================================================
-- Project 2: Customer Churn and Retention Analytics Dashboard
-- File: 03_funnel_dropoff_and_retention.sql
-- Purpose: Map user journey funnel drop-offs across 6 stages and isolate
--          operational drivers of churn (support SLA, repeat-order gap).
-- ============================================================================

-- 1. User Journey Funnel & Stage-to-Stage Drop-Off
WITH stage_counts AS (
    SELECT
        stage_order,
        funnel_stage,
        COUNT(DISTINCT session_id) AS sessions,
        COUNT(DISTINCT customer_id) AS unique_users
    FROM user_journey_events
    GROUP BY stage_order, funnel_stage
),
with_prev AS (
    SELECT
        stage_order,
        funnel_stage,
        sessions,
        unique_users,
        LAG(sessions) OVER (ORDER BY stage_order) AS prev_stage_sessions,
        FIRST_VALUE(sessions) OVER (ORDER BY stage_order) AS top_funnel_sessions
    FROM stage_counts
)
SELECT
    stage_order,
    funnel_stage,
    sessions,
    unique_users,
    ROUND(sessions * 100.0 / top_funnel_sessions, 2) AS pct_of_visits,
    COALESCE(ROUND(sessions * 100.0 / prev_stage_sessions, 2), 100.0) AS step_conversion_pct,
    COALESCE(ROUND((prev_stage_sessions - sessions) * 100.0 / prev_stage_sessions, 2), 0.0) AS step_dropoff_pct
FROM with_prev
ORDER BY stage_order;

-- 2. Funnel Drop-Off Breakdown by Device Type (Web vs Mobile App)
WITH dev_stages AS (
    SELECT
        device_type,
        stage_order,
        funnel_stage,
        COUNT(DISTINCT session_id) AS sessions
    FROM user_journey_events
    GROUP BY device_type, stage_order, funnel_stage
),
dev_lag AS (
    SELECT
        device_type,
        stage_order,
        funnel_stage,
        sessions,
        LAG(sessions) OVER (PARTITION BY device_type ORDER BY stage_order) AS prev_sessions
    FROM dev_stages
)
SELECT
    device_type,
    stage_order,
    funnel_stage,
    sessions,
    COALESCE(ROUND((prev_sessions - sessions) * 100.0 / prev_sessions, 2), 0.0) AS step_dropoff_pct
FROM dev_lag
ORDER BY device_type, stage_order;

-- 3. Churn Drivers: Support Ticket SLA Impact & First-to-Second Order Gap
SELECT
    CASE
        WHEN total_tickets = 0 THEN 'No Support Tickets'
        WHEN avg_resolution_hours <= 24 THEN 'Fast SLA (<= 24h)'
        WHEN avg_resolution_hours <= 48 THEN 'Moderate SLA (25-48h)'
        ELSE 'Slow SLA (> 48h)'
    END AS support_experience,
    COUNT(*) AS customers,
    SUM(is_churned) AS churned_customers,
    ROUND(SUM(is_churned) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(AVG(avg_csat), 2) AS avg_csat
FROM vw_customer_360
GROUP BY support_experience
ORDER BY churn_rate_pct DESC;

-- 4. One-Time Buyers vs. Repeat Buyers Retention Profile
SELECT
    CASE
        WHEN frequency = 0 THEN '0 Orders (Never Converted)'
        WHEN frequency = 1 THEN '1 Order (Single Buyer)'
        WHEN frequency BETWEEN 2 AND 4 THEN '2-4 Orders (Developing)'
        ELSE '5+ Orders (Habitual)'
    END AS purchase_cohort,
    COUNT(*) AS customers,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS customer_pct,
    ROUND(SUM(is_churned) * 100.0 / COUNT(*), 2) AS churn_rate_pct,
    ROUND(AVG(monetary_total), 2) AS avg_ltv
FROM vw_customer_360
GROUP BY purchase_cohort
ORDER BY avg_ltv DESC;
