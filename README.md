# Credit Risk Analytics

**Question:** a lender grades every loan from A to G. Does the size of the loan compared
with the borrower's income tell it something the grade does not?

**Answer in this data:** yes. Loans above 30% of income default at 70.4%, against 15.4%
for the rest, and this holds inside every grade from A to F. The effect is biggest in the good
grades: grade A loans default at 5.1% up to 30% of income and 60.9% above it. The
interest rate does not reflect the difference.

Tools: Excel / Power Query, SQL Server, Power BI. 32,416 loans from a public Kaggle dataset.

![Risk matrix](./dashboard/screenshots/risk_matrix_overview.png)

## What I found

| | |
|---|---|
| Overall default rate | 21.87% (7,089 of 32,416 loans) |
| Grade | The big step is between C (20.75%) and D (59.06%). D to G is 15% of loans and 42% of defaults. |
| Loan size vs income | Loans at exactly 30% of income default at 24.1%. At 31% it is 68.6%. |
| Same grade, different ratio | Grade A: 5.14% up to 30%, 60.93% above. Grade D: 54.86% and 82.63%. |
| Pricing | Within a grade, the average interest rate is nearly the same above and below 30% (grade A: 7.31% and 7.48%). |
| Loan purpose | In grade D, debt consolidation defaults at 92.81% and education at 35.21%. |
| Income | Up to 30k income defaults at 45.59%, above 100k at 9.54%. |
| Loan purpose mix | Debt consolidation and medical loans in grade D to G: 5.2% of loans, 21.9% of defaults (92.2% default rate). |
| Home ownership | Renters 31.61%, owners 7.49%. On comparable low-risk loans the gap is about 2.8 times, not 4. |

The full write-up, with the query behind each number, is in
[docs/business_insights.md](./docs/business_insights.md).

## What I would do with it

Send a loan to manual review if its grade is D or worse, **or** it is above 30% of income.

On a held-out 30% of the loans, this rule flags 24.3% of loans, catches 71.6% of defaults,
and leaves 8.0% default among the loans it does not flag. Grade D or worse alone
catches 42.4%. The cost: 37% of the flagged loans were repaid. The data has no
review cost or loss figure, so I do not claim the trade-off is worth it.

## Read this before trusting the numbers

- I could not find out how this dataset was made. Some patterns look too clean for real
  lending data: grade G defaults at 98.4%, the jump at exactly 30%, and 387 rows where
  the stored ratio does not match loan amount divided by income and every one of them
  defaulted. I treat this as a practice dataset for the method, not as facts about real borrowers.
- "Default" is not defined in the file, and there are no dates.
- Only loans that were made are included. Grade and interest rate are the lender's own output.
- I picked the 30% and grade D lines after looking at all the data, so the holdout
  test shows stability, not a clean out-of-sample result.
- I compared groups side by side and did not fit a model.

The full list, and what I would do next with real data, is at the end of
[docs/business_insights.md](./docs/business_insights.md).

## How to run it

1. Install SQL Server (Developer or Express) and SSMS.
2. Copy `data/processed/credit_risk_cleaned.csv` to a folder SQL Server can read, for example `C:\SQLData\`.
3. Open `sql/02_load_data.sql` and set `@csv_path` to that file's path.
4. Run the files in order: `01_create_tables.sql`, `02_load_data.sql`, `03_features.sql`, `04_analysis.sql`, `05_holdout_test.sql`.
   The first file drops and recreates the `credit_risk_project` database, so you can re-run everything from scratch.
   The "Expected" comments in `04` and `05` hold the numbers I got.
5. Open the `.pbix` in `dashboard/` and point it at your SQL Server instance.

To rebuild the cleaned CSV from the Kaggle file instead, use the steps in `power_query/credit_risk_cleaning.m`.

## Repository

```
credit-risk-analytics/
├── README.md
├── LICENSE
├── data/
│   └── processed/credit_risk_cleaned.csv
├── power_query/
│   └── credit_risk_cleaning.m
├── sql/
│   ├── 01_create_tables.sql
│   ├── 02_load_data.sql
│   ├── 03_features.sql
│   ├── 04_analysis.sql
│   └── 05_holdout_test.sql
├── dashboard/
│   ├── Credit_Risk_Dashboard.pbix
│   └── screenshots/
└── docs/
    ├── business_insights.md
    ├── data_dictionary.md
    ├── decision_log.md
    └── dax_measures.md
```

The raw Kaggle file is not in the repo. Get it from
[Kaggle](https://www.kaggle.com/datasets/laotse/credit-risk-dataset) and check the license on that page.

## How I used AI

I used Claude as a tutor and reviewer. It explained the reasoning behind cleaning and
analysis choices, reviewed my drafts, and helped me write documentation. The decisions
(what to flag, what to leave empty, where to cut the income ratio) and the checking were mine:
I ran every query in SQL Server, compared the results with the numbers in Power BI, and
when two AI reviews disagreed with each other I went back to the data to decide.
[docs/decision_log.md](./docs/decision_log.md) has the evidence for each choice.
