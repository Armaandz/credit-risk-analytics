# DAX measures

These are the measures I use in the Power BI report. The report in `dashboard/` is the
source of truth: if you change a measure there, change it here too.

`IncomeRatioGroup`, `IncomeRatioSort`, `ReviewFlag` and `RatioMismatchFlag` come from SQL
(`sql/03_features.sql`). Import them as they are. Do not rebuild them in DAX.

After importing, select `IncomeRatioGroup` and use Column tools, Sort by column,
`IncomeRatioSort`. Then hide `IncomeRatioSort`.

```
Total Loans = COUNTROWS(credit_risk)

Total Defaults = SUM(credit_risk[loan_status])

Default Rate = DIVIDE([Total Defaults], [Total Loans], 0)

Avg Loan Amount = AVERAGE(credit_risk[loan_amnt])
```

A calculated column for chart legends:

```
LoanStatusLabel = IF(credit_risk[loan_status] = 1, "Default", "Paid")
```

Show a rate only when the group has enough loans (30 or more):

```
Default Rate (30+ loans) =
IF([Total Loans] >= 30, [Default Rate], BLANK())
```

Review rule results, for the summary page:

```
Review Share of Loans =
DIVIDE(
    CALCULATE([Total Loans], credit_risk[ReviewFlag] = "Review"),
    [Total Loans]
)

Defaults Caught by Review Rule =
DIVIDE(
    CALCULATE([Total Defaults], credit_risk[ReviewFlag] = "Review"),
    [Total Defaults]
)
```

On all 32,416 loans these should show 24.4% and 70.7%.

## Measures added while building the dashboard

```
Loans (Standard) =
CALCULATE([Total Loans], credit_risk[ReviewFlag] = "Standard")

Default Rate (Standard loans) =
DIVIDE(
    CALCULATE([Total Defaults], credit_risk[ReviewFlag] = "Standard"),
    [Loans (Standard)]
)
```

Standard loans are 24,509 and should show 8.5% (the rate among loans the rule leaves alone).

The high-risk segment cards use the same pattern, with a filter on
`loan_intent` in ("DEBTCONSOLIDATION", "MEDICAL") and `loan_grade` in D to G.
They should show 1,681 loans, 92.2% default rate, 21.9% of defaults (Q20).

## Removed from the first version

- **Default Rate Target (13.09%).** It was the average of grade A and B loans. Any
  portfolio with a grade C to G loan sits above it, so the gauge always showed "bad".
- **Highest Risk Intent.** The card had no clear basis. Purpose is compared inside a grade
  instead (Q13 and Q14).
