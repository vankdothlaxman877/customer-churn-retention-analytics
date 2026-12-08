# Power BI DAX Measures — Customer Churn & Retention Analytics

## 1. Customer & Churn KPIs

```dax
Total Customers =
DISTINCTCOUNT(dim_customers[customer_id])

Churned Customers =
CALCULATE(
    [Total Customers],
    vw_customer_360[is_churned] = 1
)

Active Customers =
[Total Customers] - [Churned Customers]

Churn Rate % =
DIVIDE([Churned Customers], [Total Customers], 0)

Retention Rate % =
1 - [Churn Rate %]
```

## 2. Revenue, Frequency & Order Value (RFM)

```dax
Total Completed Revenue =
CALCULATE(
    SUM(fact_orders[order_value]),
    fact_orders[order_status] = "Completed"
)

Completed Orders =
CALCULATE(
    COUNTROWS(fact_orders),
    fact_orders[order_status] = "Completed"
)

Average Order Value (AOV) =
DIVIDE([Total Completed Revenue], [Completed Orders], 0)

Customer Lifetime Value (CLV) =
DIVIDE([Total Completed Revenue], [Total Customers], 0)

Revenue at Risk (At-Risk & Churned) =
CALCULATE(
    SUM(vw_customer_360[monetary_total]),
    vw_customer_360[is_churned] = 1
)
```

## 3. User Journey Funnel & Support SLA Measures

```dax
Total Funnel Sessions =
DISTINCTCOUNT(fact_journey_events[session_id])

Checkout Drop-Off % =
VAR CartSessions =
    CALCULATE([Total Funnel Sessions], fact_journey_events[stage_order] = 3)
VAR CheckoutSessions =
    CALCULATE([Total Funnel Sessions], fact_journey_events[stage_order] = 4)
RETURN
DIVIDE(CartSessions - CheckoutSessions, CartSessions, 0)

Payment Failure Drop-Off % =
VAR CheckoutSessions =
    CALCULATE([Total Funnel Sessions], fact_journey_events[stage_order] = 4)
VAR PaidSessions =
    CALCULATE([Total Funnel Sessions], fact_journey_events[stage_order] = 5)
RETURN
DIVIDE(CheckoutSessions - PaidSessions, CheckoutSessions, 0)

Avg Ticket Resolution (Hours) =
AVERAGE(fact_support_tickets[resolution_hours])
```
