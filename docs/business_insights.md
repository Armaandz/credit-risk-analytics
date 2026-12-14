# Business insights

I looked at 32,416 loans to see what goes with default, and in particular whether the
size of a loan compared with the borrower's income tells a lender something that the
loan grade does not. Every number below comes from `sql/04_analysis.sql` and
`sql/05_holdout_test.sql` (the query number is in brackets).

## 1. The starting point

7,089 of 32,416 loans defaulted, which is 21.87% (Q05). By loan amount it is 24.75%,
because bigger loans default a little more often.

## 2. Grade: the big step is between C and D

| Grade | Loans | Default rate | Share of all defaults |
|---|---|---|---|
| A | 10,703 | 9.96% | 15.0% |
| B | 10,387 | 16.32% | 23.9% |
| C | 6,438 | 20.75% | 18.9% |
| D | 3,620 | 59.06% | 30.2% |
| E | 963 | 64.49% | 8.8% |
| F | 241 | 70.54% | 2.4% |
| G | 64 | 98.44% | 0.9% |

From A to C the default rate roughly doubles. From C to D it nearly triples. (Q06)

So what: grade D to G is only 15% of the loans but holds 42% of the defaults.
A lender should treat D as a different category, not as a slightly worse C.
Grade G has 64 loans, so its exact rate is shaky (the 95% interval is 91.7% to 99.7%).

## 3. Loan size against income: a jump at 30%

| Loan as share of income | Loans | Default rate |
|---|---|---|
| Up to 10% | 10,430 | 11.75% |
| 10% to 20% | 11,999 | 15.13% |
| 20% to 30% | 6,168 | 22.02% |
| Above 30% | 3,819 | 70.44% |

(Q07). The wide bands hide how sharp it is. Looking at one percentage point at a time (Q08):
loans at exactly 30% of income default at 24.1% (448 loans), and loans at 31% default at
68.6% (392 loans). From 31% to 40% the rate stays between 61% and 74%. From 20% to 30% it stays between 16% and 29%.

That is why the cut in this project is "above 0.30", not "0.30 and above". The 448 loans
at exactly 0.30 behave like the group below.

So what: a flat 30% line looks like a real credit policy rule, and the data behaves as if
something happens right above it. I do not know why, and the dataset does not say (see the limits at the end).

## 4. Does the ratio just repeat the grade?

I expected that risky grades might simply be the ones with large loans. They are not.
Inside the "above 30%" group (Q11):

- A is 24.2%, B 35.5%, C 19.3%, so 79% of those loans are grade A, B or C
- D to G together are 21%

Inside each grade (Q10), loans above 30% default far more than loans up to 30%:

| Grade | Up to 30% | Above 30% | Times higher |
|---|---|---|---|
| A | 5.14% | 60.93% | 11.8 |
| B | 8.83% | 66.18% | 7.5 |
| C | 13.67% | 75.47% | 5.5 |
| D | 54.86% | 82.63% | 1.5 |
| E | 59.25% | 86.49% | 1.5 |
| F | 67.19% | 83.67% | 1.2 |

So what: the effect is largest where the grade says "safe". A grade A loan above 30% of
income defaults more often than a grade D loan up to 30% (60.93% against 54.86%). The effect shrinks in the bad grades
because those are already high.

I cannot say the two factors are fully independent. Loan size over income is built from
the loan amount and the income, and I only compared groups side by side. I did not fit a
model that holds other factors fixed.

## 5. The interest rate does not reflect this

Within each grade the average interest rate is almost the same for loans up to 30% and
above it (Q17). Grade A: 7.31% against 7.48%. Grade B: 10.99% against 11.00%. Grade D:
15.37% against 15.31%. Default rates in the same groups are many times apart.

So what: in this data, the rate follows the grade and not the loan size. Whether that
means those loans are underpriced I cannot say, because the file has no loss or cost figures.

## 6. Loan purpose: look at grade D, not the 100% cells

Debt consolidation at grades E and F, and grade G anywhere, show 100% default. Grade G
cells are under 30 loans (10 for debt consolidation), so by my rule I read nothing from them.
The E and F cells have 43 to 144 loans, which is enough to count, but a perfect 100% is
suspicious in itself (see the limits). So I compare inside grade D, where the groups are large and the rates are not 0% or 100% (Q14):

| Purpose (grade D) | Loans | Default rate |
|---|---|---|
| Debt consolidation | 598 | 92.81% |
| Medical | 655 | 87.94% |
| Home improvement | 487 | 54.00% |
| Personal | 643 | 43.55% |
| Venture | 581 | 40.10% |
| Education | 656 | 35.21% |

So what: inside the same grade, debt consolidation and medical loans default about
2.5 times as often as education loans. A grade D rule that treats all purposes the same
misses that. My guess is that people borrowing to cover debts or medical bills are
already under pressure, but the data cannot confirm that.

## 7. Income: lower income, more defaults

| Income | Loans | Default rate | Low-risk loans only |
|---|---|---|---|
| Up to 30k | 4,486 | 45.59% | 23.86% |
| 30k to 50k | 9,513 | 25.66% | 9.40% |
| 50k to 75k | 9,585 | 17.64% | 6.59% |
| 75k to 100k | 4,641 | 11.03% | 4.38% |
| Above 100k | 4,191 | 9.54% | 3.19% |

(Q18). "Low-risk" means grade A to C and ratio up to 30%. Income and loan size are linked,
because the ratio is loan amount divided by income, so this is a pattern and not a separate effect.
The default rate still falls with income inside the low-risk group.

## 8. Loan purpose: the mix, and one segment

Debt consolidation (28.68%), medical (26.76%) and home improvement (26.15%) default most
(Q19). Their share of grade D to G loans and of review flags is about the same as for the
other purposes, so they are not simply worse grades. Debt consolidation is 16.0% of
loans and 21.0% of defaults.

Debt consolidation and medical loans in grade D to G (Q20): 1,681 loans, 5.2% of all
loans, default rate 92.2%, and 21.9% of all defaults.

## 9. Home ownership

Raw default rates (Q15): rent 31.61% (16,378 loans), mortgage 12.62% (13,369), own 7.49%
(2,563), other 31.13% (106). Renters default about 4 times as often as owners.

Part of that gap is a difference in what people borrow. Among the low-risk loans only
(grade A to C, ratio up to 30%), renters default at 10.71% and owners at 3.89%, about
2.8 times. So home ownership still matters, but less than the raw numbers suggest.
"Other" has 106 loans (66 in the low-risk group), so I do not read anything into it.

## 10. Prior default on file

Grades A and B have no borrowers with a prior default. Within grades C to G the rates for
"yes" and "no" are close (for example grade D: 60.12% with a prior default, 57.93% without) (Q16).

So what: the grade seems to already contain this information. It does not look like a separate signal here.

## 11. A review rule, and how it holds up

Rule: send a loan to manual review if the grade is D or worse, or the loan is above 30% of income.

On all loans it flags 7,907 (24.4%). Default rate is 63.4% among flagged loans and 8.5%
among the rest.

To see if this holds on loans it was not tuned on, I split the loans 70/30 by `loan_id`
(Q21, Q22). On the test half (9,723 loans):

| Rule | Flags | Catches | Default rate among flagged |
|---|---|---|---|
| Grade D or worse | 15.0% | 42.4% of defaults | 60.1% |
| Ratio above 30% | 11.6% | 38.4% | 70.5% |
| Either (the rule) | 24.3% | 71.6% | 63.0% |

The train half gives nearly the same result (catches 70.3%, 63.5% default among flagged).
Loans the rule leaves alone default at 8.0% on the test half.

By amount, the rule flags loans holding 82.3% of the defaulted amount, and also 17.1% of
the amount that was repaid.

So what: using the ratio next to the grade catches about 29 percentage points more
defaults than the grade alone (71.6% against 42.4%), and it flags about 9 percentage
points more of the loans (24.3% against 15.0%). The price is that 37% of flagged loans (873 of 2,358 on the test half) were
repaid. Whether that is worth it depends on what a review costs and what a default
loses, and the dataset has neither number. I did not invent them.

## 12. Data problems that matter

- **387 rows where the stored ratio does not match loan amount divided by income.**
  All 387 defaulted (Q03). Only 43 of them are in the "above 30%" group, and with them
  removed the picture is the same: 70.10% above 30% against 14.35% below (Q12).
- **Missing employment length** (887 loans) goes with more defaults: 31.68% against
  21.59% for loans where it is present. Missing interest rate does not (20.71% against 21.99%) (Q04).
- **Outliers**: 5 ages over 100, 2 employment lengths longer than the borrower's age,
  incomes up to 6,000,000. Flagged or left alone, not used in any finding.

## 13. Limits

- I could not find out how this dataset was made. Several things look cleaner than real
  lending data: the 98% default rate in grade G, the sharp jump at 30%, and 387 rows
  that all default. I treat this as a practice dataset for the method. I would not
  say the numbers describe real borrowers.
- Some cells are exactly 100%, for example all 144 debt consolidation loans in grade E.
  That is not a small-sample wobble. Real lending data rarely does this, so I read it as
  a sign the data was generated or built with rules, and I do not use those cells as findings.
- The file does not define "default" or the time window.
- Only loans that were made are in the data. I know nothing about applicants who were turned down.
- Grade and interest rate come from the lender. They are not independent facts about the borrower.
- No dates, so no trends and no test on a later period.
- I chose the 30% line and the "grade D" line after looking at all the data, including the
  test half. The test shows the rule is stable across two random halves. It is not a clean
  out-of-sample test.
- I compared groups. I did not fit a model, so I cannot say how much of each effect is left
  once the others are held fixed.

## 14. What I would do next with real data

1. Get the definition of default and the date of each loan, then test the rule on a later period.
2. Fit a logistic regression with grade, ratio, income, loan amount and purpose, to see how much of the ratio effect remains.
3. Add what a review costs and what a default loses, and choose the cut by expected cost.
4. Check whether the jump at 30% is a policy line in the lender's process.
