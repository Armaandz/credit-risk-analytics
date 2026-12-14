// credit_risk_cleaning.m
// Power Query (M) steps used to clean credit_risk_dataset.csv.
// Paste into Advanced Editor in a blank query and change the file path.
//
// Result: 32,416 rows (the raw file has 32,581), 15 columns.
// data/processed/credit_risk_cleaned.csv is this output saved as CSV UTF-8,
// so re-running this is optional.
//
// What each step does and why:
//  - Table.Distinct          removes 165 rows that are identical in every column.
//                            The file has no loan ID, so this assumes identical rows
//                            are repeats, not different borrowers (see docs/decision_log.md).
//  - loan_id                 a number from 1 to 32,416 in file order. It is the key in SQL
//                            and it drives the train/test split in sql/05_holdout_test.sql.
//  - AgeFlag                 5 rows have an age over 100. Flagged, not deleted.
//  - EmpLengthFlag           2 rows have an employment length longer than the person's age.
//                            Flagged, not deleted.
//  - Missing values          person_emp_length (887) and loan_int_rate (3,095) are left empty
//                            on purpose. They load into SQL Server as NULL.

let
    Source = Csv.Document(
        File.Contents("credit_risk_dataset.csv"),
        [Delimiter = ",", Columns = 12, Encoding = 65001, QuoteStyle = QuoteStyle.None]
    ),

    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars = true]),

    ChangedTypes = Table.TransformColumnTypes(
        PromotedHeaders,
        {
            {"person_age", Int64.Type},
            {"person_income", Int64.Type},
            {"person_home_ownership", type text},
            {"person_emp_length", type number},
            {"loan_intent", type text},
            {"loan_grade", type text},
            {"loan_amnt", Int64.Type},
            {"loan_int_rate", type number},
            {"loan_status", Int64.Type},
            {"loan_percent_income", type number},
            {"cb_person_default_on_file", type text},
            {"cb_person_cred_hist_length", Int64.Type}
        }
    ),

    RemovedDuplicates = Table.Distinct(ChangedTypes),

    AddedId = Table.AddIndexColumn(RemovedDuplicates, "loan_id", 1, 1, Int64.Type),

    IdFirst = Table.ReorderColumns(
        AddedId,
        {"loan_id"} & List.RemoveItems(Table.ColumnNames(AddedId), {"loan_id"})
    ),

    AddedAgeFlag = Table.AddColumn(
        IdFirst,
        "AgeFlag",
        each if [person_age] > 100 then "Outlier - Invalid Age" else "Valid",
        type text
    ),

    AddedEmpLengthFlag = Table.AddColumn(
        AddedAgeFlag,
        "EmpLengthFlag",
        each if [person_emp_length] <> null and [person_emp_length] > [person_age]
             then "Outlier - Emp Length Exceeds Age"
             else "Valid",
        type text
    )
in
    AddedEmpLengthFlag
