## Objective

This project focuses on:

- Defining clear business KPIs
- Tracking those KPIs over time
- Interpreting trends and variability in plain English
- No predictive modeling is performed.

## - Dataset

UCI Online Retail II Dataset

## Key columns used:

- Customer ID
- Invoice
- InvoiceDate
- TotalAmount
- Country
- KPIs Defined

## KPIs were defined and tracked over time:

- Monthly Revenue
- Month-over-Month (MoM) Revenue Change
- Monthly Active Customers
- Return vs One-Time Customers
- Weekly Revenue
- Revenue Volatility (Rolling Standard Deviation)
- Churn Risk Indicator

## Visualisations Created

- Monthly Revenue Trend
- Bar chart for MoM % change
- Monthly Active Customers
- Proportion of Return and One Time Customers
- Churn Risk of Customers
- Weekly Revenue
- Rolling Standard Deviation in Revenue

## Key Observations

- Revenue shows clear temporal variation rather than steady growth.
- Customer activity fluctuates across months, impacting total revenue.
- A large proportion of customers are one-time buyers.
- Revenue volatility varies over time, indicating periods of instability.
- Weekly trends reveal short-term fluctuations not visible at monthly level.

## Limitations

- Churn risk is rule-based and not predictive.
- Refunds and returns are not explicitly modelled.
- No external factors (marketing, seasonality drivers) are available.
- Dashboard is static and notebook-based (not a production BI tool).