# Decision log

The choices I made on the way, with the evidence behind each one.

## 1. Remove 165 exact duplicate rows

- **Options:** keep them, or remove rows that are identical in every column.
- **Chose:** remove them (Power Query `Table.Distinct`). 32,581 rows became 32,416.
- **Why:** the file has no loan ID, so I cannot prove they are repeats. Two different
  borrowers could share every value, but with this many columns that is unlikely.
- **Risk I accept:** I may have removed a few real loans. 165 out of 32,581 is 0.5%.

## 2. Flag impossible values, do not delete them

- **Options:** delete the rows, correct them, or flag them.
- **Chose:** flag them in `AgeFlag` (5 rows, age over 100) and `EmpLengthFlag` (2 rows,
  employment length longer than age).
- **Why:** 7 rows out of 32,416 do not change any result, and keeping them means anyone
  can filter them out and see for themselves.

## 3. Leave missing values empty

- **Options:** fill with an overall average, fill with a grade average, or leave empty.
- **Chose:** leave empty (NULL).
- **Why:** I first checked how interest rate relates to grade. It does: the average goes
  from 7.33% in grade A to 20.25% in grade G. One overall average would have blurred that.
  For employment length, missing rows default more often (31.68% against 21.59%, Q04),
  so filling them in would have hidden that difference.

## 4. Cut the income ratio at "above 0.30", not "0.30 and above"

- **Options:** `>= 0.30` or `> 0.30`.
- **Chose:** `> 0.30`, with right-inclusive bands (`<= 0.10`, `<= 0.20`, `<= 0.30`, above).
- **Evidence:** one percentage point at a time (Q08), the 448 loans at exactly 0.30
  default at 24.1%, and the 392 loans at 0.31 default at 68.6%. With `>= 0.30` the high
  group is 4,267 loans at 65.57%. With `> 0.30` it is 3,819 loans at 70.44%.
- **Note:** two separate reviews of my first version disagreed on this. I checked the
  data myself before choosing.

## 5. Define derived columns once, in SQL

- **Options:** rebuild the ratio bands and the review rule in DAX as well as in SQL, or define them once.
- **Chose:** computed columns in `sql/03_features.sql`. Power BI imports them as they are.
- **Why:** the bands existed in two places, and when the cut changed, the dashboard
  and the queries could disagree. A computed column cannot drift from the data.

## 6. `loan_status` is TINYINT, not BIT

- **Why:** the analysis is built on `SUM(loan_status)`, and SQL Server cannot SUM a BIT column.

## 7. Drop the grade lookup table and the risk tiers

- **What it was:** a small table that mapped each grade to a description ("Excellent credit")
  and a Low/Medium/High tier.
- **Why I dropped it:** the file does not define grades, so the descriptions were my own
  wording. The tiers were drawn from the default rates, so reporting default rate by
  tier only repeated what I had already put in.
- **Instead:** the primary key and CHECK constraints on `credit_risk` are the relational part.

## 8. Show sample size and an interval next to small-group rates

- **Why:** a 100% on 10 loans is not the same as a 100% on 1,000. The 95% interval for 10
  out of 10 starts around 72%. 
- **The rule, used everywhere:** a group under 30 loans is marked and I read nothing from
  its rate. A group of 30 or more can be used, with its interval. A perfect 0% or 100% on
  a larger group is still not used as a finding on its own (see the limits in `business_insights.md`).

## 9. Checking numbers that came from an AI review

- An early review gave the home-ownership gap inside the low-risk group using "ratio below
  0.30". Once I settled on "up to 0.30", I reran it: renters 10.71%, owners 3.89%, and "other"
  6.06% on 66 loans, not 4.6% on 65. I use the rerun numbers.
- The same review said most loans above 30% are grade B. The data says B is the largest
  slice at 35.5%, not a majority. I wrote it that way.

## 10. Income bands in SQL, not in Power BI

- **Why:** the same reason as the ratio bands (entry 5). Five right-inclusive bands
  (30k, 50k, 75k, 100k) are computed columns in `03_features.sql`, so SQL and Power BI use one definition.
- The cut points are round numbers I chose for readability, not found in the data.
