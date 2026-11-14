# Procurement Supplier Performance Analysis
Evaluated 5 suppliers across 5 item categories using a composite **TQCC score** (Time, Quality, Compliance, Completion) to rank vendors on reliability rather than spend alone.

**Tools:** PostgreSQL (Supabase), Tableau Public

**Data:** [Procurement KPI Analysis Dataset (Kaggle)](https://www.kaggle.com/datasets/shahriarkabir/procurement-kpi-analysis-dataset)
~775 purchase orders, Jan 2022 – Dec 2023

**Dashboard:** [View on Tableau Public](https://public.tableau.com/views/ProcurementProject1/Dashboard1?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)
![Dashboard](images/dashboard.png)

## Business Problem
Suppliers are often judged based on how much business they get. However, a high-spend suplier isn't necessarily a reliable one. This project asks: **which suppliers deliver the best combination of 
on-time delivery, quality, compliance, and order completion?**

## Key Findings
- **Spend ≠ performance.** Alpha_Inc was the lowest-spend supplier, yet it had the best quality score and ranked 3rd overall, ahead of two higher-spend suppliers.
Ranking by spend alone would have put it last.

- **Epsilon_Group ranked 1rst**(TQCC 78.63).**Delta_Logistics ranked last**(66.49), dragged down mainly by a 60.8% compliance rate.

- **Quality is a supplier train; on-time delivery is a category issue.** Each supplier's defect rate stayed nearly flat across categories, while the MRO category
had the weakest on-time rate for _every_ supplier (~40% vs. 48–54% for other categories).

- **On-time delivery is weak system-wide**(47.76% overall), which points to unrealistic lead time expectations or fulfillment issues rather than a single bad vendor.

## Supplier Scorecard
| **Rank** | **Supplier** | **Total Spend** | **Time** | **Quality** | **Compliance** | **Completion** | **TQCC** |
| --- | --- | --- | --- | --- | --- | --- | --- |
