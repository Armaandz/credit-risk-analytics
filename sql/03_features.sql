-- 03_features.sql
-- Derived columns, defined once here. They are computed columns, so they
-- always match the underlying data and Power BI can import them as they are
-- (do not rebuild this logic in DAX).
--
-- The income-ratio bins are right-inclusive, so a loan at exactly 30% of
-- income belongs to the "20-30%" group, and "Above 30%" means strictly
-- more than 0.30. The data shows the jump in default rate between 0.30
-- and 0.31 (see Q08 in 04_analysis.sql), which is why the cut sits there.
-- The income bands are right-inclusive too (an income of exactly 30,000
-- is in "Up to 30k").
--
-- Safe to re-run: it drops the columns first and adds them again.

USE credit_risk_project;
GO

IF COL_LENGTH('credit_risk', 'IncomeRatioGroup') IS NOT NULL
    ALTER TABLE credit_risk DROP COLUMN IncomeRatioGroup;
IF COL_LENGTH('credit_risk', 'IncomeRatioSort') IS NOT NULL
    ALTER TABLE credit_risk DROP COLUMN IncomeRatioSort;
IF COL_LENGTH('credit_risk', 'ReviewFlag') IS NOT NULL
    ALTER TABLE credit_risk DROP COLUMN ReviewFlag;
IF COL_LENGTH('credit_risk', 'RatioMismatchFlag') IS NOT NULL
    ALTER TABLE credit_risk DROP COLUMN RatioMismatchFlag;
IF COL_LENGTH('credit_risk', 'IncomeBand') IS NOT NULL
    ALTER TABLE credit_risk DROP COLUMN IncomeBand;
IF COL_LENGTH('credit_risk', 'IncomeBandSort') IS NOT NULL
    ALTER TABLE credit_risk DROP COLUMN IncomeBandSort;
GO

-- Loan size, review rule and ratio check
ALTER TABLE credit_risk ADD
    -- loan size as a share of income, in four bands
    IncomeRatioGroup AS (
        CASE
            WHEN loan_percent_income <= 0.10 THEN '0-10%'
            WHEN loan_percent_income <= 0.20 THEN '10-20%'
            WHEN loan_percent_income <= 0.30 THEN '20-30%'
            ELSE 'Above 30%'
        END),

    -- sort key so Power BI shows the bands in order, not alphabetically
    IncomeRatioSort AS (
        CASE
            WHEN loan_percent_income <= 0.10 THEN 1
            WHEN loan_percent_income <= 0.20 THEN 2
            WHEN loan_percent_income <= 0.30 THEN 3
            ELSE 4
        END),

    -- the manual-review rule: grade D or worse, or ratio above 30%
    ReviewFlag AS (
        CASE
            WHEN loan_grade IN ('D','E','F','G') OR loan_percent_income > 0.30
                THEN 'Review'
            ELSE 'Standard'
        END),

    -- 1 when the stored ratio is more than 0.01 away from loan_amnt / person_income
    RatioMismatchFlag AS (
        CASE
            WHEN ABS(CAST(loan_amnt AS FLOAT) / person_income - loan_percent_income) > 0.01
                THEN 1
            ELSE 0
        END);
GO

-- Income bands (separate statement on purpose)
ALTER TABLE credit_risk ADD
    IncomeBand AS (
        CASE
            WHEN person_income <= 30000  THEN 'Up to 30k'
            WHEN person_income <= 50000  THEN '30-50k'
            WHEN person_income <= 75000  THEN '50-75k'
            WHEN person_income <= 100000 THEN '75-100k'
            ELSE 'Above 100k'
        END),
    IncomeBandSort AS (
        CASE
            WHEN person_income <= 30000  THEN 1
            WHEN person_income <= 50000  THEN 2
            WHEN person_income <= 75000  THEN 3
            WHEN person_income <= 100000 THEN 4
            ELSE 5
        END);
GO

SELECT IncomeRatioGroup, COUNT(*) AS loans
FROM credit_risk
GROUP BY IncomeRatioGroup, IncomeRatioSort
ORDER BY IncomeRatioSort;
-- expected: 0-10% = 10,430 | 10-20% = 11,999 | 20-30% = 6,168 | Above 30% = 3,819
GO

SELECT IncomeBand, COUNT(*) AS loans
FROM credit_risk
GROUP BY IncomeBand, IncomeBandSort
ORDER BY IncomeBandSort;
-- expected: Up to 30k = 4,486 | 30-50k = 9,513 | 50-75k = 9,585 | 75-100k = 4,641 | Above 100k = 4,191
GO

SELECT ReviewFlag, COUNT(*) AS loans
FROM credit_risk
GROUP BY ReviewFlag;
-- expected: Review = 7,907 | Standard = 24,509
GO
