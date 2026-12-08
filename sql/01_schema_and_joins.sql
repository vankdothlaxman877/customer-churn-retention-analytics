-- ============================================================================
-- Project 2: Customer Churn and Retention Analytics Dashboard
-- File: 01_schema_and_joins.sql
-- Purpose: Normalized relational schema (customers, orders, user_journey_events,
--          support_tickets) and Customer 360 analytical view.
-- ============================================================================

DROP VIEW IF EXISTS vw_customer_360;
DROP TABLE IF EXISTS support_tickets;
DROP TABLE IF EXISTS user_journey_events;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id          TEXT PRIMARY KEY,
    full_name            TEXT NOT NULL,
    signup_date          TEXT NOT NULL,
    acquisition_channel  TEXT NOT NULL,
    city_tier            TEXT NOT NULL,
    subscription_plan    TEXT NOT NULL
);

CREATE TABLE orders (
    order_id        TEXT PRIMARY KEY,
    customer_id     TEXT NOT NULL,
    order_date      TEXT NOT NULL,
    order_status    TEXT NOT NULL,
    order_value     REAL NOT NULL,
    payment_method  TEXT NOT NULL,
    discount_used   REAL NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE user_journey_events (
    event_id         TEXT PRIMARY KEY,
    customer_id      TEXT NOT NULL,
    session_id       TEXT NOT NULL,
    event_date       TEXT NOT NULL,
    stage_order      INTEGER NOT NULL,
    funnel_stage     TEXT NOT NULL,
    device_type      TEXT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE support_tickets (
    ticket_id         TEXT PRIMARY KEY,
    customer_id       TEXT NOT NULL,
    created_date      TEXT NOT NULL,
    issue_category    TEXT NOT NULL,
    resolution_hours  REAL NOT NULL,
    csat_score        INTEGER NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- Customer 360 joined view combining orders and support history
-- Reference analysis snapshot date: 2025-12-31
CREATE VIEW vw_customer_360 AS
WITH order_agg AS (
    SELECT
        customer_id,
        COUNT(CASE WHEN order_status = 'Completed' THEN 1 END) AS completed_orders,
        COUNT(CASE WHEN order_status = 'Cancelled' THEN 1 END) AS cancelled_orders,
        MAX(CASE WHEN order_status = 'Completed' THEN order_date END) AS last_order_date,
        MIN(CASE WHEN order_status = 'Completed' THEN order_date END) AS first_order_date,
        COALESCE(SUM(CASE WHEN order_status = 'Completed' THEN order_value ELSE 0 END), 0) AS total_spend,
        COALESCE(AVG(CASE WHEN order_status = 'Completed' THEN order_value END), 0) AS avg_order_value
    FROM orders
    GROUP BY customer_id
),
ticket_agg AS (
    SELECT
        customer_id,
        COUNT(*) AS total_tickets,
        ROUND(AVG(resolution_hours), 1) AS avg_resolution_hours,
        ROUND(AVG(csat_score), 2) AS avg_csat
    FROM support_tickets
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    c.signup_date,
    c.acquisition_channel,
    c.city_tier,
    c.subscription_plan,
    COALESCE(o.completed_orders, 0) AS frequency,
    COALESCE(o.cancelled_orders, 0) AS cancelled_orders,
    o.first_order_date,
    o.last_order_date,
    CAST(COALESCE(JULIANDAY('2025-12-31') - JULIANDAY(o.last_order_date), 365) AS INTEGER) AS recency_days,
    ROUND(COALESCE(o.total_spend, 0), 2) AS monetary_total,
    ROUND(COALESCE(o.avg_order_value, 0), 2) AS avg_order_value,
    CASE
        WHEN o.last_order_date IS NULL THEN 1
        WHEN (JULIANDAY('2025-12-31') - JULIANDAY(o.last_order_date)) > 90 THEN 1
        ELSE 0
    END AS is_churned,
    COALESCE(t.total_tickets, 0) AS total_tickets,
    COALESCE(t.avg_resolution_hours, 0) AS avg_resolution_hours,
    t.avg_csat
FROM customers c
LEFT JOIN order_agg o ON c.customer_id = o.customer_id
LEFT JOIN ticket_agg t ON c.customer_id = t.customer_id;
