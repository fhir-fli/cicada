# CDC's reply to findings 1-9 (CDC-REPORT.md)

Reply from CDC Immunization Information Systems (CDC/NCIRD/ISD, Informatics and Data
Analytics Branch) to the email of 2026-12-20, "CDSi 4.66 supporting data and test cases:
nine problems found". Grey pasted it into the session on 2026-12-28. Each "CDSi:" line below
is CDC's text, verbatim; the findings themselves are in CDC-REPORT.md.

Opening, verbatim: "We are currently in the process of updating our underlying conditions
test cases, which are related to many of your comments. At the present time, we do not have
a release date, but we will make sure your feedback is incorporated."

1. Orthopoxvirus observation 235. CDSi: "Coded Observations 235 and 240 were intentionally
   removed from the supporting data due to a change in the recommendation language. They no
   longer apply. These test cases will be updated or removed. Therefore, the supporting data is
   correct in this case."
   Our finding was wrong. Checked 2026-12-28 in cicada/lib/generated_files/orthopoxvirus.dart:
   the less virulent series names 236-239, not 240, so neither "care for patients" observation
   (235, 240) is used, as CDC says; 239 (health care personnel who administer ACAM2000) still is.
   ACIP 2022 (MMWR 71(22), PMC9169520, read 2026-12-28) gave JYNNEOS by shared clinical
   decision-making to health care personnel who care for patients infected with orthopoxviruses.
   ACIP 2023 (MMWR 2025;74(22):385-392, PMID 40531798, full text PMC12176103 read 2026-12-28),
   verbatim: "for health care personnel and clinical laboratorians at occupational risk
   exclusively during an mpox outbreak, the committee concurred that data support JYNNEOS not
   being routinely recommended. Vaccination of a small number of these persons could be
   considered on a case-by-case basis if site- and activity-specific biosafety" risk assessments
   support it; its table puts "Health care personnel who care for patients infected with mpox" on
   a case-by-case basis. The same report keeps the 2022 recommendations for persons at
   occupational risk outside outbreaks. CDC's own stated reason is only "a change in the
   recommendation language"; the link to the 2023 report is ours. Our 2026-08-19 ruling rested on
   the 2022 recommendation. The engine already gives no
   orthopox forecast for 235; 2022-UC-0030 and 2022-UC-0031 stay ruled, now because CDC will
   update or remove them.

2. MenACWY 2-23 month series, no maximum age to start. CDSi: "Currently, this is a known issue
   in MeningACWY. We believe that 1 of 2 things need to happen to resolve this. 1) Some risk
   series revamp overall in MenACWY and/or 2) Add a maximum age to start, but with the current
   logic spec, this will not have any impact. Maximum Age to Start is not used by risk series.
   We are planning to address this in a future release."

3. Pneumococcal 2-5 year risk series, dose 1. CDSi: "Thank you for reporting this, we will
   further investigate this issue. The interplay between age-based and risk-based in pneumo at
   the 2-year mark has a lot of edge cases. We need to make sure that we do not break anything
   else by lowering this value."

4. 2018-0022 expected reason. CDSi: "Thank you for catching this, we will ensure that the
   necessary adjustment is made. Please note that we are working on version 5.0 of the Logic
   Spec, and this one will change to an inadvertent administration in the future based on the
   recent guidance from our clinical SMEs when a product is administered outside of the
   products allowable age range."

5. Underlying-conditions cases older than the data. CDSi: "Thank you for providing this
   analysis. We will compare it against our updated UC test case work that we are in the midst
   of releasing."

6. 2023-UC-0047 observation 017. CDSi: "We agree. This has been updated in our internal version
   that we are currently in the midst of updating."

7. Tdap in pregnancy gated on sex. CDSi: "We can remove the gender specific settings. The
   condition of 007 is sufficient." (The engine already ignores the gender rule here:
   cicada/lib/utils/relevant_series.dart, DELIBERATE DEVIATION.)

8. SNOMED 2219088009. CDSi: "Thank you for cataching this."

9. Nineteen inactive SNOMED concepts. CDSi: "Thank you for providing this infromation. Will work
   through these inactive codes and update them accordingly."
