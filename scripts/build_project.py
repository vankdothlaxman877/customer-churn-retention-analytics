"""
Project 2: Customer Churn and Retention Analytics Dashboard
Builds a normalized 4-table relational SQLite database (customers, orders,
user_journey_events, support_tickets), executes RFM & funnel drop-off SQL
queries, and exports CSVs + dashboard JSON/JS.
"""

import csv
import json
import os
import random
import sqlite3
from datetime import date, timedelta

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(BASE_DIR, "data")
EXPORTS_DIR = os.path.join(BASE_DIR, "exports")
DB_PATH = os.path.join(DATA_DIR, "churn_retention.db")
DASHBOARD_DATA = os.path.join(BASE_DIR, "dashboard", "dashboard_data.json")

SQL_FILES = [
    os.path.join(BASE_DIR, "sql", "01_schema_and_joins.sql"),
    os.path.join(BASE_DIR, "sql", "02_rfm_segmentation.sql"),
    os.path.join(BASE_DIR, "sql", "03_funnel_dropoff_and_retention.sql"),
]

CHANNELS = ["Organic Search", "Paid Social", "Referral", "Email Campaign"]
TIERS = ["Tier 1", "Tier 2", "Tier 3"]
PLANS = ["Free", "Plus", "Pro"]
PAYMENTS = ["UPI", "Credit Card", "Debit Card", "NetBanking", "COD"]
ISSUES = ["Delivery Delay", "Payment Failed", "Refund Request", "Product Defect", "App Bug"]
FUNNEL_STAGES = [
    (1, "1 - App / Site Visit"),
    (2, "2 - Product Viewed"),
    (3, "3 - Added to Cart"),
    (4, "4 - Checkout Started"),
    (5, "5 - Payment Completed"),
    (6, "6 - Repeat Purchase (30d)"),
]


def ensure_dirs():
    for d in [DATA_DIR, EXPORTS_DIR, os.path.dirname(DASHBOARD_DATA)]:
        os.makedirs(d, exist_ok=True)


def generate_relational_data(num_customers=5000):
    rng = random.Random(108)
    end_dt = date(2025, 12, 31)
    start_orders_dt = date(2025, 1, 1)

    customers = []
    orders = []
    events = []
    tickets = []

    order_seq = 1
    event_seq = 1
    ticket_seq = 1
    session_seq = 1

    # Assign latent customer archetypes so RFM + churn drivers are realistic
    archetypes = ["champion", "loyal", "developing", "at_risk", "one_timer", "never_bought"]
    arch_weights = [0.14, 0.20, 0.20, 0.16, 0.22, 0.08]

    for cid_num in range(1, num_customers + 1):
        cid = f"CUST-{cid_num:05d}"
        signup = date(2024, 1, 1) + timedelta(days=rng.randint(0, 620))
        if signup > date(2025, 10, 15):
            signup = date(2025, 10, 15)
        channel = rng.choices(CHANNELS, weights=[0.36, 0.28, 0.20, 0.16])[0]
        tier = rng.choices(TIERS, weights=[0.44, 0.35, 0.21])[0]
        arch = rng.choices(archetypes, weights=arch_weights)[0]

        if arch in ("champion", "loyal"):
            plan = rng.choices(PLANS, weights=[0.20, 0.45, 0.35])[0]
        elif arch in ("at_risk", "developing"):
            plan = rng.choices(PLANS, weights=[0.48, 0.37, 0.15])[0]
        else:
            plan = rng.choices(PLANS, weights=[0.72, 0.22, 0.06])[0]

        customers.append([cid, f"Customer {cid_num:05d}", signup.isoformat(), channel, tier, plan])

        # Determine order count & last order window
        if arch == "champion":
            n_orders = rng.randint(7, 14)
            last_gap = rng.randint(1, 25)
            aov_base = rng.uniform(2200, 4800)
        elif arch == "loyal":
            n_orders = rng.randint(4, 8)
            last_gap = rng.randint(10, 55)
            aov_base = rng.uniform(1400, 3200)
        elif arch == "developing":
            n_orders = rng.randint(2, 4)
            last_gap = rng.randint(15, 85)
            aov_base = rng.uniform(900, 2400)
        elif arch == "at_risk":
            n_orders = rng.randint(3, 6)
            last_gap = rng.randint(95, 210)
            aov_base = rng.uniform(1300, 3000)
        elif arch == "one_timer":
            n_orders = 1
            last_gap = rng.randint(60, 310)
            aov_base = rng.uniform(650, 1900)
        else:
            n_orders = 0
            last_gap = 365
            aov_base = 0

        if n_orders > 0:
            last_dt = end_dt - timedelta(days=last_gap)
            first_allowed = max(start_orders_dt, signup)
            span_days = max(10, (last_dt - first_allowed).days)

            order_dates = []
            if n_orders == 1:
                order_dates = [last_dt]
            else:
                order_dates = [last_dt]
                for _ in range(n_orders - 1):
                    d = first_allowed + timedelta(days=rng.randint(0, span_days))
                    order_dates.append(d)
                order_dates.sort()

            for idx_o, od in enumerate(order_dates):
                oid = f"ORD-{order_seq:06d}"
                order_seq += 1
                status = "Cancelled" if (rng.random() < 0.06 and idx_o < len(order_dates) - 1) else "Completed"
                val = round(max(249.0, rng.gauss(aov_base, aov_base * 0.25)), 2)
                pay = rng.choices(PAYMENTS, weights=[0.44, 0.22, 0.14, 0.08, 0.12])[0]
                disc = round(val * rng.choice([0.0, 0.05, 0.10, 0.15]), 2)
                orders.append([oid, cid, od.isoformat(), status, val, pay, disc])

        # Support tickets: slow SLA (>48h) strongly correlates with at_risk/one_timer churn
        has_ticket_prob = 0.58 if arch in ("at_risk", "one_timer") else 0.24
        if rng.random() < has_ticket_prob:
            n_t = 1 if rng.random() < 0.78 else 2
            for _ in range(n_t):
                tid = f"TKT-{ticket_seq:05d}"
                ticket_seq += 1
                td = start_orders_dt + timedelta(days=rng.randint(15, 340))
                issue = rng.choice(ISSUES)
                if arch in ("at_risk", "one_timer") and rng.random() < 0.65:
                    res_hrs = round(rng.uniform(49, 120), 1)
                    csat = rng.choices([1, 2, 3], weights=[0.42, 0.40, 0.18])[0]
                else:
                    res_hrs = round(rng.uniform(4, 36), 1)
                    csat = rng.choices([3, 4, 5], weights=[0.20, 0.45, 0.35])[0]
                tickets.append([tid, cid, td.isoformat(), issue, res_hrs, csat])

    # Generate 20,000 User Journey Funnel Sessions across customers
    for _ in range(20000):
        sid = f"SES-{session_seq:06d}"
        session_seq += 1
        cust = rng.choice(customers)
        cid = cust[0]
        ev_dt = (start_orders_dt + timedelta(days=rng.randint(0, 364))).isoformat()
        device = rng.choices(["Mobile App", "Mobile Web", "Desktop Web"], weights=[0.48, 0.30, 0.22])[0]

        # Funnel survival probabilities (Mobile Web has higher checkout/payment drop-off)
        p_view = 0.75
        p_cart = 0.52
        p_checkout = 0.54 if device == "Mobile Web" else 0.62
        p_pay = 0.71 if device == "Mobile Web" else 0.83
        p_repeat = 0.42

        probs = [1.0, p_view, p_cart, p_checkout, p_pay, p_repeat]
        for (stage_ord, stage_name), p in zip(FUNNEL_STAGES, probs):
            if stage_ord == 1 or rng.random() < p:
                events.append([f"EVT-{event_seq:07d}", cid, sid, ev_dt, stage_ord, stage_name, device])
                event_seq += 1
            else:
                break

    def write_csv(filename, header, data):
        path = os.path.join(DATA_DIR, filename)
        with open(path, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(header)
            w.writerows(data)

    write_csv("customers.csv", ["customer_id", "full_name", "signup_date", "acquisition_channel", "city_tier", "subscription_plan"], customers)
    write_csv("orders.csv", ["order_id", "customer_id", "order_date", "order_status", "order_value", "payment_method", "discount_used"], orders)
    write_csv("user_journey_events.csv", ["event_id", "customer_id", "session_id", "event_date", "stage_order", "funnel_stage", "device_type"], events)
    write_csv("support_tickets.csv", ["ticket_id", "customer_id", "created_date", "issue_category", "resolution_hours", "csat_score"], tickets)

    return customers, orders, events, tickets


def run_sql_pipeline(customers, orders, events, tickets):
    if os.path.exists(DB_PATH):
        os.remove(DB_PATH)

    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()

    with open(SQL_FILES[0], "r", encoding="utf-8") as f:
        cur.executescript(f.read())

    cur.executemany("INSERT INTO customers VALUES (?,?,?,?,?,?)", customers)
    cur.executemany("INSERT INTO orders VALUES (?,?,?,?,?,?,?)", orders)
    cur.executemany("INSERT INTO user_journey_events VALUES (?,?,?,?,?,?,?)", events)
    cur.executemany("INSERT INTO support_tickets VALUES (?,?,?,?,?,?)", tickets)
    conn.commit()

    def exec_query_file(path):
        with open(path, "r", encoding="utf-8") as f:
            txt = f.read()
        out = []
        for s in [x.strip() for x in txt.split(";") if x.strip()]:
            cur.execute(s)
            cols = [d[0] for d in cur.description]
            out.append([dict(zip(cols, r)) for r in cur.fetchall()])
        return out

    q2 = exec_query_file(SQL_FILES[1])
    q3 = exec_query_file(SQL_FILES[2])

    exports = {
        "rfm_segments.csv": q2[1],
        "churn_by_plan_tier.csv": q2[2],
        "funnel_dropoff_overall.csv": q3[0],
        "funnel_dropoff_by_device.csv": q3[1],
        "support_sla_churn.csv": q3[2],
        "purchase_cohort_retention.csv": q3[3],
    }
    for fname, rows_list in exports.items():
        if not rows_list:
            continue
        with open(os.path.join(EXPORTS_DIR, fname), "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(rows_list[0].keys()))
            w.writeheader()
            w.writerows(rows_list)

    payload = {
        "counts": {
            "customers": len(customers),
            "orders": len(orders),
            "journey_events": len(events),
            "support_tickets": len(tickets),
        },
        "kpis": q2[0][0],
        "rfm_segments": q2[1],
        "plan_tier_churn": q2[2],
        "funnel_overall": q3[0],
        "funnel_by_device": q3[1],
        "support_sla": q3[2],
        "purchase_cohorts": q3[3],
    }
    with open(DASHBOARD_DATA, "w", encoding="utf-8") as f:
        json.dump(payload, f, indent=2)
    with open(os.path.join(os.path.dirname(DASHBOARD_DATA), "dashboard_data.js"), "w", encoding="utf-8") as f:
        f.write("window.DASHBOARD_DATA = " + json.dumps(payload, indent=2) + ";\n")

    conn.close()
    return payload


if __name__ == "__main__":
    ensure_dirs()
    c, o, e, t = generate_relational_data()
    res = run_sql_pipeline(c, o, e, t)
    print("Counts:", json.dumps(res["counts"]))
    print("KPIs:", json.dumps(res["kpis"]))
    print("RFM Segments:")
    for r in res["rfm_segments"]:
        print(f"  {r['rfm_segment']}: customers={r['customer_count']}, rev_share={r['revenue_share_pct']}%, churn={r['churn_rate_pct']}%")
    print("Funnel Drop-off:")
    for f in res["funnel_overall"]:
        print(f"  {f['funnel_stage']}: sessions={f['sessions']}, dropoff={f['step_dropoff_pct']}%")
    print("Support SLA Churn:")
    for s in res["support_sla"]:
        print(f"  {s['support_experience']}: churn={s['churn_rate_pct']}%, csat={s['avg_csat']}")
