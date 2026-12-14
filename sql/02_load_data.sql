-- 02_load_data.sql
-- Loads data/processed/credit_risk_cleaned.csv into credit_risk.
--
-- BEFORE RUNNING: copy the CSV somewhere SQL Server can read and put
-- that full path in @csv_path below (BULK INSERT reads the file from the
-- machine where SQL Server runs).

USE credit_risk_project;
GO

DECLARE @csv_path NVARCHAR(500) = N'C:\SQLData\credit_risk_cleaned.csv';   -- <-- change this

TRUNCATE TABLE stg_credit_risk;

DECLARE @sql NVARCHAR(MAX) = N'
BULK INSERT stg_credit_risk
FROM ''' + REPLACE(@csv_path, '''', '''''') + N'''
WITH (
    FORMAT = ''CSV'',
    FIRSTROW = 2,
    FIELDQUOTE = ''"'',
    FIELDTERMINATOR = '','',
    ROWTERMINATOR = ''0x0a'',
    TABLOCK
);';

EXEC sys.sp_executesql @sql;
GO

-- Move from staging to the typed table. An empty text value becomes NULL.
-- A value that cannot be converted also becomes NULL. In NOT NULL columns that
-- stops the load. loan_int_rate and person_emp_length allow NULL, so they get
-- their own check right after the insert (a bad value there would otherwise
-- turn into a "missing" value without any error).
-- (REPLACE removes a stray carriage return if the CSV has Windows line endings.)
TRUNCATE TABLE credit_risk;

INSERT INTO credit_risk (
    loan_id, person_age, person_income, person_home_ownership, person_emp_length,
    loan_intent, loan_grade, loan_amnt, loan_int_rate, loan_status,
    loan_percent_income, cb_person_default_on_file, cb_person_cred_hist_length,
    AgeFlag, EmpLengthFlag
)
SELECT
    TRY_CAST(loan_id AS INT),
    TRY_CAST(person_age AS INT),
    TRY_CAST(person_income AS INT),
    person_home_ownership,
    TRY_CAST(NULLIF(LTRIM(RTRIM(person_emp_length)), '') AS DECIMAL(5,1)),
    loan_intent,
    loan_grade,
    TRY_CAST(loan_amnt AS INT),
    TRY_CAST(NULLIF(LTRIM(RTRIM(loan_int_rate)), '') AS DECIMAL(5,2)),
    TRY_CAST(loan_status AS TINYINT),
    TRY_CAST(loan_percent_income AS DECIMAL(5,2)),
    cb_person_default_on_file,
    TRY_CAST(cb_person_cred_hist_length AS INT),
    AgeFlag,
    REPLACE(EmpLengthFlag, CHAR(13), '')
FROM stg_credit_risk;
GO

-- Nullable columns: every NULL must come from an empty text value, not from a failed conversion.
IF EXISTS (
    SELECT 1
    FROM stg_credit_risk s
    JOIN credit_risk c ON c.loan_id = TRY_CAST(s.loan_id AS INT)
    WHERE (c.loan_int_rate IS NULL AND NULLIF(LTRIM(RTRIM(s.loan_int_rate)), '') IS NOT NULL)
       OR (c.person_emp_length IS NULL AND NULLIF(LTRIM(RTRIM(s.person_emp_length)), '') IS NOT NULL)
)
    THROW 50002, 'A loan_int_rate or person_emp_length value could not be converted to a number. Check the CSV.', 1;
GO

-- Row count check. The raw file has 32,581 rows; 165 exact duplicates were
-- removed in Power Query, which leaves 32,416.
IF (SELECT COUNT(*) FROM credit_risk) <> 32416
    THROW 50001, 'credit_risk should have 32,416 rows after loading. Check the CSV path and file.', 1;
GO

SELECT COUNT(*) AS rows_loaded FROM credit_risk;   -- expected: 32416
GO
