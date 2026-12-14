-- 01_create_tables.sql
-- WARNING: this script DROPS the database credit_risk_project and creates it
-- again. Everything inside it is deleted. Only run it on a machine where that
-- is what you want. The name is specific to this project, so it will not touch
-- other databases.
--
-- Run order: 01 -> 02 -> 03 -> 04 -> 05

USE master;
GO

IF DB_ID('credit_risk_project') IS NOT NULL
BEGIN
    ALTER DATABASE credit_risk_project SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE credit_risk_project;
END
GO

CREATE DATABASE credit_risk_project;
GO

USE credit_risk_project;
GO

-- Staging table: the CSV is loaded here as plain text first, so a bad
-- value shows up as a clear error in 02 instead of a half-loaded table.
CREATE TABLE stg_credit_risk (
    loan_id                    VARCHAR(20),
    person_age                 VARCHAR(20),
    person_income              VARCHAR(20),
    person_home_ownership      VARCHAR(20),
    person_emp_length          VARCHAR(20),
    loan_intent                VARCHAR(30),
    loan_grade                 VARCHAR(5),
    loan_amnt                  VARCHAR(20),
    loan_int_rate              VARCHAR(20),
    loan_status                VARCHAR(5),
    loan_percent_income        VARCHAR(20),
    cb_person_default_on_file  VARCHAR(5),
    cb_person_cred_hist_length VARCHAR(20),
    AgeFlag                    VARCHAR(40),
    EmpLengthFlag              VARCHAR(60)
);
GO

-- Main table. loan_status is TINYINT, not BIT, because SUM() does not
-- work on BIT and the whole analysis is built on SUM(loan_status).
CREATE TABLE credit_risk (
    loan_id                    INT           NOT NULL,
    person_age                 INT           NOT NULL,
    person_income              INT           NOT NULL,
    person_home_ownership      VARCHAR(20)   NOT NULL,
    person_emp_length          DECIMAL(5,1)  NULL,
    loan_intent                VARCHAR(30)   NOT NULL,
    loan_grade                 CHAR(1)       NOT NULL,
    loan_amnt                  INT           NOT NULL,
    loan_int_rate              DECIMAL(5,2)  NULL,
    loan_status                TINYINT       NOT NULL,
    loan_percent_income        DECIMAL(5,2)  NOT NULL,
    cb_person_default_on_file  CHAR(1)       NOT NULL,
    cb_person_cred_hist_length INT           NOT NULL,
    AgeFlag                    VARCHAR(30)   NOT NULL,
    EmpLengthFlag              VARCHAR(40)   NOT NULL,

    CONSTRAINT PK_credit_risk PRIMARY KEY (loan_id),
    CONSTRAINT CK_status      CHECK (loan_status IN (0, 1)),
    CONSTRAINT CK_grade       CHECK (loan_grade IN ('A','B','C','D','E','F','G')),
    CONSTRAINT CK_prior_dflt  CHECK (cb_person_default_on_file IN ('Y','N')),
    CONSTRAINT CK_home        CHECK (person_home_ownership IN ('RENT','OWN','MORTGAGE','OTHER')),
    CONSTRAINT CK_income      CHECK (person_income > 0),
    CONSTRAINT CK_amount      CHECK (loan_amnt > 0)
);
GO
