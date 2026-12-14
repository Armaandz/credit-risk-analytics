-- 04_analysis.sql
-- Analysis queries. Run 01, 02 and 03 first.
--
-- Part A checks the data. Run it first: the later parts only make sense
-- if these numbers look right.
-- "Expected" comments hold the numbers I got, so you can check your run.
--
-- Wilson 95% interval for a default rate p on n loans (z = 1.96, z^2 = 3.8416):
--   (p + z^2/2n -/+ z*SQRT(p(1-p)/n + z^2/4n^2)) / (1 + z^2/n)
-- It is used wherever a rate sits on a small group, because a raw "100%"
-- on 10 loans says much less than a "100%" on 1,000.

USE credit_risk_project;
GO


/* =========================================================
   PART A - DATA CHECKS
   ========================================================= */

-- Q01: Row count, key, missing values, flagged rows
-- Expected: 32,416 | 32,416 | 3,095 | 887 | 5 | 2
SELECT
    COUNT(*)                                                   AS total_rows,
    COUNT(DISTINCT loan_id)                                    AS distinct_loan_ids,
    SUM(CASE WHEN loan_int_rate IS NULL THEN 1 ELSE 0 END)     AS missing_int_rate,
    SUM(CASE WHEN person_emp_length IS NULL THEN 1 ELSE 0 END) AS missing_emp_length,
    SUM(CASE WHEN AgeFlag <> 'Valid' THEN 1 ELSE 0 END)        AS flagged_age,
    SUM(CASE WHEN EmpLengthFlag <> 'Valid' THEN 1 ELSE 0 END)  AS flagged_emp_length
FROM credit_risk;


-- Q02: Value ranges. Look for anything that cannot be real.
-- Expected: age 20-144, income 4,000-6,000,000, employment length 0-123,
-- loan amount 500-35,000, rate 5.42-23.22, ratio 0.00-0.83
SELECT
    MIN(person_age)          AS min_age,        MAX(person_age)          AS max_age,
    MIN(person_income)       AS min_income,     MAX(person_income)       AS max_income,
    MIN(person_emp_length)   AS min_emp_len,    MAX(person_emp_length)   AS max_emp_len,
    MIN(loan_amnt)           AS min_amount,     MAX(loan_amnt)           AS max_amount,
    MIN(loan_int_rate)       AS min_rate,       MAX(loan_int_rate)       AS max_rate,
    MIN(loan_percent_income) AS min_ratio,      MAX(loan_percent_income) AS max_ratio
FROM credit_risk;


-- Q03: Does the stored loan_percent_income match loan_amnt / person_income?
-- RatioMismatchFlag = 1 when they differ by more than 0.01 (see 03_features.sql).
-- Expected: 387 rows, all 387 defaulted (100%), only 43 of them in the "Above 30%" group
SELECT
    COUNT(*)                                                   AS mismatched_rows,
    SUM(loan_status)                                           AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2)              AS default_rate_pct,
    SUM(CASE WHEN loan_percent_income > 0.30 THEN 1 ELSE 0 END) AS in_above_30_group
FROM credit_risk
WHERE RatioMismatchFlag = 1;


-- Q04: Is a missing value informative? Default rate for rows with and without it.
SELECT
    'person_emp_length' AS column_name,
    CASE WHEN person_emp_length IS NULL THEN 'missing' ELSE 'present' END AS status,
    COUNT(*) AS loans,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS default_rate_pct
FROM credit_risk
GROUP BY CASE WHEN person_emp_length IS NULL THEN 'missing' ELSE 'present' END
UNION ALL
SELECT
    'loan_int_rate',
    CASE WHEN loan_int_rate IS NULL THEN 'missing' ELSE 'present' END,
    COUNT(*),
    SUM(loan_status),
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2)
FROM credit_risk
GROUP BY CASE WHEN loan_int_rate IS NULL THEN 'missing' ELSE 'present' END;
-- Expected: employment length missing = 887 loans, 31.68% | present = 31,529 loans, 21.59%
--           interest rate    missing = 3,095 loans, 20.71% | present = 29,321 loans, 21.99%


/* =========================================================
   PART B - THE PORTFOLIO
   ========================================================= */

-- Q05: Overall default rate, by count and by loan amount
-- Expected: 32,416 loans, 7,089 defaults, 21.87% by count, 24.75% by amount
SELECT
    COUNT(*)                                                   AS total_loans,
    SUM(loan_status)                                           AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2)              AS default_rate_pct,
    SUM(CAST(loan_amnt AS BIGINT))                             AS total_amount,
    SUM(CASE WHEN loan_status = 1 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END) AS defaulted_amount,
    ROUND(100.0 * SUM(CASE WHEN loan_status = 1 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END)
          / SUM(CAST(loan_amnt AS BIGINT)), 2)                 AS dollar_default_rate_pct
FROM credit_risk;


-- Q06: Default rate by grade, with a 95% interval, share of loans / amount /
-- defaults, and the average interest rate the lender charged.
WITH g AS (
    SELECT loan_grade,
           COUNT(*) AS n,
           SUM(loan_status) AS d,
           SUM(CAST(loan_amnt AS BIGINT)) AS amt,
           SUM(CASE WHEN loan_status = 1 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END) AS def_amt,
           AVG(loan_int_rate) AS avg_rate
    FROM credit_risk
    GROUP BY loan_grade
),
r AS (
    SELECT loan_grade, n, d, amt, def_amt, avg_rate, CAST(d AS FLOAT) / n AS p
    FROM g
)
SELECT
    loan_grade,
    n AS loans,
    d AS defaults,
    ROUND(100 * p, 2) AS default_rate_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) - 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_low_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) + 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_high_pct,
    ROUND(100.0 * def_amt / amt, 2)       AS dollar_default_rate_pct,
    ROUND(100.0 * n / SUM(n) OVER (), 2)       AS share_of_loans_pct,
    ROUND(100.0 * amt / SUM(amt) OVER (), 2)   AS share_of_amount_pct,
    ROUND(100.0 * d / SUM(d) OVER (), 2)       AS share_of_defaults_pct,
    ROUND(avg_rate, 2) AS avg_int_rate_pct
FROM r
ORDER BY loan_grade;
-- Expected default rates: A 9.96 | B 16.32 | C 20.75 | D 59.06 | E 64.49 | F 70.54 | G 98.44
-- The big step is between C and D.


-- Q07: Default rate by income-ratio band
-- Expected: 0-10% 11.75 | 10-20% 15.13 | 20-30% 22.02 | Above 30% 70.44
WITH c AS (
    SELECT IncomeRatioGroup, IncomeRatioSort, COUNT(*) AS n, SUM(loan_status) AS d
    FROM credit_risk
    GROUP BY IncomeRatioGroup, IncomeRatioSort
),
r AS (
    SELECT IncomeRatioGroup, IncomeRatioSort, n, d, CAST(d AS FLOAT) / n AS p FROM c
)
SELECT
    IncomeRatioGroup,
    n AS loans,
    d AS defaults,
    ROUND(100 * p, 2) AS default_rate_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) - 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_low_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) + 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_high_pct
FROM r
ORDER BY IncomeRatioSort;


-- Q08: The jump, one percentage point at a time (ratio 0.20 to 0.40)
-- Wide bands hide this. Look at the rows for 0.30 and 0.31.
-- Expected: 0.30 -> 448 loans, 24.1% | 0.31 -> 392 loans, 68.6%
SELECT
    loan_percent_income,
    COUNT(*) AS loans,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 1) AS default_rate_pct
FROM credit_risk
WHERE loan_percent_income BETWEEN 0.20 AND 0.40
GROUP BY loan_percent_income
ORDER BY loan_percent_income;


/* =========================================================
   PART C - GRADE AND INCOME RATIO TOGETHER
   ========================================================= */

-- Q09: Grade x income-ratio band, with sample size and interval.
-- Cells under 30 loans are marked: do not read anything into their rate.
WITH c AS (
    SELECT loan_grade, IncomeRatioGroup, IncomeRatioSort,
           COUNT(*) AS n, SUM(loan_status) AS d
    FROM credit_risk
    GROUP BY loan_grade, IncomeRatioGroup, IncomeRatioSort
),
r AS (
    SELECT loan_grade, IncomeRatioGroup, IncomeRatioSort, n, d, CAST(d AS FLOAT) / n AS p FROM c
)
SELECT
    loan_grade,
    IncomeRatioGroup,
    n AS loans,
    d AS defaults,
    ROUND(100 * p, 2) AS default_rate_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) - 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_low_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) + 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_high_pct,
    CASE WHEN n < 30 THEN 'under 30 loans' ELSE '' END AS sample_note
FROM r
ORDER BY loan_grade, IncomeRatioSort;
-- Expected for grade A across the four bands: 3.83 | 4.82 | 9.22 | 60.93
-- Grade G has 6, 19, 20 and 19 loans, so every G cell is marked.


-- Q10: How much higher is default above 30%, inside each grade?
-- Expected: the effect is about 12x in grade A and shrinks as the grade gets worse
-- (A 11.8 | B 7.5 | C 5.5 | D 1.5 | E 1.5 | F 1.2). It is not the same in every grade.
-- Grade G has 45 and 19 loans, so it passes the 30-loan rule only on the low side: its row is marked.
WITH s AS (
    SELECT loan_grade,
           SUM(CASE WHEN loan_percent_income <= 0.30 THEN 1 ELSE 0 END)           AS n_low,
           SUM(CASE WHEN loan_percent_income <= 0.30 THEN loan_status ELSE 0 END) AS d_low,
           SUM(CASE WHEN loan_percent_income >  0.30 THEN 1 ELSE 0 END)           AS n_high,
           SUM(CASE WHEN loan_percent_income >  0.30 THEN loan_status ELSE 0 END) AS d_high
    FROM credit_risk
    GROUP BY loan_grade
)
SELECT
    loan_grade,
    n_low  AS loans_up_to_30,
    ROUND(100.0 * d_low / n_low, 2)   AS rate_up_to_30_pct,
    n_high AS loans_above_30,
    ROUND(100.0 * d_high / n_high, 2) AS rate_above_30_pct,
    ROUND((CAST(d_high AS FLOAT) / n_high) / (CAST(d_low AS FLOAT) / n_low), 1) AS times_higher,
    CASE WHEN n_low < 30 OR n_high < 30 THEN 'under 30 loans, do not read' ELSE '' END AS sample_note
FROM s
ORDER BY loan_grade;


-- Q11: Which grades make up the "Above 30%" group?
-- Grade B is the biggest slice but not a majority.
SELECT
    loan_grade,
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_of_group_pct
FROM credit_risk
WHERE loan_percent_income > 0.30
GROUP BY loan_grade
ORDER BY loan_grade;
-- Expected: A 24.2 | B 35.5 | C 19.3 | D 14.3 | E 4.8 | F 1.3 | G 0.5 (%)


-- Q12: Does the jump survive without the 387 mismatched rows from Q03?
-- Expected: Above 30% = 3,776 loans, 70.1% | 30% or less = 28,253 loans, 14.4%
SELECT
    CASE WHEN loan_percent_income > 0.30 THEN 'Above 30%' ELSE '30% or less' END AS ratio_band,
    COUNT(*) AS loans,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS default_rate_pct
FROM credit_risk
WHERE RatioMismatchFlag = 0
GROUP BY CASE WHEN loan_percent_income > 0.30 THEN 'Above 30%' ELSE '30% or less' END;


/* =========================================================
   PART D - OTHER DRIVERS
   ========================================================= */

-- Q13: Loan purpose x grade, only groups with at least 30 loans
WITH c AS (
    SELECT loan_intent, loan_grade, COUNT(*) AS n, SUM(loan_status) AS d
    FROM credit_risk
    GROUP BY loan_intent, loan_grade
),
r AS (
    SELECT loan_intent, loan_grade, n, d, CAST(d AS FLOAT) / n AS p FROM c WHERE n >= 30
)
SELECT
    loan_intent,
    loan_grade,
    n AS loans,
    d AS defaults,
    ROUND(100 * p, 2) AS default_rate_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) - 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_low_pct,
    ROUND(100 * (p + 3.8416 / (2.0 * n) + 1.96 * SQRT(p * (1 - p) / n + 3.8416 / (4.0 * n * n))) / (1 + 3.8416 / n), 1) AS ci95_high_pct
FROM r
ORDER BY default_rate_pct DESC;


-- Q14: Grade D by loan purpose. This is the purpose result I trust: the groups are big.
-- Expected: debt consolidation 92.81% (598 loans) vs education 35.21% (656 loans)
SELECT
    loan_intent,
    COUNT(*) AS loans,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS default_rate_pct
FROM credit_risk
WHERE loan_grade = 'D'
GROUP BY loan_intent
ORDER BY default_rate_pct DESC;


-- Q15: Home ownership, overall and inside the low-risk group
-- (grade A-C and ratio up to 30%). Part of the raw gap comes from the mix
-- of loans, so the second pair of columns shows the gap on like-for-like loans.
-- Expected raw: RENT 31.61 | OTHER 31.13 (106 loans only) | MORTGAGE 12.62 | OWN 7.49
-- Expected low-risk: RENT 10.71 | MORTGAGE 6.87 | OWN 3.89 | OTHER 6.06 (66 loans only)
SELECT
    person_home_ownership,
    COUNT(*) AS loans_all,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS rate_all_pct,
    SUM(CASE WHEN loan_grade IN ('A','B','C') AND loan_percent_income <= 0.30 THEN 1 ELSE 0 END) AS loans_low_risk,
    ROUND(100.0 * SUM(CASE WHEN loan_grade IN ('A','B','C') AND loan_percent_income <= 0.30 THEN loan_status ELSE 0 END)
          / NULLIF(SUM(CASE WHEN loan_grade IN ('A','B','C') AND loan_percent_income <= 0.30 THEN 1 ELSE 0 END), 0), 2) AS rate_low_risk_pct
FROM credit_risk
GROUP BY person_home_ownership
ORDER BY rate_all_pct DESC;


-- Q16: Prior default on file, inside each grade
-- Grades A and B have no prior defaults at all, and within grades C-G the
-- rate barely moves, so the grade already carries this information.
SELECT
    loan_grade,
    cb_person_default_on_file AS prior_default,
    COUNT(*) AS loans,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS default_rate_pct
FROM credit_risk
GROUP BY loan_grade, cb_person_default_on_file
ORDER BY loan_grade, cb_person_default_on_file;


-- Q17: Is the extra risk above 30% reflected in the interest rate?
-- Average rate charged in each grade, for loans up to 30% of income and above it.
-- Expected: the two columns are almost the same in every grade
-- (A 7.31 vs 7.48 | B 10.99 vs 11.00 | C 13.48 vs 13.35 | D 15.37 vs 15.31 |
--  E 16.99 vs 17.08 | F 18.63 vs 18.53 | G 20.35 vs 20.05),
-- while the default rate in Q10 is many times higher above 30%.
SELECT
    loan_grade,
    ROUND(AVG(CASE WHEN loan_percent_income <= 0.30 THEN loan_int_rate END), 2) AS avg_rate_up_to_30_pct,
    ROUND(AVG(CASE WHEN loan_percent_income >  0.30 THEN loan_int_rate END), 2) AS avg_rate_above_30_pct
FROM credit_risk
GROUP BY loan_grade
ORDER BY loan_grade;


-- Q18: Default rate by income band, for all loans and for low-risk ("Standard") loans only
-- Standard = grade A to C and ratio up to 30% (ReviewFlag in 03_features.sql).
-- Income and loan size are linked (the ratio is loan amount / income), so this
-- is a pattern, not a separate effect.
SELECT
    IncomeBand,
    COUNT(*) AS loans,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS default_rate_pct,
    SUM(CASE WHEN ReviewFlag = 'Standard' THEN 1 ELSE 0 END) AS standard_loans,
    ROUND(100.0 * SUM(CASE WHEN ReviewFlag = 'Standard' THEN loan_status ELSE 0 END)
          / NULLIF(SUM(CASE WHEN ReviewFlag = 'Standard' THEN 1 ELSE 0 END), 0), 2) AS standard_default_rate_pct
FROM credit_risk
GROUP BY IncomeBand, IncomeBandSort
ORDER BY IncomeBandSort;


-- Q19: Loan purpose mix. Does a purpose just have worse loans, or do the same grades perform worse?
-- grades_d_to_g_pct = share of the purpose's loans in grade D to G
-- review_pct        = share flagged by the review rule
SELECT
    loan_intent,
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)           AS share_of_loans_pct,
    ROUND(100.0 * SUM(loan_status) / SUM(SUM(loan_status)) OVER (), 1) AS share_of_defaults_pct,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2)                AS default_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN loan_grade IN ('D','E','F','G') THEN 1 ELSE 0 END) / COUNT(*), 1) AS grades_d_to_g_pct,
    ROUND(100.0 * SUM(CASE WHEN ReviewFlag = 'Review' THEN 1 ELSE 0 END) / COUNT(*), 1) AS review_pct
FROM credit_risk
GROUP BY loan_intent
ORDER BY default_rate_pct DESC;


-- Q20: Debt consolidation and medical loans in grade D to G
SELECT
    COUNT(*) AS loans,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM credit_risk), 1)            AS share_of_loans_pct,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 1)                              AS default_rate_pct,
    ROUND(100.0 * SUM(loan_status) / (SELECT SUM(loan_status) FROM credit_risk), 1) AS share_of_defaults_pct
FROM credit_risk
WHERE loan_intent IN ('DEBTCONSOLIDATION', 'MEDICAL')
  AND loan_grade IN ('D','E','F','G');
