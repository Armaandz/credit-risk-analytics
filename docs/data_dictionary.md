# Data dictionary

Table `credit_risk` in SQL Server, one row per loan. 32,416 rows.
The raw Kaggle file has 12 columns. I added `loan_id`, two flag columns (Power Query), and six
computed columns (SQL). An earlier version also had an `AgeGroup` column; I dropped it
because no finding used it.

## Columns from the Kaggle file

| Column | Type | Meaning | Notes |
|---|---|---|---|
| `person_age` | int | Borrower age | 20 to 144. 5 rows are over 100 (flagged in `AgeFlag`). |
| `person_income` | int | Yearly income | 4,000 to 6,000,000. The top values were not checked against anything. |
| `person_home_ownership` | text | RENT, OWN, MORTGAGE, OTHER | OTHER has only 106 loans. |
| `person_emp_length` | decimal | Years employed (the file gives no unit, I assume years) | 887 missing. 2 rows have a value longer than the person's age. |
| `loan_intent` | text | Loan purpose | 6 values: PERSONAL, EDUCATION, MEDICAL, VENTURE, HOMEIMPROVEMENT, DEBTCONSOLIDATION. |
| `loan_grade` | char | Grade A to G | Not defined in the file. I treat it as the lender's own rating at the time of the loan, A the best. |
| `loan_amnt` | int | Loan amount | 500 to 35,000. |
| `loan_int_rate` | decimal | Interest rate in percent | 3,095 missing. Range 5.42 to 23.22. |
| `loan_status` | tinyint | 1 = default, 0 = repaid | The file does not say what counts as default or over what period. |
| `loan_percent_income` | decimal | Loan amount as a share of income | 0.00 to 0.83, two decimals. In 387 rows it does not match `loan_amnt / person_income` (see `RatioMismatchFlag`). |
| `cb_person_default_on_file` | char | Y if the borrower has a default on their credit file | Grades A and B have none. |
| `cb_person_cred_hist_length` | int | Length of credit history (the file gives no unit, I assume years) | |

## Columns added in Power Query

| Column | Meaning |
|---|---|
| `loan_id` | 1 to 32,416 in file order. Primary key. Used for the train/test split. |
| `AgeFlag` | `Outlier - Invalid Age` if age is over 100, otherwise `Valid`. 5 rows. |
| `EmpLengthFlag` | `Outlier - Emp Length Exceeds Age` if employment length is greater than age, otherwise `Valid`. 2 rows. |

## Computed columns (defined once in `sql/03_features.sql`)

| Column | Meaning |
|---|---|
| `IncomeRatioGroup` | `0-10%`, `10-20%`, `20-30%`, `Above 30%`. Right-inclusive: a ratio of exactly 0.30 is in `20-30%`. |
| `IncomeRatioSort` | 1 to 4, so the bands sort in order in Power BI. |
| `ReviewFlag` | `Review` if grade is D, E, F or G, or the ratio is above 0.30. Otherwise `Standard`. |
| `RatioMismatchFlag` | 1 if the stored ratio is more than 0.01 away from `loan_amnt / person_income`. 387 rows. |
| `IncomeBand` | `person_income` in five right-inclusive bands: Up to 30k, 30-50k, 50-75k, 75-100k, Above 100k. |
| `IncomeBandSort` | 1 to 5, so Power BI shows the bands in order. |

## Cleaning summary

| Step | Rows affected |
|---|---|
| Raw file | 32,581 |
| Exact duplicates removed | 165 |
| Rows kept | 32,416 |
| Impossible ages flagged, not removed | 5 |
| Employment length longer than age, flagged, not removed | 2 |
| Missing employment length, left empty | 887 |
| Missing interest rate, left empty | 3,095 |
