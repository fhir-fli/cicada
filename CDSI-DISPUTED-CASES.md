# CDSi test cases where cicada disagrees with the CDC data

cicada implements the CDSi logic specification v4.6 against supporting data 4.66-508. Each case below is printed as CDC published it — every populated column of their row — followed by what cicada answers. The question is which answer is clinically correct.

**Version note.** The healthy cases are v4.47 and match the supporting data. The underlying-conditions cases are v4.6 (September 2025) and predate it, so some of those disagreements may be the two documents describing different seasons or thresholds rather than an error by either side — the RSV ones especially: the shipped data carries only one season (its series open on 2026-09-01, 2026-10-01) while those cases were written against 2023-24.


## Healthy childhood and adult cases (v4.47 — versions match, so these are the sharpest)

Source: `cdsi-healthy-childhood-and-adult-test-cases-v4.47.xlsx`, sheet "FITS Exported TestCases".

### 2018-0022

CDC row, every populated column:

```
CDC_Test_ID              2018-0022
Test_Case_Name           Hep B: Patient is 18 years - 5 days with first dose of Hep B (Hepislav) vaccine
DOB                      2008-10-14
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           HEPLISAV-B
CVX_1                    189
MVX_1                    DVX
Evaluation_Status_1      Not Valid
Evaluation_Reason_1      Inadvertent Vaccine
Forecast_#               1
Earliest_Date            2026-10-09
Recommended_Date         2026-10-09
Past_Due_Date            2026-10-09
Vaccine_Group            HepB
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2018-04-13
Date_Updated             2021-06-28
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.1: Updated forecast dates to reflect a 0 day interval for administration of any age appropriate HepB vaccine. 
v4.0: Updated dose #1 to reflect an invalid dose reason of 'Vaccine product was not a preferable or allowable vaccine for this series'.
v3.5: Updated dose #1 to reflect an invalid dose reason of Vaccine Dose Administered was administered at too young of an age.
Changed_In_Version       4.1
General_Description      This test cases describes when a patient is administered a dose of the Hep B (Heplisav) vaccine at 18 years - 5 days that the dose is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `2026/10/09`, recommended `2026/10/09`, past due `2026/10/09`.

### 2013-0576

CDC row, every populated column:

```
CDC_Test_ID              2013-0576
Test_Case_Name           Dose # 1 PCV 15 at age 18 months
DOB                      2025-04-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2026-12-04
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-10
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        v4.45 Vaccination history has been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal vaccine is administered at age 18 months that the dose is considered to be valid and the patient is on a catch-up schedule.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2026/12/04`.

### 2013-0577

CDC row, every populated column:

```
CDC_Test_ID              2013-0577
Test_Case_Name           Dose # 1 of PCV 7 at age 24 months.  Need one dose PCV 13.
DOB                      2008-03-01
gender                   F
Series_Status            Not complete
Date_Administered_1      2010-03-01
Vaccine_Name_1           PREVNAR 7
CVX_1                    100
MVX_1                    WAL
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2010-04-26
Recommended_Date         2010-04-26
Past_Due_Date            2010-04-26
Vaccine_Group            PCV
Assessment_Date          2010-03-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2020-05-29
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        V1.3: The first dose was PCV7 and was marked as not valid.  This dose is valid, but the patient still needs a valid PCV13.
Changed_In_Version       1.3
General_Description      This test case describes when dose #1 of the Pneumococcal 7 vaccine is administered at age 24 months that the dose is considered to be valid. Forecast another dose.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2010/04/26`, recommended `2010/04/26`, past due `2010/04/26`.

### 2013-0578

CDC row, every populated column:

```
CDC_Test_ID              2013-0578
Test_Case_Name           Dose # 1 of PCV 20 at age 24 months.  Series complete.
DOB                      2024-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 20 vaccine is administered at age 24 months that the dose is considered to be valid.  No additional dose should be forecasted.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0579

CDC row, every populated column:

```
CDC_Test_ID              2013-0579
Test_Case_Name           Dose # 2 PCV 20 at age 10 weeks-5 days
DOB                      2026-08-05
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-09-12
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Not Valid
Evaluation_Reason_2      Age: Too Young
Forecast_#               2
Earliest_Date            2026-11-06
Recommended_Date         2026-12-05
Past_Due_Date            2027-02-01
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 of the Pneumococcal 20 vaccine is administered at age 10 weeks - 5 days, that the dose is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/06`, recommended `2026/12/05`, past due `2027/02/01`.

### 2013-0580

CDC row, every populated column:

```
CDC_Test_ID              2013-0580
Test_Case_Name           Dose # 2 PCV at age 10 weeks-4 days
DOB                      2026-08-04
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-09-12
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Forecast_#               3
Earliest_Date            2026-11-10
Recommended_Date         2027-02-04
Past_Due_Date            2027-03-31
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 CVX Code and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v4.34 - Updated the CVX Code in dose #2 from PCV 13 to PCV20 to reflect recommendations per ACIP guidance that PCV20 is now authorized as a vaccine for children.
v1.0 - Initial test case
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 of the Pneumococcal vaccine is administered at  age 10 weeks - 4 days, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/10`, recommended `2027/02/04`, past due `2027/03/31`.

### 2013-0581

CDC row, every populated column:

```
CDC_Test_ID              2013-0581
Test_Case_Name           Dose # 2 PCV at age 10 weeks
DOB                      2026-07-31
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-09-11
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2027-01-31
Past_Due_Date            2027-03-28
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-10
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Vaccination history has been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v4.34 - Updated the CVX Code in dose #2 from PCV 13 to PCV20 to reflect recommendations per ACIP guidance that PCV20 is now authorized as a vaccine for children.
v1.0 - Initial test case
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 of the Pneumococcal vaccine is administered at  age 10 weeks, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2027/01/31`, past due `2027/03/28`.

### 2013-0582

CDC row, every populated column:

```
CDC_Test_ID              2013-0582
Test_Case_Name           Dose # 2 PCV 20 at age 4 months
DOB                      2026-06-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-08-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2026-12-09
Past_Due_Date            2027-02-05
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Recommended
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Dose #1 CVX Code of the test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v4.34 - Updated the CVX Code in dose #2 from PCV 13 to PCV20 to reflect recommendations per ACIP guidance that PCV20 is now authorized as a vaccine for children.
v1.0 - Initial test case
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 of the Pneumococcal 20 vaccine is administered at age 4 months, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2026/12/09`, past due `2027/02/05`.

### 2013-0583

CDC row, every populated column:

```
CDC_Test_ID              2013-0583
Test_Case_Name           Dose # 1 PCV 15 at age 7 months, dose # 2 at age 8 mos and current age ≥ 12 mos.
DOB                      2025-10-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-05-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-06-09
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Forecast_#               3
Earliest_Date            2026-10-09
Recommended_Date         2026-10-09
Past_Due_Date            2027-03-08
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when a child is currently 12 months of age and was administered dose #1 of PCV15 at age 7 months and dose #2 at age 8 months of age that the doses are considered to be valid. A final dose is recommended at age 12 months.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/10/09`, recommended `2026/10/09`, past due `2027/03/08`.

### 2013-0584

CDC row, every populated column:

```
CDC_Test_ID              2013-0584
Test_Case_Name           Dose # 1 PCV 20 at 12 mo; dose # 2 at 1 yr 8 wks-5 days
DOB                      2025-08-19
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-08-19
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Not Valid
Evaluation_Reason_2      Interval: too Soon
Forecast_#               2
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2026-12-04
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from invalid dose
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
V1.2: Condensed the past due date to align with the earliest and recommended date since this child is in catch-up
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 20 vaccine is administered at 12 months, and the #2 of the Pneumococcal 20 vaccine is administered 8 weeks minus 5 days later, that the second dose is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2026/12/04`.

### 2013-0585

CDC row, every populated column:

```
CDC_Test_ID              2013-0585
Test_Case_Name           Dose # 1 PCV 15 at age 12 mos; # 2 at 1 yr 8 wks-4 days
DOB                      2025-08-18
gender                   F
Series_Status            Complete
Date_Administered_1      2026-08-18
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  PCV13 Lot Expiration Date was 09/30/2025.
v4.34 - Updated the CVX Code in dose #2 from PCV 13 to PCV20 to reflect recommendations per ACIP guidance that PCV20 is now authorized as a vaccine for children.
v1.0 - Initial test case
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 15 vaccine is administered at 12 months, and the #2 dose of the Pneumococcal 20 vaccine is administered at 1 yr, 8 weeks - 4 days, that the second dose is valid. The patient is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0587

CDC row, every populated column:

```
CDC_Test_ID              2013-0587
Test_Case_Name           Dose # 1 PCV 20 at age 12 months; # 2 at age 14 mos.  Series complete.
DOB                      2025-08-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-08-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 20 vaccine is administered at 12 months, and the #2 dose of the Pneumococcal 20 vaccine is administered at 14 months, that the second dose is considered to be valid.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0588

CDC row, every populated column:

```
CDC_Test_ID              2013-0588
Test_Case_Name           Dose # 1 PCV 15 at 24 mo-5 days.  Valid but child needs another.
DOB                      2024-10-14
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2026-12-04
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when a child is administered the first dose of the Pneumococcal 15 vaccine at 24 months - 5 days, that the dose is considered to be valid, but a second dose is still needed.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2026/12/04`.

### 2013-0589

CDC row, every populated column:

```
CDC_Test_ID              2013-0589
Test_Case_Name           Dose 1 PCV 20 at 24 m-4 days.  Series complete.
DOB                      2024-10-13
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when a child is administered the first dose of the Pneumococcal 20 vaccine at 24 months - 4 days, that the dose is considered to be valid. No additional doses are recommended.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0590

CDC row, every populated column:

```
CDC_Test_ID              2013-0590
Test_Case_Name           Dose # 3 PCV 20 at age 14 weeks-5 days.
DOB                      2026-07-08
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-08-16
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-13
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Not Valid
Evaluation_Reason_3      Age: Too Young
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2027-01-08
Past_Due_Date            2027-03-07
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 of the Pneumococcal 20 vaccine is administered to a child at 14 weeks- 5 days, that the dose is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2027/01/08`, past due `2027/03/07`.

### 2013-0591

CDC row, every populated column:

```
CDC_Test_ID              2013-0591
Test_Case_Name           Dose # 3 PCV 20 at age 14 weeks-4 days.
DOB                      2026-07-07
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-08-15
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-12
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Forecast_#               4
Earliest_Date            2027-07-07
Recommended_Date         2027-07-07
Past_Due_Date            2027-12-04
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 of the Pneumococcal 20 vaccine is administered to a child at 14 weeks- 4 days, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2027/07/07`, recommended `2027/07/07`, past due `2027/12/04`.

### 2013-0592

CDC row, every populated column:

```
CDC_Test_ID              2013-0592
Test_Case_Name           Dose # 3 PCV 15 at age 14 weeks
DOB                      2026-07-03
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-08-14
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-11
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Forecast_#               4
Earliest_Date            2027-07-03
Recommended_Date         2027-07-03
Past_Due_Date            2027-11-30
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 of the Pneumococcal 15 vaccine is administered to a child at 14 weeks, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2027/07/03`, recommended `2027/07/03`, past due `2027/11/30`.

### 2013-0593

CDC row, every populated column:

```
CDC_Test_ID              2013-0593
Test_Case_Name           Dose # 3 PCV 20 at 6 mo.
DOB                      2026-04-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-06-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-08-09
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Forecast_#               4
Earliest_Date            2027-04-09
Recommended_Date         2027-04-09
Past_Due_Date            2027-09-05
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Recommended
Date_Added               2013-01-01
Date_Updated             2025-10-10
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Vaccination history and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v4.34 - Updated the CVX Code in dose #3 from PCV 13 to PCV20 to reflect recommendations per ACIP guidance that PCV20 is now authorized as a vaccine for children.
v1.0 - Initial test case
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 of the Pneumococcal 20 vaccine is administered to a child at 6 months, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2027/04/09`, recommended `2027/04/09`, past due `2027/09/05`.

### 2013-0594

CDC row, every populated column:

```
CDC_Test_ID              2013-0594
Test_Case_Name           Mixed vaccines: dose # 1 PCV 7 at 6 mo; # 2 PCV 13 at 8 mo; # 3 PCV 13 at 12 months.  Series complete.
DOB                      2010-03-04
gender                   F
Series_Status            Complete
Date_Administered_1      2010-09-04
Vaccine_Name_1           PREVNAR 7
CVX_1                    100
MVX_1                    WAL
Evaluation_Status_1      Valid
Date_Administered_2      2010-11-04
Vaccine_Name_2           PREVNAR 13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2011-03-04
Vaccine_Name_3           PREVNAR 13
CVX_3                    133
MVX_3                    PFR
Evaluation_Status_3      Valid
Vaccine_Group            PCV
Assessment_Date          2011-03-04
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       1.0
General_Description      This test case describes when dose #1 of PCV 7 is administered at 6 months, dose #2 of PCV 13 is administered at 8 months, and dose #3 of PCV 13 is administered at 12 months, that the doses are considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0595

CDC row, every populated column:

```
CDC_Test_ID              2013-0595
Test_Case_Name           Mixed vaccines: dose # 1 PCV 7 at 7 mo; # 2 PCV 7 at 8 mo; #3 PCV 13 at 12 months.  Series complete.
DOB                      2009-06-01
gender                   F
Series_Status            Complete
Date_Administered_1      2010-01-01
Vaccine_Name_1           PREVNAR 7
CVX_1                    100
MVX_1                    WAL
Evaluation_Status_1      Valid
Date_Administered_2      2010-02-01
Vaccine_Name_2           PREVNAR 7
CVX_2                    100
MVX_2                    WAL
Evaluation_Status_2      Valid
Date_Administered_3      2010-06-01
Vaccine_Name_3           PREVNAR 13
CVX_3                    133
MVX_3                    PFR
Evaluation_Status_3      Valid
Vaccine_Group            PCV
Assessment_Date          2010-06-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        Minor typo in test case name corrected.
Changed_In_Version       1.1
General_Description      This test case describes when dose #1 of PCV 7 is administered at 7 months, dose #2 of PCV 13 is administered at 8 months, and dose #3 of PCV 13 is administered at 12 months, that the doses are considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0597

CDC row, every populated column:

```
CDC_Test_ID              2013-0597
Test_Case_Name           Dose # 1 PCV 20 at 6 mo; # 2 at 11 mo, # 3 at 12 mo
DOB                      2025-10-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-04-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Not Valid
Evaluation_Reason_3      Interval: too Soon
Forecast_#               3
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2027-03-08
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from invalid dose
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  PCV13 Lot Expiration Date was 09/30/2025.
V4.4 Updated the Evaluation test type from All valid doses: to Interval: Below Absolute Minimum
V1.2: At 12 Months of age and after the spacing must be 8 weeks or more.  Dose 3 was given on 12 Months, but wasn't spaced 8 weeks.  The forecast in this case remains unchanged.
Changed_In_Version       4.4
General_Description      This test case describes when dose #1 of PCV 20 is administered at 6 months, dose #2 of PCV 20 is administered at 11 months, and dose #3 of PCV 20 is administered at 12 months, that dose #3 is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2027/03/08`.

### 2013-0598

CDC row, every populated column:

```
CDC_Test_ID              2013-0598
Test_Case_Name           Dose # 4 PCV 15 at age 12 mo-5 days
DOB                      2025-10-14
gender                   F
Series_Status            Not complete
Date_Administered_1      2025-12-14
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-02-14
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-04-14
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           VAXNEUVANCE
CVX_4                    215
MVX_4                    MSD
Evaluation_Status_4      Not Valid
Evaluation_Reason_4      Age: Too Young
Forecast_#               4
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2027-03-13
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from invalid dose
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #4 of the PCV15 vaccine is administered at age 12 months - 5 days that the dose is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2027/03/13`.

### 2013-0599

CDC row, every populated column:

```
CDC_Test_ID              2013-0599
Test_Case_Name           Dose # 4 PCV 20 at age 12 months-4 days.  Series complete.
DOB                      2025-10-13
gender                   F
Series_Status            Complete
Date_Administered_1      2025-12-13
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-02-13
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-04-13
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #4 of the PCV20 vaccine is administered at age 12 months - 4 days that the dose is considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0600

CDC row, every populated column:

```
CDC_Test_ID              2013-0600
Test_Case_Name           Dose # 4 PCV 20 at 1 year.  Series complete.
DOB                      2025-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-12-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-02-09
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-04-09
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-10
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Vaccination history has been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v4.34 - Updated the CVX Code in dose #4 from PCV 13 to PCV20 to reflect recommendations per ACIP guidance that PCV20 is now authorized as a vaccine for children.
v1.0 - Initial test case
Changed_In_Version       4.45
General_Description      This test case describes when dose #4 of the PCV20 vaccine is administered at age 12 months that the dose is considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0601

CDC row, every populated column:

```
CDC_Test_ID              2013-0601
Test_Case_Name           4 doses of PCV 7, requires at least one higher - valent PCV vaccine.
DOB                      2009-06-01
gender                   F
Series_Status            Not complete
Date_Administered_1      2009-08-01
Vaccine_Name_1           PREVNAR 7
CVX_1                    100
MVX_1                    WAL
Evaluation_Status_1      Valid
Date_Administered_2      2009-10-01
Vaccine_Name_2           PREVNAR 7
CVX_2                    100
MVX_2                    WAL
Evaluation_Status_2      Valid
Date_Administered_3      2009-12-01
Vaccine_Name_3           PREVNAR 7
CVX_3                    100
MVX_3                    WAL
Evaluation_Status_3      Valid
Date_Administered_4      2010-07-01
Vaccine_Name_4           PREVNAR 7
CVX_4                    100
MVX_4                    WAL
Evaluation_Status_4      Valid
Forecast_#               5
Earliest_Date            2010-08-26
Recommended_Date         2010-08-26
Past_Due_Date            2010-08-26
Vaccine_Group            PCV
Assessment_Date          2010-07-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2026-08-03
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        v4.46: Updated the name and description areas to remove the reference to PCV13 vaccine.  
V1.3: Updated Eval and Forecast Test Type and adjusted the past due date to align with the earliest and recommended date per the subsequent dose recommendations of ACIP.
Changed_In_Version       4.46
General_Description      This test case describes when 4 doses of PCV 7 is administered that another dose of Pneumococcal is needed.
```

**cicada answers:** status `Not Complete`, forecast #`5`, earliest `2010/08/26`, recommended `2010/08/26`, past due `2010/08/26`.

### 2013-0602

CDC row, every populated column:

```
CDC_Test_ID              2013-0602
Test_Case_Name           Dose 1 invalid (age) as first of others
DOB                      2026-04-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-05-10
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Not Valid
Evaluation_Reason_1      Age: Too Young
Date_Administered_2      2026-07-24
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2026-11-06
Past_Due_Date            2026-12-06
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        v4.45 CVX Codes have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the first dose of the Pneumococcal vaccine is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2026/11/06`, past due `2026/12/06`.

### 2013-0603

CDC row, every populated column:

```
CDC_Test_ID              2013-0603
Test_Case_Name           Dose 2 invalid (age) in midst of others.
DOB                      2026-05-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-06-18
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-07-13
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Not Valid
Evaluation_Reason_2      Age: Too Young
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2026-11-09
Past_Due_Date            2027-01-05
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 CVX Codes of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/330/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the second dose of the Pneumococcal vaccine is  not valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2026/11/09`, past due `2027/01/05`.

### 2013-0604

CDC row, every populated column:

```
CDC_Test_ID              2013-0604
Test_Case_Name           Dose # 3 invalid (age) in midst of others.   Four valid doses not required in this scenario.
DOB                      2025-09-27
gender                   F
Series_Status            Complete
Date_Administered_1      2025-11-07
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2025-12-04
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2025-12-15
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Not Valid
Evaluation_Reason_3      Age: Too Young
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 CVX Codes of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the third dose of the Pneumococcal vaccine is  not valid.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0605

CDC row, every populated column:

```
CDC_Test_ID              2013-0605
Test_Case_Name           Dose 1 to dose 2 interval 28-5 days.
DOB                      2026-07-16
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-09-16
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Not Valid
Evaluation_Reason_2      Interval: too Soon
Forecast_#               2
Earliest_Date            2026-11-06
Recommended_Date         2026-11-16
Past_Due_Date            2027-01-12
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 CVX Codes of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the interval between dose #1 and dose #2 of the Pnuemococal vaccine is 28 - 5 days that the second dose is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/06`, recommended `2026/11/16`, past due `2027/01/12`.

### 2013-0606

CDC row, every populated column:

```
CDC_Test_ID              2013-0606
Test_Case_Name           Dose 1 to dose 2 interval 28-4 days
DOB                      2026-07-15
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-09-15
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2027-01-15
Past_Due_Date            2027-03-14
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 CVX Codes of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 and dose #2 of the Pneumococcal 20 vaccine is administered at 28 - 4 days that the second dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2027/01/15`, past due `2027/03/14`.

### 2013-0607

CDC row, every populated column:

```
CDC_Test_ID              2013-0607
Test_Case_Name           Dose # 1 PCV 20 at age 6 weeks-4 days
DOB                      2026-09-01
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-11-10
Recommended_Date         2027-01-01
Past_Due_Date            2027-02-28
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 20 vaccine is administered at 6 weeks - 4 days that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/10`, recommended `2027/01/01`, past due `2027/02/28`.

### 2013-0608

CDC row, every populated column:

```
CDC_Test_ID              2013-0608
Test_Case_Name           Dose 1 PCV 20 to dose 2 interval 28 days
DOB                      2026-07-11
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-09-11
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2027-01-11
Past_Due_Date            2027-03-10
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 to dose #2 of the Pneumococcal 20 vaccine is administered at an interval of 28 days, that the second dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2027/01/11`, past due `2027/03/10`.

### 2013-0609

CDC row, every populated column:

```
CDC_Test_ID              2013-0609
Test_Case_Name           Dose 2 to dose 3  interval  28-5 days
DOB                      2026-05-16
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-07-16
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-16
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Not Valid
Evaluation_Reason_3      Interval: too Soon
Forecast_#               3
Earliest_Date            2026-11-06
Recommended_Date         2026-11-16
Past_Due_Date            2027-01-12
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 CVX Codes and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 to dose #3 of the Pneumococcal 20 vaccine is administered at 28-5 days that dose #3 is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2026/11/06`, recommended `2026/11/16`, past due `2027/01/12`.

### 2013-0610

CDC row, every populated column:

```
CDC_Test_ID              2013-0610
Test_Case_Name           Dose 2 to dose 3 PCV 15 interval 28-4 days
DOB                      2026-04-15
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-06-15
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-15
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Forecast_#               4
Earliest_Date            2027-04-15
Recommended_Date         2027-04-15
Past_Due_Date            2027-09-11
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 to dose #3 of the Pneumococcal 15 vaccine is administered at an interval of 28-4 days that dose #3 is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2027/04/15`, recommended `2027/04/15`, past due `2027/09/11`.

### 2013-0611

CDC row, every populated column:

```
CDC_Test_ID              2013-0611
Test_Case_Name           Dose 2 to dose 3 PCV 20 interval 28 days
DOB                      2026-04-11
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-06-11
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-09-11
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Forecast_#               4
Earliest_Date            2027-04-11
Recommended_Date         2027-04-11
Past_Due_Date            2027-09-07
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #2 to dose #3 of the Pnuemococcal vaccine is administered at an interval of 28 days that dose #3 is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2027/04/11`, recommended `2027/04/11`, past due `2027/09/07`.

### 2013-0612

CDC row, every populated column:

```
CDC_Test_ID              2013-0612
Test_Case_Name           Dose 3 PCV 20 to dose 4 interval 8 weeks-5 days
DOB                      2025-09-19
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-03-19
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-07-19
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-08-19
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Not Valid
Evaluation_Reason_4      Interval: too Soon
Forecast_#               4
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2027-02-15
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from invalid dose
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 to dose #4 of the Pneumococcal 20 vaccine is administered at an interval of 8 weeks -5 days that dose #4 is not valid.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2027/02/15`.

### 2013-0613

CDC row, every populated column:

```
CDC_Test_ID              2013-0613
Test_Case_Name           Dose 3 PCV 20 to dose 4 interval 8 wks-4 days.  Series complete.
DOB                      2025-09-18
gender                   F
Series_Status            Complete
Date_Administered_1      2026-03-18
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-07-18
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-08-18
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 to dose #4 of the Pneumococcal 20 vaccine is administered at an interval of 8 weeks -4 days that dose #4 is considered to be valid. The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0614

CDC row, every populated column:

```
CDC_Test_ID              2013-0614
Test_Case_Name           Dose 3 PCV 20 to dose 4 interval 8 weeks.  Series complete.
DOB                      2025-09-14
gender                   F
Series_Status            Complete
Date_Administered_1      2026-03-14
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-07-14
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-08-14
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #3 to dose #4 of the Pneumococcal 20 vaccine is administered at an interval of 8 weeks that dose #4 is considered to be valid. The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0615

CDC row, every populated column:

```
CDC_Test_ID              2013-0615
Test_Case_Name           Invalid dose 2 (interval) in midst of others
DOB                      2025-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-11-26
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2025-12-19
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Not Valid
Evaluation_Reason_2      Interval: too Soon
Date_Administered_3      2026-04-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 CVX Codes of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the second dose of the Pneumococcal vaccine is not valid, but the patient is still complete since the last was after 12 months and 8 weeks from the previous dose.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0616

CDC row, every populated column:

```
CDC_Test_ID              2013-0616
Test_Case_Name           Invalid dose 3 (interval) in midst of others
DOB                      2025-09-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-01-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-04-17
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-05-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Not Valid
Evaluation_Reason_3      Interval: too Soon
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 CVX Code and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the third dose of the Pneumococcal 20 vaccine is not valid, but the patient is still complete since the last dose was after 12 months of age and 8 weeks since the previous dose.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0617

CDC row, every populated column:

```
CDC_Test_ID              2013-0617
Test_Case_Name           Invalid dose 4 (interval) in midst of others
DOB                      2025-07-21
gender                   F
Series_Status            Complete
Date_Administered_1      2025-09-21
Vaccine_Name_1           Pneumococcal conjugate PCV15, polysaccharide CRM197 conjugate, adjuvant, PF
CVX_1                    215
Evaluation_Status_1      Valid
Date_Administered_2      2026-01-21
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-07-11
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Date_Administered_4      2026-08-11
Vaccine_Name_4           VAXNEUVANCE
CVX_4                    215
MVX_4                    MSD
Evaluation_Status_4      Not Valid
Evaluation_Reason_4      Interval: too Soon
Date_Administered_5      2026-10-06
Vaccine_Name_5           VAXNEUVANCE
CVX_5                    215
MVX_5                    MSD
Evaluation_Status_5      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.45 CVX Code and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the fourth dose of the Pneumococcal 15 vaccine is not valid.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0618

CDC row, every populated column:

```
CDC_Test_ID              2013-0618
Test_Case_Name           Dose # 1 PCV 20 at age 6 weeks
DOB                      2026-08-28
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-11-06
Recommended_Date         2026-12-28
Past_Due_Date            2027-02-24
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when the dose #1 of the Pneumococcal 20 vaccine is administered at age 6 weeks, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/06`, recommended `2026/12/28`, past due `2027/02/24`.

### 2013-0619

CDC row, every populated column:

```
CDC_Test_ID              2013-0619
Test_Case_Name           4 doses of PCV 7 and 1 dose of PCV 13=series complete
DOB                      2008-06-06
gender                   F
Series_Status            Complete
Date_Administered_1      2008-08-06
Vaccine_Name_1           PREVNAR 7
CVX_1                    100
MVX_1                    WAL
Evaluation_Status_1      Valid
Date_Administered_2      2008-10-06
Vaccine_Name_2           PREVNAR 7
CVX_2                    100
MVX_2                    WAL
Evaluation_Status_2      Valid
Date_Administered_3      2008-12-06
Vaccine_Name_3           PREVNAR 7
CVX_3                    100
MVX_3                    WAL
Evaluation_Status_3      Valid
Date_Administered_4      2009-12-06
Vaccine_Name_4           PREVNAR 7
CVX_4                    100
MVX_4                    WAL
Evaluation_Status_4      Valid
Date_Administered_5      2012-03-05
Vaccine_Name_5           PREVNAR 13
CVX_5                    133
MVX_5                    PFR
Evaluation_Status_5      Valid
Vaccine_Group            PCV
Assessment_Date          2012-03-05
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        The fourth dose of PCV7 was marked as Not Valid.  In fact this was a valid administration.  The PCV13 which followed completed the series. V1.3 updated Evaluation Test Type
Changed_In_Version       1.3
General_Description      This test case describes when 4 doses of the PCV 7 vaccine and 1 dose of the PCV13 vaccine has been administered that the doses are considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2013-0622

CDC row, every populated column:

```
CDC_Test_ID              2013-0622
Test_Case_Name           Dose # 1 PCV 15 at age 2 months
DOB                      2026-08-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-11-06
Recommended_Date         2026-12-09
Past_Due_Date            2027-02-05
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Recommended
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 15 vaccine is administered at age 2 months, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/06`, recommended `2026/12/09`, past due `2027/02/05`.

### 2013-0624

CDC row, every populated column:

```
CDC_Test_ID              2013-0624
Test_Case_Name           Dose # 1 PCV 20 at age 11 months
DOB                      2025-11-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-11-06
Recommended_Date         2026-11-06
Past_Due_Date            2026-11-06
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 20 vaccine is administered at age 11 months, that the dose is considered to be valid, but the patient is now on the catch-up schedule.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/06`, recommended `2026/11/06`, past due `2026/11/06`.

### 2013-0625

CDC row, every populated column:

```
CDC_Test_ID              2013-0625
Test_Case_Name           Dose # 1 PCV 20 at age 12 months
DOB                      2025-10-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2026-12-04
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v1.1 Past Due Date was incorrect.  Should be in alignment with the earliest and recommended.  Child is in catch-up schedule.
Changed_In_Version       4.45
General_Description      This test case describes when dose #1 of the Pneumococcal 20 vaccine is administered at age 12 months, that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2026/12/04`.

### 2015-0021

CDC row, every populated column:

```
CDC_Test_ID              2015-0021
Test_Case_Name           Pneumococcal: Patient has received PCV13 and PPSV23
DOB                      1960-10-03
gender                   F
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PNEUMOVAX 23
CVX_2                    33
MVX_2                    MSD
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2025-10-01
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        New test case for version 2.0 which expanded scope into Adult recommendations. Update due to  MMWR (9/4/2015 / Vol.64 / No. 34) changing the minimal and recommended interval from PCV13 to PPSV23 in adults 65+ from 6-12 months to 1 year.
Changed_In_Version       1.0
General_Description      This test case describes the assessment of a patient > age 65 years with a history of PCV13 and PPSV23 vaccine, that no additional doses are recommended.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2015-0022

CDC row, every populated column:

```
CDC_Test_ID              2015-0022
Test_Case_Name           Adult Patient has received PCV13 but has no history of PPSV23
DOB                      1960-10-01
gender                   F
Series_Status            Not complete
Date_Administered_1      2025-02-03
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-02-03
Recommended_Date         2026-02-03
Vaccine_Group            PCV
Assessment_Date          2025-10-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.45 Test case has been updated to be locked in time per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer.  Last PCV13 Lot Expiration Date was 09/30/2025.
v1.0 New test case for version 2.0 which expanded scope into Adult recommendations. Update due to  MMWR (9/4/2015 / Vol.64 / No. 34) changing the minimal and recommended interval from PCV13 to PPSV23 in adults 65+ from 6-12 months to 1 year.
Changed_In_Version       4.45
General_Description      This test case describes the assessment of a patient age 65 years with a history of PCV13 vaccine, but no history of the PPSV23 vaccine.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2015-0023

CDC row, every populated column:

```
CDC_Test_ID              2015-0023
Test_Case_Name           Adult Patient has received PPSV23 at age 65 but has no history of PCV.
DOB                      1961-09-23
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PNEUMOVAX 23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2027-10-09
Recommended_Date         2027-10-09
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2022-01-31
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.19 Test case update per the new PCV recommendation (Jan 2022, MMWR) for healthy individuals >-65 years.
v4.2 Test case updated per the new PCV recommendation (June 2019, ACIP Meeting) for healthy individuals >- 65 years.
Changed_In_Version       4.19
General_Description      This test case describes when a patient age 65 years with a history of PCV23 vaccine, but has not received a PCV vaccine that one should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2019-0008

CDC row, every populated column:

```
CDC_Test_ID              2019-0008
Test_Case_Name           Adult Patient 65 years with no history of Pneumococcal vaccine
DOB                      1961-10-09
gender                   M
Series_Status            Not complete
Forecast_#               1
Earliest_Date            2011-10-09
Recommended_Date         2011-10-09
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     No Doses Administered
Date_Added               2019-07-02
Date_Updated             2024-11-07
Forecast_Test_Type       Recommended based on age
Reason_For_Change        V.40: Updated forecast for this patient to reflect 50 years of age following ACIP vote in October 2024
V4.27: Revived test case for updated Pneumococcal recommendations for those 65 years and older.
Changed_In_Version       4.40
General_Description      This test cases describes when an adult patient 65 years of age or older with no known history of Pneumococcal vaccine that a dose should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2019-0009

CDC row, every populated column:

```
CDC_Test_ID              2019-0009
Test_Case_Name           Adult Patient 65 years with a dose of PPSV23 vaccine and PCV
DOB                      1960-10-09
gender                   M
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           pneumococcal polysaccharide PPV23
CVX_1                    33
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           Pneumococcal conjugate PCV20, polysaccharide CRM197 conjugate, adjuvant, PF
CVX_2                    216
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2019-07-02
Date_Updated             2024-11-07
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        4.19 - Updated test case title and dose to reflect description per the new MMWR 1/2022.
Changed_In_Version       4.19
General_Description      This test cases describes when an adult patient age 65 years has received a dose of PPSV23 vaccine, and  a dose of PCV that no additional doses should be forecast.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0003

CDC row, every populated column:

```
CDC_Test_ID              2022-0003
Test_Case_Name           Adult Patient 65 years has received PCV15
DOB                      1961-10-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           Pneumococcal conjugate PCV15, polysaccharide CRM197 conjugate, adjuvant, PF
CVX_1                    215
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2027-10-09
Recommended_Date         2027-10-09
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2022-01-31
Forecast_Test_Type       Recommended based on interval
Changed_In_Version       4.19
General_Description      This test case describes when a patient has received PCV15, that a dose of PPSV should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0004

CDC row, every populated column:

```
CDC_Test_ID              2022-0004
Test_Case_Name           Adult Patient 65 years has received PCV20
DOB                      1961-10-09
gender                   M
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           Pneumococcal conjugate PCV20, polysaccharide CRM197 conjugate, adjuvant, PF
CVX_1                    216
Evaluation_Status_1      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2022-01-31
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.19
General_Description      This test case describes when a patient has received PCV20, that no additional doses should be forecast.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0010

CDC row, every populated column:

```
CDC_Test_ID              2022-0010
Test_Case_Name           Adult Patient 66 years has received PCV13 and PCV20
DOB                      1960-10-09
gender                   M
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2022-03-01
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.21
General_Description      This test case describes when a patient has received PCV20 (due to provider not having PPSV23 vaccine in stock) after a previous dose of PCV13, that the dose is valid.  No additional doses should be forecast.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0011

CDC row, every populated column:

```
CDC_Test_ID              2022-0011
Test_Case_Name           Adult Patient 66 years has received PCV15 and PCV20
DOB                      1960-10-09
gender                   M
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2022-03-01
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.21
General_Description      This test case describes when a patient has received PCV20 (due to provider not having PPSV23 vaccine in stock) after a previous dose of PCV15, that the dose is valid.  No additional doses should be forecast.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0012

CDC row, every populated column:

```
CDC_Test_ID              2022-0012
Test_Case_Name           Adult Patient 66 years has received PCV15 and PPSV
DOB                      1960-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           Pneumococcal conjugate PCV15, polysaccharide CRM197 conjugate, adjuvant, PF
CVX_1                    215
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PNEUMOVAX 23
CVX_2                    33
MVX_2                    MSD
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2022-04-04
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.22
General_Description      This test case describes when a patient has been administered a dose of PCV15 and a dose of PPSV that the doses are valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0072

CDC row, every populated column:

```
CDC_Test_ID              2022-0072
Test_Case_Name           Dose # 1 PCV15 at age 18 months
DOB                      2025-04-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-12-04
Recommended_Date         2026-12-04
Past_Due_Date            2026-12-04
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2013-01-01
Date_Updated             2022-09-15
Forecast_Test_Type       Recommended based on minimum interval from previous dose (catch-up)
Changed_In_Version       4.27
General_Description      This test case describes when dose #1 of the PCV15 vaccine is administered at age 18 months that the dose is considered to be valid and the patient is on a catch-up schedule.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/12/04`, recommended `2026/12/04`, past due `2026/12/04`.

### 2022-0073

CDC row, every populated column:

```
CDC_Test_ID              2022-0073
Test_Case_Name           Dose # 4 PCV15 at 1 year.  Series complete.
DOB                      2025-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-12-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-02-09
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-04-09
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           VAXNEUVANCE
CVX_4                    215
MVX_4                    MSD
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.27
General_Description      This test case describes when dose #4 of the PCV15 vaccine is administered at age 12 months that the dose is considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2022-0074

CDC row, every populated column:

```
CDC_Test_ID              2022-0074
Test_Case_Name           Dose # 1 PCV15 at age 6 weeks-4 days
DOB                      2026-09-01
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-11-10
Recommended_Date         2027-01-01
Past_Due_Date            2027-02-28
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2022-09-15
Forecast_Test_Type       Recommended based on age
Changed_In_Version       4.27
General_Description      This test case describes when dose #1 of the PCV15 vaccine is administered at 6 weeks - 4 days that the dose is considered to be valid.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/10`, recommended `2027/01/01`, past due `2027/02/28`.

### 2023-0001

CDC row, every populated column:

```
CDC_Test_ID              2023-0001
Test_Case_Name           Adult Patient has received one PPSV23 one dose of PCV 13, and one dose of PCV15
DOB                      1956-01-09
gender                   M
Series_Status            Complete
Date_Administered_1      2021-01-09
Vaccine_Name_1           PNEUMOVAX 23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2021-10-09
Vaccine_Name_2           PREVNAR 13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2023-04-03
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.30
General_Description      This test case describes when a patient has been administered a dose of PPSV23, PCV 13, and one dose of PCV15, that no additional doses should be forecast.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-0002

CDC row, every populated column:

```
CDC_Test_ID              2023-0002
Test_Case_Name           Adult Patient has received PCV13 and PPSV23 and PCV20 at five years later
DOB                      1955-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2020-10-09
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2021-10-09
Vaccine_Name_2           PNEUMOVAX 23
CVX_2                    33
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-10-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2015-06-23
Date_Updated             2023-04-03
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.30
General_Description      This test case describes that when a patient is greater than or equal to age 65 years with a history of PCV13, PPSV23 and a dose of PCV 20 at 5 years after the previous dose, that no additional doses are recommended.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-0025

CDC row, every populated column:

```
CDC_Test_ID              2023-0025
Test_Case_Name           Dose #1,#2, and #3 PCV15 Dose # 4 PCV20 at 12 months.  Series complete.
DOB                      2025-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-12-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-02-09
Vaccine_Name_2           VAXNEUVANCE
CVX_2                    215
MVX_2                    MSD
Evaluation_Status_2      Valid
Date_Administered_3      2026-04-09
Vaccine_Name_3           VAXNEUVANCE
CVX_3                    215
MVX_3                    MSD
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.34
General_Description      This test case describes when a patient that is 12 months of age and is administered dose #1, dose#2, and dose #3 as PCV15 and dose #4 administered as PCV20 vaccine that the doses are considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-0026

CDC row, every populated column:

```
CDC_Test_ID              2023-0026
Test_Case_Name           Dose # 1 PCV 20 at age 6 weeks-4 days
DOB                      2026-09-01
gender                   M
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2026-11-10
Recommended_Date         2027-01-01
Past_Due_Date            2027-02-28
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Absolute Minimum
Date_Added               2013-01-01
Date_Updated             2023-11-27
Forecast_Test_Type       Recommended based on age
Changed_In_Version       4.34
General_Description      This test case describes when a child is administered the first dose of a Pneumococcal vaccine as PCV20 at 6 weeks - 4 days that the dose is considered to be valid.  Another dose should be forecast.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2026/11/10`, recommended `2027/01/01`, past due `2027/02/28`.

### 2023-0027

CDC row, every populated column:

```
CDC_Test_ID              2023-0027
Test_Case_Name           Patient is a child with four doses of PCV20.  Series complete.
DOB                      2025-10-09
gender                   M
Series_Status            Complete
Date_Administered_1      2025-12-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-02-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2026-04-09
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Date_Administered_4      2026-10-09
Vaccine_Name_4           PREVNAR 20
CVX_4                    216
MVX_4                    PFR
Evaluation_Status_4      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     Age: At Minimum
Date_Added               2013-01-01
Date_Updated             2025-11-04
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.34
General_Description      This test case describes when a patient that is less than 12 months and has been administered four doses of PCV20  that the doses are considered to be valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0062

CDC row, every populated column:

```
CDC_Test_ID              2024-0062
Test_Case_Name           Adult Patient 67 years with a dose of PCV21
DOB                      1959-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           CAPVAXIVE
CVX_1                    327
MVX_1                    MSD
Evaluation_Status_1      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2024-08-07
Date_Updated             2024-08-23
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.39
General_Description      This test case describes when a patient that is 67 years old and has been administered a dose of the PCV 21 vaccine that the dose is valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0063

CDC row, every populated column:

```
CDC_Test_ID              2024-0063
Test_Case_Name           Adult Patient 68 years with a dose of PPSV23 and PCV21
DOB                      1958-10-09
gender                   M
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           PNEUMOVAX 23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           CAPVAXIVE
CVX_2                    327
MVX_2                    MSD
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2024-08-07
Date_Updated             2024-08-23
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.39
General_Description      This test case describes when a patient that is 68 years old has been administered a dose of the PPSV23 vaccine and a dose of the PCV 21 vaccine that the doses are valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0064

CDC row, every populated column:

```
CDC_Test_ID              2024-0064
Test_Case_Name           Adult Patient 80 years with a dose of PCV15 and PCV21.
DOB                      1946-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           CAPVAXIVE
CVX_2                    327
MVX_2                    MSD
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2024-08-07
Date_Updated             2024-08-23
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.39
General_Description      This test case describes when a patient that is 80 years old has been administered a dose of the PCV15 and a dose of PCV 21 vaccine that the doses are valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0082

CDC row, every populated column:

```
CDC_Test_ID              2024-0082
Test_Case_Name           Patient is 50 years of age and has not been administered a dose of the Pneumococcal vaccine.
DOB                      1976-10-09
gender                   F
Series_Status            Not complete
Forecast_#               1
Earliest_Date            2026-10-09
Recommended_Date         2026-10-09
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     No doses administered
Date_Added               2024-10-30
Date_Updated             2024-11-07
Forecast_Test_Type       Recommended based on age
Changed_In_Version       4.40
General_Description      This test case describes when a patient that is 50 years old and has not been administered a dose of the PCV vaccine, that a dose should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0083

CDC row, every populated column:

```
CDC_Test_ID              2024-0083
Test_Case_Name           Patient is 50 years of age and has been administered a dose of the Pneumococcal vaccine (PCV20)
DOB                      1976-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           PREVNAR 20
CVX_1                    216
MVX_1                    PFR
Evaluation_Status_1      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid Test
Date_Added               2024-10-30
Date_Updated             2024-11-07
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.40
General_Description      This test case describes when a patient that is 50 years of age and has been administered a dose of the Pneumococcal vaccine (PCV 20), that the dose is valid.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0084

CDC row, every populated column:

```
CDC_Test_ID              2024-0084
Test_Case_Name           Patient is 55 years of age and has been administered a dose of the Pneumococcal vaccine (PCV 21)
DOB                      1971-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           CAPVAXIVE
CVX_1                    327
MVX_1                    MSD
Evaluation_Status_1      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid Test
Date_Added               2024-10-30
Date_Updated             2024-11-07
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.40
General_Description      This test case describes when a patient that is 55 years of age and has been administered a dose of the Pneumococcal vaccine (PCV 21), that the dose is valid.  Series is complete
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0102

CDC row, every populated column:

```
CDC_Test_ID              2024-0102
Test_Case_Name           Patient is 47 years of age and was administered a previous dose of PPSV23
DOB                      1979-02-09
gender                   F
Series_Status            Not complete
Date_Administered_1      2026-02-09
Vaccine_Name_1           PNEUMOVAX 23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2029-02-09
Recommended_Date         2029-02-09
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2024-12-10
Date_Updated             2024-12-12
Forecast_Test_Type       Recommended based on age
Changed_In_Version       4.41
General_Description      This test case describes when a patient that is 47 years of age and was administered a previous dose of PPSV23 that the dose is valid.  Another dose should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0001

CDC row, every populated column:

```
CDC_Test_ID              2025-0001
Test_Case_Name           Patient is 55 years of age and has been administered a dose of the Pneumococcal vaccine (PCV15)
DOB                      1971-09-24
gender                   M
Series_Status            Not complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2027-10-09
Recommended_Date         2027-10-09
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-01-15
Date_Updated             2025-01-21
Forecast_Test_Type       Recommend based on interval
Changed_In_Version       4.42
General_Description      This test case describes when a patient that is 55 years of age and has been administered a dose of the Pneumococcal (PCV15) vaccine, that the dose is valid.  Another dose should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0002

CDC row, every populated column:

```
CDC_Test_ID              2025-0002
Test_Case_Name           Patient is 55 years of age and has been administered two doses of the Pneumococcal vaccine (PCV15 & PPSV23)
DOB                      1971-09-24
gender                   M
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PNEUMOVAX 23
CVX_2                    33
MVX_2                    MSD
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-01-15
Date_Updated             2025-01-21
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.42
General_Description      This test case describes when a patient that is 55 years of age and has been administered two doses of the Pneumococcal (PCV15 and PPSV23) vaccine, that the doses are valid. The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0003

CDC row, every populated column:

```
CDC_Test_ID              2025-0003
Test_Case_Name           Patient is 52 years of age and has been administered two doses of the Pneumococcal vaccine (PCV15 & PCV21))
DOB                      1974-10-09
gender                   F
Series_Status            Complete
Date_Administered_1      2025-10-09
Vaccine_Name_1           VAXNEUVANCE
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           CAPVAXIVE
CVX_2                    327
MVX_2                    MSD
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-01-15
Date_Updated             2025-01-21
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.42
General_Description      This test case describes when a patient that is 52 years of age and has been administered two doses of the Pneumococcal (PCV 15 & PCV21) vaccine, that the doses are valid.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0004

CDC row, every populated column:

```
CDC_Test_ID              2025-0004
Test_Case_Name           Patient is 53 years of age and has been administered a previous dose of PCV13 vaccine
DOB                      1972-06-16
gender                   F
Series_Status            Not complete
Date_Administered_1      2024-10-02
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2025-10-02
Recommended_Date         2025-10-02
Vaccine_Group            PCV
Assessment_Date          2025-09-30
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-01-15
Date_Updated             2025-10-09
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.45 Test case name, CVX Code, and description of test case have been updated per the discontinuation of the PCV13 vaccine announced on January 23, 2024, by Pfizer. Last PCV13 Lot Expiration Date was 09/30/2025. Test case has been locked in time so the PCV13 will always happen before 09/30/2025.
Changed_In_Version       4.45
General_Description      This test case describes when a patient that is currently 53 years of age and has been administered a previous dose of PCV13 vaccine, that the dose is valid.  Another dose should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0005

CDC row, every populated column:

```
CDC_Test_ID              2025-0005
Test_Case_Name           Patient is 54 years of age and has been administered two doses of Pneumococcal (PCV13 and a dose of PCV20)  vaccine
DOB                      1972-08-02
gender                   M
Series_Status            Complete
Date_Administered_1      2022-10-09
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2026-10-09
Vaccine_Name_2           PREVNAR 20
CVX_2                    216
MVX_2                    PFR
Evaluation_Status_2      Valid
Vaccine_Group            PCV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-01-15
Date_Updated             2025-01-23
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.42
General_Description      This test case describes when a patient that is 54 years of age has been administered two doses of Pneumococcal (PCV13 & PCV 20), that the doses are valid.  Series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0036

CDC row, every populated column:

```
CDC_Test_ID              2025-0036
Test_Case_Name           Dose 1 of PCV 13 at 2 months
DOB                      2023-06-04
gender                   M
Series_Status            Not complete
Date_Administered_1      2023-08-04
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Forecast_#               2
Earliest_Date            2023-09-01
Recommended_Date         2023-10-04
Past_Due_Date            2023-12-01
Vaccine_Group            PCV
Assessment_Date          2023-08-04
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-10-09
Date_Updated             2025-10-10
Forecast_Test_Type       Recommended based on age
Changed_In_Version       4.45
General_Description      This test case describes when a child was administered a dose of PCV13 (historically) at 2 months of age that the dose was valid.  Another dose should be forecast.
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2023/09/01`, recommended `2023/10/04`, past due `2023/12/01`.

### 2025-0037

CDC row, every populated column:

```
CDC_Test_ID              2025-0037
Test_Case_Name           Dose #1 and 2 PCV13 at 2 and 4 months with Dose #3 PCV20 at 6 months
DOB                      2025-03-29
gender                   M
Series_Status            Not complete
Date_Administered_1      2025-05-29
Vaccine_Name_1           PREVNAR 13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Date_Administered_2      2025-07-29
Vaccine_Name_2           PREVNAR 13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Date_Administered_3      2025-09-29
Vaccine_Name_3           PREVNAR 20
CVX_3                    216
MVX_3                    PFR
Evaluation_Status_3      Valid
Forecast_#               4
Earliest_Date            2026-03-29
Recommended_Date         2026-03-29
Past_Due_Date            2026-08-25
Vaccine_Group            PCV
Assessment_Date          2025-09-29
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-10-09
Date_Updated             2025-10-10
Forecast_Test_Type       Recommended based on age
Changed_In_Version       4.45
General_Description      This test case describes when a child was administered two valid doses of PCV13 (historically), and the third dose as PCV20 at an interval of 6 months that the doses were valid.  Another dose should be forecast.
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2026/03/29`, recommended `2026/03/29`, past due `2026/08/25`.

### 2023-0020

CDC row, every populated column:

```
CDC_Test_ID              2023-0020
Test_Case_Name           Patient is 60 years of age and has been administered a RSV (Arexvy) vaccine dose
DOB                      1966-09-06
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           Arexvy
CVX_1                    303
MVX_1                    SKB
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2023-06-12
Date_Updated             2025-07-15
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.32
General_Description      This test case describes when a patient that is 60 years or older and has been administered a dose of the RSV vaccine, that the dose is valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-0029

CDC row, every populated column:

```
CDC_Test_ID              2023-0029
Test_Case_Name           Patient is a newborn and has received a dose of the RSV (Beyfortus) vaccine
DOB                      2026-08-10
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-02
Vaccine_Name_1           BEYFORTUS
CVX_1                    306
MVX_1                    PMC
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-10-02
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2023-06-12
Date_Updated             2026-09-17
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.47 Rolled test case Seasonal Recommendation Dates forward from 2025-2026 to 2026-2027.
v4.44 Rolled test case Seasonal Recommendation Dates forward from 2024-2025 to 2025-2026.
v4.37 Rolled test case Seasonal Recommendation Dates forward from 2023-2024 to 2024-2025.
Changed_In_Version       4.47
General_Description      This test case describes that when a patient that is a newborn infant and has been administered a dose of the RSV (Beyfortus) vaccine, that the dose is valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0012

CDC row, every populated column:

```
CDC_Test_ID              2024-0012
Test_Case_Name           Patient is 52 years of age and has been administered a RSV (Arexvy) vaccine dose
DOB                      1974-09-09
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           Arexvy
CVX_1                    303
MVX_1                    SKB
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2023-06-12
Date_Updated             2025-07-15
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        V4.40 Due to changes in the guidance where RSV vaccination is recommended for one singular lifetime regardless of when or why that dose was administered including pregnancy. Once a single dose is administered it can be considered valid. No further doses are recommended at this time.
v 4.35 This test case was turned off.
Changed_In_Version       4.40
General_Description      This test case describes when a patient that is 52 years of age and has been administered a dose of the RSV (Arexvy) vaccine, that the dose is valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0055

CDC row, every populated column:

```
CDC_Test_ID              2024-0055
Test_Case_Name           Patient is almost 75 years of age and hasn't been administered any doses of the RSV vaccine
DOB                      1951-11-09
gender                   F
Series_Status            Not complete
Forecast_#               1
Earliest_Date            2026-11-09
Recommended_Date         2026-11-09
Vaccine_Group            RSV
Assessment_Date          2026-10-09
Evaluation_Test_Type     No Doses: Forecast Test
Date_Added               2023-06-12
Date_Updated             2025-11-10
Forecast_Test_Type       Recommended based on age
Reason_For_Change        v4.45: Updated Forecast Dose Number from 0 to 1. 0 is illogical. A patient with no doses administered should have a forecast dose number of 1.
Changed_In_Version       4.45
General_Description      This test case describes that when a patient is an adult who is not 75 years or older and has not been administered a dose of the RSV vaccine, that a dose should be forecast.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0056

CDC row, every populated column:

```
CDC_Test_ID              2024-0056
Test_Case_Name           Patient is 75 years of age and has been administered a RSV (Arexvy) vaccine dose
DOB                      1951-09-06
gender                   M
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           Arexvy
CVX_1                    303
MVX_1                    SKB
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2023-06-12
Date_Updated             2024-08-05
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.38
General_Description      This test case describes when a patient that is 75 years or older and has been administered a dose of the RSV vaccine, that the dose is valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2024-0057

CDC row, every populated column:

```
CDC_Test_ID              2024-0057
Test_Case_Name           Patient is 80 years of age and has been administered a RSV (mResvia) vaccine dose
DOB                      1946-09-25
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           mRESVIA
CVX_1                    326
MVX_1                    MOD
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2023-06-12
Date_Updated             2024-08-05
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.38
General_Description      This test case describes when a patient that is 80 years or older and has been administered a dose of the RSV vaccine, that the dose is valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0008

CDC row, every populated column:

```
CDC_Test_ID              2025-0008
Test_Case_Name           Patient is a one-month-old infant who has been administered a dose of RSV (Clesrovimab) vaccine
DOB                      2026-10-02
gender                   F
Series_Status            Complete
Date_Administered_1      2026-11-02
Vaccine_Name_1           ENFLONSIA
CVX_1                    332
MVX_1                    MSD
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-11-02
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-07-03
Date_Updated             2026-09-17
Forecast_Test_Type       Not recommended: series complete
Reason_For_Change        v4.47 Rolled test case Seasonal Recommendation Dates forward from 2025-2026 to 2026-2027.
Changed_In_Version       4.47
General_Description      This test case describes when a patient is a one-month-old infant who has been administered a dose of the RSV vaccine (Clesrovimab), that the dose is valid.  The series is complete.
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0009

CDC row, every populated column:

```
CDC_Test_ID              2025-0009
Test_Case_Name           Patient is 49 years of age and has been administered a dose of the RSV (Abrysvo) vaccine
DOB                      1977-05-28
gender                   F
Series_Status            Complete
Date_Administered_1      2026-10-09
Vaccine_Name_1           ABRYSVO
CVX_1                    305
MVX_1                    PFR
Evaluation_Status_1      Valid
Vaccine_Group            RSV
Assessment_Date          2026-10-09
Evaluation_Test_Type     All Valid: Forecast Test
Date_Added               2025-07-15
Date_Updated             2025-07-17
Forecast_Test_Type       Not recommended: series complete
Changed_In_Version       4.44
General_Description      This test case describes when a patient that is 49 years of age and has been administered a dose of the RSV (Abrysvo) vaccine, that the dose is valid.  The series is complete.
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-0010

CDC row, every populated column:

```
CDC_Test_ID              2025-0010
Test_Case_Name           Patient is an infant who has been administered a dose of Abrysvo at 1 month of age
DOB                      2026-11-01
gender                   M
Series_Status            Not complete
Date_Administered_1      2026-12-01
Vaccine_Name_1           ABRYSVO
CVX_1                    305
MVX_1                    PFR
Evaluation_Status_1      Not Valid
Evaluation_Reason_1      Inadvertent Vaccine
Forecast_#               1
Earliest_Date            2026-12-01
Recommended_Date         2026-12-01
Vaccine_Group            RSV
Assessment_Date          2026-12-01
Evaluation_Test_Type     Inadvertent Vaccine
Date_Added               2025-07-15
Date_Updated             2026-09-17
Forecast_Test_Type       Recommended based on Interval from Inadvertent Vaccine
Reason_For_Change        v4.47 Rolled test case Seasonal Recommendation Dates forward from 2025-2026 to 2026-2027.
Changed_In_Version       4.47
General_Description      This test case describes when a patient that is 1 month old and has been administered a dose of the RSV (Abrysvo) vaccine, that the dose is not valid. Another dose should forecast.
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `2026/12/01`, recommended `2026/12/01`, past due `2026/12/01`.


## Underlying-conditions cases (v4.6 — predate the supporting data)

Source: `CDSi-underlying-conditions-test-cases-v4.6.xlsx`, sheet "Underlying Condition Test Cases".

### 2016-UC-0032

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0032
Test_Case_Name           MMR: Patient is a healthcare worker, born before 1957, has received one dose of the MMR vaccine.
DOB                      1955-08-12
Gender                   F
Observation_Code_1       055
Observation_Text_1       Health care personnel
Series_Status            Not Complete
Date_Administered_1      2015-04-30
Vaccine_Name_1           MMR
CVX_1                    03
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Forecast_#               2
Earliest_Date            2015-05-28
Recommended_Date         2015-05-28
Past_Due_Date            2021-05-27
Vaccine_Group            MMR
Assessment_Date          2015-04-30
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2015-06-23
Date_updated             2019-12-05
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        V4.1 added past due date
v 4.0 Updated to reflect that if a patient is a healthcare worker and has received one dose of the MMR vaccine that a second dose should be administered 4 weeks later. Added description.
Changed_In_Version       4.1
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2015/05/28`, recommended `2015/05/28`, past due `2015/05/28`.

### 2016-UC-0057

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0057
Test_Case_Name           Patient is 18 months of age, has Persistent complement, properdin, or factor B deficiency and has received only one dose of the Hib vaccine before 12 months of age.
DOB                      2014-08-10
Gender                   F
Observation_Code_1       151
Observation_Text_1       Persistent complement, properdin, or factor B deficiency
Series_Status            Not Complete
Date_Administered_1      2015-01-10
Vaccine_Name_1           PRP-OMP
CVX_1                    49
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Forecast_#               2
Earliest_Date            2015-08-10
Recommended_Date         2015-08-10
Vaccine_Group            Hib
Assessment_Date          2015-01-10
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-25
Date_updated             2019-07-29
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Added description, updated assessment date
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2015/02/07`, recommended `2015/02/07`, past due `2015/02/07`.

### 2016-UC-0058

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0058
Test_Case_Name           Patient is a child that has Persistent complement, properdin, or factor B deficiency and has received  one dose of the Hib standard vaccine before 12 months of age, and one dose of the Hib risk child 2 dose series vaccine.
DOB                      2014-08-10
Gender                   F
Observation_Code_1       151
Observation_Text_1       Persistent complement, properdin, or factor B deficiency
Series_Status            Not Complete
Date_Administered_1      2015-01-10
Vaccine_Name_1           PRP-OMP
CVX_1                    49
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2016-04-13
Vaccine_Name_2           PRP-OMP
CVX_2                    49
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2016-06-08
Recommended_Date         2016-06-08
Vaccine_Group            Hib
Assessment_Date          2016-04-13
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-25
Date_updated             2019-05-04
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Updated to display accurate forecasting date based on ACIP recommendations, added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2016/06/08`, recommended `2016/06/08`, past due `2016/06/08`.

### 2016-UC-0060

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0060
Test_Case_Name           Patient is 36 months of age, and has anatomical or functional asplenia  and has received two  dose of the Standard Hib vaccine before 12 months of age.
DOB                      2013-04-22
Gender                   M
Observation_Code_1       004
Observation_Text_1       Recipient of a hematopoietic stem cell transplant
Series_Status            Not Complete
Date_Administered_1      2013-06-10
Vaccine_Name_1           PRP-T
CVX_1                    48
MVX_1                    PMC
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2013-07-08
Vaccine_Name_2           PRP-T
CVX_2                    48
MVX_2                    PMC
Evaluation_Status_2      Valid
Series_Type_2            standard
Forecast_#               3
Earliest_Date            2013-09-02
Recommended_Date         2013-09-02
Vaccine_Group            Hib
Assessment_Date          2013-07-08
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-11
Date_updated             2019-04-25
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.0 Updated to display accurate forecasting date based on ACIP recommendations
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `null`, recommended `null`, past due `null`.

### 2016-UC-0077

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0077
Test_Case_Name           Patient is a 9 years of age, female, has a history of sexual abuse/assault, and has received the first dose of the HPV vaccine.
DOB                      2007-04-04
Gender                   F
Observation_Code_1       169
Observation_Text_1       History of sexual abuse or assault
Series_Status            Not Complete
Date_Administered_1      2016-12-15
Vaccine_Name_1           9vHPV
CVX_1                    165
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Forecast_#               2
Earliest_Date            2017-05-15
Recommended_Date         2017-06-15
Past_Due_Date            2018-02-11
Vaccine_Group            HPV
Assessment_Date          2016-12-15
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-15
Date_updated             2019-05-22
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2017/05/15`, recommended `2017/06/15`, past due `2018/02/11`.

### 2016-UC-0079

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0079
Test_Case_Name           Patient is 11 years of age, female, has a history of sexual abuse/assault, and has received two doses  of the HPV risk female 2 dose series
DOB                      2005-03-03
Gender                   F
Observation_Code_1       169
Observation_Text_1       History of sexual abuse or assault
Series_Status            Complete
Date_Administered_1      2016-12-19
Vaccine_Name_1           9vHPV
CVX_1                    165
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2017-06-01
Vaccine_Name_2           9vHPV
CVX_2                    165
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               -
Vaccine_Group            HPV
Assessment_Date          2017-06-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-16
Date_updated             2019-01-09
Forecast_Test_Type       Not Recommended: Series Complete
Reason_For_Change        New HPV 2 dose recommendation, added description
Changed_In_Version       4.0
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2016-UC-0084

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0084
Test_Case_Name           Patient is 9 years of age, male, has a history of sexual abuse/assault, and has received the 2nd dose of the Risk Male 2 dose HPV vaccine at 4 weeks.
DOB                      2007-01-13
Gender                   M
Observation_Code_1       169
Observation_Text_1       History of sexual abuse or assault
Series_Status            Not Complete
Date_Administered_1      2016-04-21
Vaccine_Name_1           9vHPV
CVX_1                    165
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2016-05-19
Vaccine_Name_2           9vHPV
CVX_2                    165
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2016-09-21
Recommended_Date         2016-10-21
Past_Due_Date            2017-06-17
Vaccine_Group            HPV
Assessment_Date          2016-05-19
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-17
Date_updated             2019-05-04
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2016/09/21`, recommended `2016/10/21`, past due `2017/06/17`.

### 2016-UC-0087

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0087
Test_Case_Name           Patient is an adult male, MSM, and has received the second dose of the HPV risk adult male 3 dose series.
DOB                      1988-01-23
Gender                   M
Observation_Code_1       036
Observation_Text_1       Men who have sex with men
Series_Status            Not Complete
Date_Administered_1      2014-04-03
Vaccine_Name_1           4vHPV
CVX_1                    62
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2014-05-01
Vaccine_Name_2           4vHPV
CVX_2                    62
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2014-09-03
Recommended_Date         2014-10-03
Past_Due_Date            2014-11-30
Vaccine_Group            HPV
Assessment_Date          2014-05-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-18
Date_updated             2019-01-09
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Updated Earliest, Recommended, and past due date based on HPV Recommendations, added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2014/09/03`, recommended `2014/10/03`, past due `2014/11/30`.

### 2016-UC-0088

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0088
Test_Case_Name           Patient is an adult male, MSM, and has received all three doses of the HPV risk adult male 3-dose series.
DOB                      1990-03-01
Gender                   M
Observation_Code_1       036
Observation_Text_1       Men who have sex with men
Series_Status            Complete
Date_Administered_1      2015-03-28
Vaccine_Name_1           4vHPV
CVX_1                    62
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2015-04-25
Vaccine_Name_2           4vHPV
CVX_2                    62
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Date_Administered_3      2015-09-14
Vaccine_Name_3           4vHPV
CVX_3                    62
MVX_3                    MSD
Evaluation_Status_3      Valid
Series_Type_3            risk
Forecast_#               -
Vaccine_Group            HPV
Assessment_Date          2015-09-14
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-18
Date_updated             2019-01-09
Forecast_Test_Type       Not Recommended: Series Complete
Reason_For_Change        Added description
Changed_In_Version       4.0
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2016-UC-0093

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0093
Test_Case_Name           Patient is 6 months of age and is still traveling with parents from the U.S. for international travel and has received the Measles (MMR) risk 1-dose vaccine series.
DOB                      2016-02-28
Gender                   F
Observation_Code_1       048
Observation_Text_1       Travelling Internationally
Series_Status            Not Complete
Date_Administered_1      2016-08-28
Vaccine_Name_1           MMR
CVX_1                    03
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               2
Earliest_Date            2017-02-28
Recommended_Date         2017-02-28
Past_Due_Date            2017-07-25
Administrative_Guidance  Children who received MMR vaccine before age 12 months should be considered potentially susceptible to all three diseases and should be revaccinated with 2 doses of MMR vaccine, the first dose administered when the child is aged 12 through 15 months (12 months if the child remains in an area where disease risk is high) and the second dose at least 28 days later.
Vaccine_Group            MMR
Assessment_Date          2016-08-28
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-18
Date_updated             2019-04-25
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `2017/02/28`, recommended `2017/02/28`, past due `2017/07/25`.

### 2016-UC-0094

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0094
Test_Case_Name           Patient is an adult with perinatal HIV infection  who does not have  evidence of severe immunosuppression and who was vaccinated with MMR before establishment of antiviral therapy
DOB                      1996-05-12
Gender                   F
Observation_Code_1       026
Observation_Text_1       Persons with perinatal HIV infection who do not have evidence of severe immunosuppression and who were vaccinated with MMR before establishment of antiviral therapy [ART]
Observation_Code_2       120
Observation_Text_2       Begin Date of antiviral therapy [ART]
Observation_Date_2       2016-06-12
Series_Status            Not Complete
Date_Administered_1      1997-05-12
Vaccine_Name_1           MMR
CVX_1                    03
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2000-05-12
Vaccine_Name_2           MMR
CVX_2                    03
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            standard
Forecast_#               3
Earliest_Date            2016-12-12
Recommended_Date         2016-12-12
Vaccine_Group            MMR
Assessment_Date          2016-06-12
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-18
Date_updated             2019-03-28
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `2016/12/12`, recommended `2016/12/12`, past due `2016/12/12`.

### 2016-UC-0110

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0110
Test_Case_Name           Patient is an  infant with anatomical or functional asplenia and has receive the third  dose of the Meningococcal ACWY vaccine.
DOB                      2015-02-14
Gender                   M
Observation_Code_1       160
Observation_Text_1       Anatomical or functional asplenia
Series_Status            Not Complete
Date_Administered_1      2015-04-14
Vaccine_Name_1           Meningococcal, MCV4O
CVX_1                    136
MVX_1                    NOV
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2015-06-09
Vaccine_Name_2           Meningococcal, MCV4O
CVX_2                    136
MVX_2                    NOV
Evaluation_Status_2      Valid
Series_Type_2            risk
Date_Administered_3      2015-08-04
Vaccine_Name_3           Meningococcal, MCV4O
CVX_3                    136
MVX_3                    NOV
Evaluation_Status_3      Valid
Series_Type_3            risk
Forecast_#               4
Earliest_Date            2016-02-04
Recommended_Date         2016-02-14
Administrative_Guidance  If MenACWY-D is used, it should be administered at least 4 weeks after completion of all PCV doses.
Vaccine_Group            Meningococcal
Assessment_Date          2015-08-04
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-08
Date_updated             2021-06-11
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Updated the Recommended Date
Changed_In_Version       4.2
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2016/02/14`, recommended `2016/02/14`, past due `2016/02/14`.

### 2016-UC-0130

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0130
Test_Case_Name           Patient is pregnant, and at 27 weeks of gestation, and has not received the Pertussis vaccine (Tdap)
DOB                      1988-06-23
Gender                   F
Observation_Code_1       007
Observation_Text_1       Pregnant
Observation_Code_2       170
Observation_Text_2       Onset of pregnancy
Observation_Date_2       2016-08-22
Series_Status            Not Complete
Forecast_#               1
Earliest_Date            2016-02-27
Recommended_Date         2016-02-27
Past_Due_Date            2017-05-01
Administrative_Guidance  Administer during each pregnancy (preferably during 27 to 36 weeks’ gestation) regardless of interval since prior Td or Tdap vaccination.
Vaccine_Group            DTaP
Assessment_Date          2016-08-22
Evaluation_Test_Type     No Doses Administered
Date_added               2016-08-23
Date_updated             2024-04-24
Forecast_Test_Type       Recommended based on Condition
Reason_For_Change        v4.5: Added a forecast earliest date.
v4.0: added description
Changed_In_Version       4.5
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `2017/02/27`, recommended `2017/02/27`, past due `2017/04/30`.

### 2016-UC-0132

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0132
Test_Case_Name           Laboratory worker who handles specimens that might contain Polio and has completed a Polio standard series, but has not received any additional doses.
DOB                      1977-11-23
Gender                   M
Observation_Code_1       054
Observation_Text_1       Laboratory workers who handle specimens that might contain polioviruses
Series_Status            Not Complete
Date_Administered_1      1978-01-23
Vaccine_Name_1           IPV
CVX_1                    10
MVX_1                    PMC
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      1978-02-20
Vaccine_Name_2           IPV
CVX_2                    10
MVX_2                    PMC
Evaluation_Status_2      Valid
Series_Type_2            standard
Date_Administered_3      1978-11-23
Vaccine_Name_3           IPV
CVX_3                    10
MVX_3                    PMC
Evaluation_Status_3      Valid
Series_Type_3            standard
Date_Administered_4      1982-02-02
Vaccine_Name_4           IPV
CVX_4                    10
MVX_4                    PMC
Evaluation_Status_4      Valid
Series_Type_4            standard
Forecast_#               5
Earliest_Date            1995-11-23
Recommended_Date         1995-11-23
Past_Due_Date            1995-11-23
Vaccine_Group            IPOL
Assessment_Date          2016-04-04
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-19
Date_updated             2019-01-15
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Added description and Updated past due date
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `1995/11/23`, recommended `1995/11/23`, past due `1995/11/23`.

### 2016-UC-0133

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0133
Test_Case_Name           Patient is a laboratory worker who handles specimens that might contain Polio and has completed a Polio standard dose series and the additional risk dose.
DOB                      1977-11-23
Gender                   M
Observation_Code_1       054
Observation_Text_1       Laboratory workers who handle specimens that might contain polioviruses
Series_Status            Complete
Date_Administered_1      1978-01-23
Vaccine_Name_1           IPV
CVX_1                    10
MVX_1                    PMC
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      1978-02-20
Vaccine_Name_2           IPV
CVX_2                    10
MVX_2                    PMC
Evaluation_Status_2      Valid
Series_Type_2            standard
Date_Administered_3      1978-11-23
Vaccine_Name_3           IPV
CVX_3                    10
MVX_3                    PMC
Evaluation_Status_3      Valid
Series_Type_3            standard
Date_Administered_4      1982-02-02
Vaccine_Name_4           IPV
CVX_4                    10
MVX_4                    PMC
Evaluation_Status_4      Valid
Series_Type_4            standard
Date_Administered_5      2016-04-04
Vaccine_Name_5           IPV
CVX_5                    10
MVX_5                    PMC
Evaluation_Status_5      Valid
Series_Type_5            standard
Forecast_#               -
Vaccine_Group            IPOL
Assessment_Date          2016-04-04
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-19
Date_updated             2019-01-15
Forecast_Test_Type       Not Recommended: Series Complete
Reason_For_Change        Updated test case description and first dose administration to match more closely to the recommendations for adults at risk for polio and added description
Changed_In_Version       4.0
```

**cicada answers:** status `Complete`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2016-UC-0153

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0153
Test_Case_Name           Child is 3 years old with cochlear implants,  and has an incomplete schedule (only received 1 dose at 4 months) of the PCV series.
DOB                      2013-01-08
Gender                   M
Observation_Code_1       011
Observation_Text_1       Cochlear implants
Series_Status            Not Complete
Date_Administered_1      2013-05-08
Vaccine_Name_1           PCV13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Series_Type_1            standard
Forecast_#               2
Earliest_Date            2013-07-03
Recommended_Date         2013-07-03
Administrative_Guidance  When cochlear implant placement is being planned, PCV13 and/or PPSV23 vaccination should be completed at least 2 weeks before surgery or initiation of therapy.
Vaccine_Group            Pneumococcal
Assessment_Date          2016-02-12
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-08-30
Date_updated             2019-01-17
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Updated to reflect the correct forecasting date, added description.
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `2015/01/08`, recommended `2015/01/08`, past due `2015/01/08`.

### 2016-UC-0165

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0165
Test_Case_Name           Patient is an adult, has cochlear implants, has received PCV13 one year after the PPSV23 vaccine dose.
DOB                      1977-05-01
Gender                   M
Observation_Code_1       011
Observation_Text_1       Cochlear implants
Series_Status            Not Complete
Date_Administered_1      2016-08-01
Vaccine_Name_1           PPSV23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2017-08-01
Vaccine_Name_2           PCV13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2021-08-01
Recommended_Date         2021-08-01
Administrative_Guidance  When cochlear implant placement is being planned, PCV13 and/or PPSV23 vaccination should be completed at least 2 weeks before surgery or initiation of therapy.
Vaccine_Group            Pneumococcal
Assessment_Date          2017-08-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-02
Date_updated             2024-04-24
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.5: Updated test case to forecast another dose.
Updated forecast vaccine type, added description
Changed_In_Version       4.5
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2022/08/01`, recommended `2022/08/01`, past due `2022/08/01`.

### 2016-UC-0166

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0166
Test_Case_Name           Patient is a two year old child with sickle cell disease, who has completed the PCV13 vaccine standard series but has not received a dose of the PPSV23 vaccine.
DOB                      2010-03-21
Gender                   F
Observation_Code_1       160
Observation_Text_1       Anatomical or functional asplenia
Series_Status            Not Complete
Date_Administered_1      2010-05-21
Vaccine_Name_1           PCV13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2010-07-21
Vaccine_Name_2           PCV13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Series_Type_2            standard
Date_Administered_3      2010-09-21
Vaccine_Name_3           PCV13
CVX_3                    133
MVX_3                    PFR
Evaluation_Status_3      Valid
Series_Type_3            standard
Date_Administered_4      2012-05-21
Vaccine_Name_4           PCV13
CVX_4                    133
MVX_4                    PFR
Evaluation_Status_4      Valid
Series_Type_4            standard
Forecast_#               5
Earliest_Date            2012-07-16
Recommended_Date         2012-07-16
Administrative_Guidance  When elective splenectomy is being planned, PCV13 and/or PPSV23 vaccination should be completed at least 2 weeks before surgery or initiation of therapy.
Vaccine_Group            Pneumococcal
Assessment_Date          2012-05-21
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-02
Date_updated             2019-05-08
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Updated age of patient in 4 dose. Added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2012/07/16`, recommended `2012/07/16`, past due `2012/07/16`.

### 2016-UC-0167

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0167
Test_Case_Name           Patient is 6 years of age, has sickle cell disease, has completed the PCV13 standard vaccine series, and has received a dose of PPSV23 vaccine.
DOB                      2010-03-21
Gender                   F
Observation_Code_1       160
Observation_Text_1       Anatomical or functional asplenia
Series_Status            Not Complete
Date_Administered_1      2010-05-21
Vaccine_Name_1           PCV13
CVX_1                    133
MVX_1                    PFR
Evaluation_Status_1      Valid
Series_Type_1            standard
Date_Administered_2      2010-07-21
Vaccine_Name_2           PCV13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Series_Type_2            standard
Date_Administered_3      2010-09-21
Vaccine_Name_3           PCV13
CVX_3                    133
MVX_3                    PFR
Evaluation_Status_3      Valid
Series_Type_3            standard
Date_Administered_4      2012-05-21
Vaccine_Name_4           PCV13
CVX_4                    133
MVX_4                    PFR
Evaluation_Status_4      Valid
Series_Type_4            standard
Date_Administered_5      2016-05-28
Vaccine_Name_5           PPSV23
CVX_5                    33
MVX_5                    MSD
Evaluation_Status_5      Valid
Series_Type_5            Risk
Forecast_#               6
Earliest_Date            2021-05-28
Recommended_Date         2021-05-28
Administrative_Guidance  When elective splenectomy is being planned, PCV13 and/or PPSV23 vaccination should be completed at least 2 weeks before surgery or initiation of therapy.
Vaccine_Group            Pneumococcal
Assessment_Date          2016-05-28
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-02
Date_updated             2019-01-17
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2021/05/28`, recommended `2021/05/28`, past due `2021/05/28`.

### 2016-UC-0173

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0173
Test_Case_Name           Patient is 22 years of age with General malignant neoplasm and has received a dose of PPSV23 and a dose PCV13 at a year later.
DOB                      1994-06-13
Gender                   M
Observation_Code_1       156
Observation_Text_1       Generalized malignant neoplasm
Series_Status            Not Complete
Date_Administered_1      2016-08-21
Vaccine_Name_1           PPSV23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2017-08-21
Vaccine_Name_2           PCV13
CVX_2                    133
MVX_2                    PFR
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2021-08-21
Recommended_Date         2021-08-21
Vaccine_Group            Pneumococcal
Assessment_Date          2017-08-21
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-02
Date_updated             2019-12-02
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        Updated earliest and recommended forecast date to 5 years after most previous dose of PPSV23, added description
Changed_In_Version       4.1
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2022/08/21`, recommended `2022/08/21`, past due `2022/08/21`.

### 2016-UC-0178

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0178
Test_Case_Name           Patient is 26 years of age with nephrotic syndrome, and has received two doses of the PPSV vaccine and a dose of the PCV13 vaccine
DOB                      1986-07-02
Gender                   M
Observation_Code_1       167
Observation_Text_1       Nephrotic Syndrome
Series_Status            Not Complete
Date_Administered_1      2006-08-03
Vaccine_Name_1           PPSV23
CVX_1                    33
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2011-08-03
Vaccine_Name_2           PPSV23
CVX_2                    33
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Date_Administered_3      2012-08-03
Vaccine_Name_3           PCV13
CVX_3                    133
MVX_3                    PFR
Evaluation_Status_3      Valid
Series_Type_3            Risk
Forecast_#               4
Earliest_Date            2016-08-03
Recommended_Date         2016-08-03
Vaccine_Group            Pneumococcal
Assessment_Date          2012-08-03
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-06
Date_updated             2024-01-09
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.5:  Updated the test case status to "Not Complete and forecast another dose and added description
Changed_In_Version       4.5
```

**cicada answers:** status `Not Complete`, forecast #`4`, earliest `2017/08/03`, recommended `2017/08/03`, past due `2017/08/03`.

### 2016-UC-0198

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0198
Test_Case_Name           Patient is 39 years of age,  a microbiologist who is frequently exposed to Neisseria meningitidis, and  who plans to travel to countries where meningococcal disease is endemic.
DOB                      1977-07-13
Gender                   F
Observation_Code_1       050
Observation_Text_1       Microbiologists routinely exposed to Neisseria meningitidis
Observation_Code_2       164
Observation_Text_2       Travel to or are residents of countries in which meningococcal disease is hyperendemic or epidemic
Series_Status            Not Complete
Forecast_#               1
Earliest_Date            1979-07-13
Recommended_Date         1979-07-13
Vaccine_Group            Meningococcal
Assessment_Date          2016-08-02
Evaluation_Test_Type     No Doses Administered
Date_added               2016-08-02
Date_updated             2019-03-14
Forecast_Test_Type       Recommended based on Condition
Reason_For_Change        Updated to reflect an Earliest and Recommended data of 07/13/79,07/13/1979, added description.
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `1977/07/13`, recommended `1978/02/13`, past due `1977/07/13`.

### 2016-UC-0203

CDC row, every populated column:

```
CDC_Test_ID              2016-UC-0203
Test_Case_Name           Patient has had a severe allergic reaction after previous dose of Meningococcal B vaccine.
DOB                      1995-01-13
Gender                   M
Observation_Code_1       116
Observation_Text_1       Severe allergic reaction after previous dose of Meningococcal B
Series_Status            Contraindicated
Date_Administered_1      2016-06-28
Vaccine_Name_1           Meningococcal B, OMV
CVX_1                    163
MVX_1                    NOV
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               -
Vaccine_Group            Meningococcal B
Assessment_Date          2016-06-28
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2016-09-19
Date_updated             2024-06-24
Forecast_Test_Type       Not recommended: contraindicated
Reason_For_Change        v4.6 Removed the observation code of 001 - patient seeks protection since this now falls under SCDM in the standard series.  Updated the General desription to remove the patient is seek protection text.
v.4.0  Updated to reflect an additional contraindication/observation. Added description
Changed_In_Version       4.6
```

**cicada answers:** status `Contraindicated`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2017-UC-0015

CDC row, every populated column:

```
CDC_Test_ID              2017-UC-0015
Test_Case_Name           Patient is 35 years of age and is traveling to a country that has active cholera transmission.
DOB                      1982-02-17
Gender                   M
Observation_Code_1       008
Observation_Text_1       Travel to an area of active cholera transmission
Series_Status            Not Complete
Forecast_#               1
Earliest_Date            2000-02-17
Recommended_Date         2000-02-17
Vaccine_Group            Cholera
Assessment_Date          2017-07-18
Evaluation_Test_Type     No Doses Administered
Date_added               2017-07-18
Date_updated             2019-03-26
Forecast_Test_Type       Recommended based on Condition
Reason_For_Change        Added description
Changed_In_Version       4.0
```

**cicada answers:** status `Not Complete`, forecast #`1`, earliest `1984/02/17`, recommended `1984/02/17`, past due `1984/02/17`.

### 2020-UC-0003

CDC row, every populated column:

```
CDC_Test_ID              2020-UC-0003
Test_Case_Name           Patient is an adult seeking protection from MenB and has received dose #2 of the Risk 2 dose MenB-FH-bp at an interval of 4 months.
DOB                      2000-06-01
Gender                   M
Observation_Code_1       177
Observation_Text_1       Patient seeks Meningococcal B protection
Series_Status            Not Complete
Date_Administered_1      2018-06-01
Vaccine_Name_1           Meningococcal B, recombinant
CVX_1                    162
MVX_1                    PFR
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2018-10-01
Vaccine_Name_2           meningococcal B, recombinant
CVX_2                    162
MVX_2                    PFR
Evaluation_Status_2      Not Valid
Series_Type_2            Risk
Evaluation_Reason_2      Interval too soon
Forecast_#               2
Earliest_Date            2019-02-01
Recommended_Date         2019-02-01
Vaccine_Group            Meningococcal B
Assessment_Date          2018-10-01
Evaluation_Test_Type     Interval: Below Absolute Minimum
Date_added               2024-04-22
Date_updated             2024-04-22
Forecast_Test_Type       Recommended based on interval
Changed_In_Version       4.5
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2019/02/01`, recommended `2019/02/01`, past due `2019/02/01`.

### 2022-UC-0017

CDC row, every populated column:

```
CDC_Test_ID              2022-UC-0017
Test_Case_Name           Patient is an adult with diabetes and has received a PCV15 vaccine.
DOB                      1989-10-17
Gender                   F
Observation_Code_1       014
Observation_Text_1       Diabetes
Series_Status            Not Complete
Date_Administered_1      2022-01-24
Vaccine_Name_1           PCV15
CVX_1                    215
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               2
Earliest_Date            2022-03-21
Recommended_Date         2023-01-24
Vaccine_Group            Pneumococcal
Assessment_Date          2022-01-24
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2022-03-22
Date_updated             2022-03-22
Forecast_Test_Type       Recommended based on interval
Changed_In_Version       4.4
```

**cicada answers:** status `Not Complete`, forecast #`2`, earliest `2023/01/24`, recommended `2023/01/24`, past due `2023/01/24`.

### 2022-UC-0030

CDC row, every populated column:

```
CDC_Test_ID              2022-UC-0030
Test_Case_Name           Patient is a healthcare personnel worker who cares for patients infected with a more virulent orthopoxvirus and has been administered a dose of the Orthopoxirus (Jynneos) vaccine.
DOB                      1969-10-19
Gender                   M
Observation_Code_1       235
Observation_Text_1       Healthcare personnel who care for patients infected with more virulent orthopoxviruses (e.g., Variola virus or mpox virus)
Series_Status            Not Complete
Date_Administered_1      2022-06-03
Vaccine_Name_1           Vaccinia, smallpox Mpox vaccine live, PF, SQ or ID injection
CVX_1                    206
MVX_1                    BN
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               2
Earliest_Date            2022-07-01
Recommended_Date         2022-07-01
Administrative_Guidance  Persons who previously received ACAM2000 should decide before their next booster dose whether to receive ACAM2000 or JYNNEOS.  Persons who tranition to receiving JYNNEO boosters are expected to continue receiving JYNNEOS boosters and to not revert to ACAM2000; in addition, the frequency of booster doses should correspond to the vaccine used for boosters. For example, persons who previously received ACAM2000 every 3 years because of work with more virulent orthopoxviruses might decide to change to JYNNEOS when their next booster is due; in these cases, subsequent JYNNEOS booster doses should be administered every 2 years.
Vaccine_Group            Orthopoxvirus
Assessment_Date          2022-06-03
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2022-06-08
Date_updated             2022-11-01
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.5: Renamed vaccine group from Vaccinia to Orthopoxvirus
Changed_In_Version       4.5
```

**cicada produces no forecast for Orthopoxvirus.**

### 2022-UC-0031

CDC row, every populated column:

```
CDC_Test_ID              2022-UC-0031
Test_Case_Name           Patient is a healthcare personnel worker who cares for patients infected with a more virulent orthopoxvirus and has been administered the second dose of the Orthopoxirus (Jynneos) vaccine.
DOB                      1969-10-19
Gender                   M
Observation_Code_1       235
Observation_Text_1       Healthcare personnel who care for patients infected with more virulent orthopoxviruses (e.g., Variola virus or mpox virus)
Series_Status            Not Complete
Date_Administered_1      2022-06-03
Vaccine_Name_1           Vaccinia, smallpox Mpox vaccine live, PF, SQ or ID injection
CVX_1                    206
MVX_1                    BN
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2022-07-01
Vaccine_Name_2           vaccinia - smallpox mpox vaccine live, PF
CVX_2                    206
MVX_2                    BN
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2024-07-01
Recommended_Date         2024-07-01
Past_Due_Date            2025-06-30
Administrative_Guidance  Persons who previously received ACAM2000 should decide before their next booster dose whether to receive ACAM2000 or JYNNEOS.  Persons who tranition to receiving JYNNEO boosters are expected to continue receiving JYNNEOS boosters and to not revert to ACAM2000; in addition, the frequency of booster doses should correspond to the vaccine used for boosters. For example, persons who previously received ACAM2000 every 3 years because of work with more virulent orthopoxviruses might decide to change to JYNNEOS when their next booster is due; in these cases, subsequent JYNNEOS booster doses should be administered every 2 years.
Vaccine_Group            Orthopoxvirus
Assessment_Date          2022-07-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2022-06-08
Date_updated             2022-11-07
Forecast_Test_Type       Recommended based on interval
Reason_For_Change        v4.5: Renamed vaccine group from Vaccinia to Orthopoxvirus
Changed_In_Version       4.5
```

**cicada produces no forecast for Orthopoxvirus.**

### 2023-UC-0047

CDC row, every populated column:

```
CDC_Test_ID              2023-UC-0047
Test_Case_Name           Patient is a baby that is 8 months of age and has chronic lung disease and hasn't received a dose of the RSV Vaccine
DOB                      2022-12-21
Gender                   F
Observation_Code_1       017
Observation_Text_1       Chronic lung disease
Series_Status            Not Complete
Forecast_#               1
Earliest_Date            2023-10-01
Recommended_Date         2023-10-01
Vaccine_Group            RSV
Assessment_Date          2023-10-12
Evaluation_Test_Type     No Doses Administered
Date_added               2024-01-09
Date_updated             2024-01-17
Forecast_Test_Type       Recommended based on Condition
Changed_In_Version       4.5
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-UC-0048

CDC row, every populated column:

```
CDC_Test_ID              2023-UC-0048
Test_Case_Name           Patient is a newborn baby that was born five days ago with cystic fibrosis and hasn't received any doses of the RSV vaccine
DOB                      2023-11-03
Gender                   M
Observation_Code_1       200
Observation_Text_1       Cystic fibrosis
Series_Status            Not Complete
Forecast_#               1
Earliest_Date            2023-11-03
Recommended_Date         2023-11-03
Vaccine_Group            RSV
Assessment_Date          2023-11-08
Evaluation_Test_Type     No Doses Administered
Date_added               2024-01-09
Date_updated             2024-03-11
Forecast_Test_Type       Recommended based on Condition
Changed_In_Version       4.5
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-UC-0049

CDC row, every populated column:

```
CDC_Test_ID              2023-UC-0049
Test_Case_Name           Patient is a newborn baby that was born five days ago with cystic fibrosis and has received the first dose of the RSV vaccine
DOB                      2023-11-03
Gender                   M
Observation_Code_1       200
Observation_Text_1       Cystic fibrosis
Series_Status            Complete
Date_Administered_1      2023-11-08
Vaccine_Name_1           RSV, mAb, nirsevimab-alip, 0.5 mL
CVX_1                    306
MVX_1                    PMC
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               -
Vaccine_Group            RSV
Assessment_Date          2023-11-08
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2024-01-10
Date_updated             2024-01-24
Forecast_Test_Type       Not Recommended: Series Complete
Changed_In_Version       4.5
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-UC-0050

CDC row, every populated column:

```
CDC_Test_ID              2023-UC-0050
Test_Case_Name           Patient is a baby that is 18 months of age that is American Indian or Alaskan native and has received a dose of the RSV vaccine.
DOB                      2022-05-14
Gender                   F
Observation_Code_1       245
Observation_Text_1       American Indian or Alaskan Native
Series_Status            Not Complete
Date_Administered_1      2023-12-12
Vaccine_Name_1           RSV, mAb, nirsevimab-alip, 1.0 mL
CVX_1                    307
MVX_1                    PMC
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               2
Earliest_Date            2023-12-12
Recommended_Date         2023-12-12
Administrative_Guidance  ACIP recommends 1 dose of nirsevimab (200 mg, administered as two 100 mg injections given at the same time at different injection sites) for infants and children aged 8-19 months who are at increased risk for severe RSV disease and entering their second RSV season.
Vaccine_Group            RSV
Assessment_Date          2023-12-12
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2024-01-10
Date_updated             2024-11-12
Forecast_Test_Type       Recommended based on interval
Changed_In_Version       4.5
```

**cicada answers:** status `Aged Out`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2023-UC-0051

CDC row, every populated column:

```
CDC_Test_ID              2023-UC-0051
Test_Case_Name           Patient is an adult that is pregnant and is at, at least 32 weeks gestation, and has not been administered a dose of the RSV vaccine.
DOB                      1990-08-10
Gender                   F
Observation_Code_1       007
Observation_Text_1       Pregnant
Observation_Date_1       2023-03-01
Observation_Code_2       170
Observation_Text_2       Onset of pregnancy
Observation_Date_2       2023-03-01
Series_Status            Not Complete
Forecast_#               1
Earliest_Date            2023-10-11
Recommended_Date         2023-10-11
Past_Due_Date            2023-11-14
Administrative_Guidance  Pregnant persons should receive 1 dose of RSVpreF (Pfizer, Abrysvo) vaccine during each pregnancy, during 32 through 36 weeks gestation starting 1-2 months prior to the anticipated beginning of the RSV season and ending 1-2 months prior to the anticipated end of the season.
Vaccine_Group            RSV
Assessment_Date          2023-03-01
Evaluation_Test_Type     No Doses Administered
Date_added               2024-01-10
Date_updated             2024-11-12
Forecast_Test_Type       Recommended based on Condition
Changed_In_Version       4.5
```

**cicada answers:** status `Not Recommended`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-UC-0010

CDC row, every populated column:

```
CDC_Test_ID              2025-UC-0010
Test_Case_Name           Patient is 58 years of age and has had a severe allergic reaction after a previous adminstered dose of recombinant zoster.
DOB                      1966-07-29
Gender                   F
Observation_Code_1       172
Observation_Text_1       Severe allergic reaction after previous dose of recombinant zoster
Series_Status            Contraindicated
Date_Administered_1      2025-04-01
Vaccine_Name_1           Zoster Recombinant
CVX_1                    187
MVX_1                    SKB
Evaluation_Status_1      Valid
Series_Type_1            risk
Forecast_#               -
Vaccine_Group            Zoster
Assessment_Date          2025-04-01
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2025-06-07
Date_updated             2025-06-07
Forecast_Test_Type       Not recommended: contraindicated
Changed_In_Version       4.6
```

**cicada answers:** status `Contraindicated`, forecast #`null`, earliest `null`, recommended `null`, past due `null`.

### 2025-UC-0015

CDC row, every populated column:

```
CDC_Test_ID              2025-UC-0015
Test_Case_Name           Patient is female, 38 years of age, and is undergoing radiation therapy and has been administered the second dose of the HPV vaccine.
DOB                      1986-08-03
Gender                   F
Observation_Code_1       159
Observation_Text_1       Radiation therapy
Series_Status            Not Complete
Date_Administered_1      2024-11-02
Vaccine_Name_1           9vHPV
CVX_1                    165
MVX_1                    MSD
Evaluation_Status_1      Valid
Series_Type_1            risk
Date_Administered_2      2024-11-30
Vaccine_Name_2           9vHPV
CVX_2                    165
MVX_2                    MSD
Evaluation_Status_2      Valid
Series_Type_2            risk
Forecast_#               3
Earliest_Date            2025-04-02
Recommended_Date         2025-05-02
Past_Due_Date            2025-06-30
Administrative_Guidance  Shared clinical decision making (SCDM) is recommended regarding Human papillomavirus (HPV) vaccination for persons 27-45 years of age.  Shared clinical decision-making recommendations are intended to be flexible and should be informed by the characteristics, values, and preferences of the individual patient and the clinical discretion of the healthcare provider.  More guidance can be found here: https://www.cdc.gov/vaccines/hcp/admin/downloads/ISD-job-aid-SCDM-HPV-shared-clinical-decisiion-making-HPV.pdf
Vaccine_Group            HPV
Assessment_Date          2024-11-30
Evaluation_Test_Type     All Valid: Forecast Test
Date_added               2025-06-17
Date_updated             2025-06-17
Forecast_Test_Type       Recommended based on interval
Changed_In_Version       4.6
```

**cicada answers:** status `Not Complete`, forecast #`3`, earliest `2025/04/02`, recommended `2025/05/02`, past due `2025/06/29`.

