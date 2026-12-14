-- 05_holdout_test.sql
-- Does the review rule work on loans it was not looked at on?
--
-- Split: loan_id MOD 10 below 7 = train (70%), otherwise test (30%).
-- The split is fixed by loan_id, so every run gives the same result.
--
-- Rules compared:
--   1. grade D or worse            (what a grade-only policy would flag)
--   2. income ratio above 30%      (the second factor on its own)
--   3. either of the two           (the review rule in 03_features.sql)
--
-- Important limit: I picked the 30% cut and the "grade D" cut by looking at
-- the whole dataset (Q06 and Q08 in 04_analysis.sql), including these test
-- rows. So the test shows the rule is stable across two random halves, but it
-- is not a clean out-of-sample test. A cleaner version would choose the cuts
-- on the train rows only.

USE credit_risk_project;
GO

-- Q21: Are the two halves comparable?
SELECT
    CASE WHEN loan_id % 10 < 7 THEN 'train' ELSE 'test' END AS split,
    COUNT(*) AS loans,
    SUM(loan_status) AS defaults,
    ROUND(100.0 * SUM(loan_status) / COUNT(*), 2) AS default_rate_pct
FROM credit_risk
GROUP BY CASE WHEN loan_id % 10 < 7 THEN 'train' ELSE 'test' END
ORDER BY split;


-- Q22: How each rule performs on each half
--   flagged_pct       share of loans the rule sends to review
--   capture_pct       share of all defaults that were flagged
--   precision_pct     default rate among flagged loans
--   repaid_flagged    loans flagged that were repaid (reviewed for nothing, or turned down)
--   unflagged_rate    default rate among loans left alone
--   *_amount          same idea in loan amount instead of loan count
WITH base AS (
    SELECT loan_id, loan_status, loan_amnt,
           CASE WHEN loan_id % 10 < 7 THEN 'train' ELSE 'test' END AS split,
           CASE WHEN loan_grade IN ('D','E','F','G') THEN 1 ELSE 0 END AS f_grade,
           CASE WHEN loan_percent_income > 0.30 THEN 1 ELSE 0 END AS f_ratio
    FROM credit_risk
),
rules AS (
    SELECT split, '1 grade D or worse' AS rule_name, f_grade AS flagged, loan_status, loan_amnt FROM base
    UNION ALL
    SELECT split, '2 ratio above 30%', f_ratio, loan_status, loan_amnt FROM base
    UNION ALL
    SELECT split, '3 either (review rule)',
           CASE WHEN f_grade = 1 OR f_ratio = 1 THEN 1 ELSE 0 END,
           loan_status, loan_amnt
    FROM base
)
-- Expected, test half (9,723 loans):
--   1 grade D or worse   flags 15.0%, captures 42.4% of defaults, precision 60.1%
--   2 ratio above 30%    flags 11.6%, captures 38.4%, precision 70.5%
--   3 either             flags 24.3%, captures 71.6%, precision 63.0%,
--                        873 repaid loans flagged, loans left alone default at 8.0%
-- The train half gives almost the same picture (capture 70.3%, precision 63.5%).
SELECT
    split,
    rule_name,
    COUNT(*) AS loans,
    SUM(flagged) AS flagged_loans,
    ROUND(100.0 * SUM(flagged) / COUNT(*), 1) AS flagged_pct,
    ROUND(100.0 * SUM(CASE WHEN flagged = 1 THEN loan_status ELSE 0 END)
          / SUM(loan_status), 1) AS capture_pct,
    ROUND(100.0 * SUM(CASE WHEN flagged = 1 THEN loan_status ELSE 0 END)
          / NULLIF(SUM(flagged), 0), 1) AS precision_pct,
    SUM(CASE WHEN flagged = 1 AND loan_status = 0 THEN 1 ELSE 0 END) AS repaid_flagged,
    ROUND(100.0 * SUM(CASE WHEN flagged = 0 THEN loan_status ELSE 0 END)
          / NULLIF(SUM(1 - flagged), 0), 1) AS unflagged_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN flagged = 1 AND loan_status = 1 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END)
          / SUM(CASE WHEN loan_status = 1 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END), 1) AS defaulted_amount_captured_pct,
    ROUND(100.0 * SUM(CASE WHEN flagged = 1 AND loan_status = 0 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END)
          / SUM(CASE WHEN loan_status = 0 THEN CAST(loan_amnt AS BIGINT) ELSE 0 END), 1) AS repaid_amount_flagged_pct
FROM rules
GROUP BY split, rule_name
ORDER BY split, rule_name;
