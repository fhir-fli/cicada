## Hib after a stem cell transplant with a known date: does a dose given less than 6 months after the transplant count?

CDC's immunization decision-support logic (CDSi) gives a recipient of a hematopoietic stem cell transplant a 3-dose Hib series, "regardless of vaccination history". Dose 1 is timed from the transplant date: minimum interval 6 months, earliest recommended 6 months, latest recommended 12 months. The same row of CDC's data gives an absolute minimum interval of 0 days. In CDSi a dose given on or after the absolute minimum interval is valid, so a Hib dose given on the day of the transplant, or on any day after it, counts as dose 1 of the post-transplant series. Doses 2 and 3 need only 4 weeks between them.

Example: transplant on 15 January, Hib doses on 16 January, 13 February and 13 March. CDSi counts all three and the series is complete two months after the transplant.

1. With a known transplant date, should a forecasting system count a Hib dose given less than 6 months after the transplant toward the 3-dose post-transplant series? If not, what is the shortest interval after transplant at which a dose should count?
2. If such a dose does not count, what should the system forecast: three doses starting 6 months after the transplant? What is the minimum spacing between the uncounted dose and the next one?
3. Sometimes the transplant date is known only to the month or the year, or only as "no later than" some date. Should doses then count from the last day the transplant can have been plus the same interval as in question 1?
4. Does the answer differ for autologous and allogeneic transplants, or by age?

Give the reason and a source for each answer.

## Meningococcal ACWY for a person aged 2 years or older at increased risk: which schedule?

CDC's immunization decision-support data (CDSi 4.66) holds four MenACWY series for people at increased risk. One, named "risk 2-23 month", is written for a child who starts before age 2: doses at 2, 4 and 6 months, or, starting from 7 months, two doses 12 weeks apart, then a booster after 3 years and every 5 years after. Its data has no upper age, so it also applies to a 30-year-old. A second, "risk 2-dose series", starts at age 2 years: two doses 8 weeks apart, then boosters every 5 years. A third, "risk 1-dose series", is one dose from age 2 years for outbreak exposure and travel, and from 19 years for microbiologists, military recruits and college students in residence halls, with a booster after 3 years and then every 5 years.

CDC's own test cases expect the 2-dose series for a 24-year-old with asplenia and the 1-dose series for a 60-year-old at risk in an outbreak. CDSi's selection rules, applied to the data as published, give the infant-start series to both.

1. A person aged 2 years or older, never vaccinated, with anatomic or functional asplenia, persistent complement deficiency, complement inhibitor use or HIV: is the primary series two doses at least 8 weeks apart, and are boosters every 5 years (3 years after the primary series only if it was completed before age 7 years)? Is a 12-week interval between the two doses ever the recommendation at this age?
2. A person aged 2 years or older, never vaccinated, whose only indication is a community outbreak from a vaccine serogroup: one dose, or two?
3. A child aged 7 to 23 months at increased risk, never vaccinated: two doses 12 weeks apart with the second at or after 12 months? Does this differ by product (MenACWY-CRM, MenACWY-TT)?
4. If a forecasting system must choose between applying the infant-start schedule to adults and applying the 2-dose or 1-dose schedule by age, which choice is consistent with current ACIP recommendations?

Give the reason and a source for each answer.

## RSV vaccine for a pregnant woman aged 50 to 74 with a risk condition: is the age-based dose given outside the maternal window?

CDC recommends one RSV vaccine dose for adults aged 50 to 74 at increased risk (any season), and one dose of Abrysvo for a pregnant woman at 32 through 36 weeks of gestation from September through January. CDC's immunization decision-support data (CDSi 4.66) holds these as two separate schedules and picks one of them by a general scoring rule, with no clinical reason for the choice.

Example: a woman aged 50 with chronic heart failure, never vaccinated against RSV, 11 weeks pregnant in October.

1. Should a forecasting system show the age-and-risk dose as due now, or hold RSV vaccine until 32 weeks of gestation so that the infant benefits? Does the answer change after 36 weeks 6 days, or outside September through January?
2. The Abrysvo label limits use in pregnancy to 32 through 36 weeks because of a possible risk of preterm birth. Does a maternal risk condition ever justify an RSV vaccine before 32 weeks, and if so which product?
3. A chart lists pregnancy with no date for a woman aged 50 to 74 with a risk condition. The entry may be old. Is it reasonable to forecast the age-and-risk dose as due, naming Abrysvo only, with a note to confirm the pregnancy first?

Give the reason and a source for each answer.

## Vaccine doses with an incomplete date, or two doses on one day: in what order should they be evaluated?

CDC's immunization decision-support logic (CDSi, Logic Specification 4.6) evaluates a patient's doses in ascending date order. It gives no order for two doses given on the same day, and it says nothing about a dose whose date has only a year, or only a month and year. Records copied from paper vaccination cards often have such dates.

Example A: a child born 1 March 2020 has one MMR dose dated 15 March 2024 and another dated only "2024". If "2024" is read as 1 January 2024, both doses are valid and the series is complete. If it is read as 31 December 2024 both are valid too. If it was given on 1 April 2024, the two doses are 17 days apart and the second is not valid.

Example B: an adult born in 1960 has recombinant zoster vaccine (Shingrix) on 10 January 2020, and both Shingrix and live zoster vaccine (Zostavax) recorded on 10 June 2020. Read in one order the Shingrix series is complete; in the other order it is not, and another dose is due.

1. Should a dose with only a month and year, or only a year, count toward a series? If it can count, must every possible date in that month or year keep the minimum age and the minimum interval from the doses around it, or is one assumed date (first day, middle, last day) acceptable?
2. If such a dose cannot be shown valid, should a forecasting system ignore it, or call it not valid and time the next dose from the latest day it could have been given?
3. When two products for the same disease are recorded on the same day, which should be evaluated first: the one that is valid, the preferred product, or neither rule? Is one of the two more likely a recording error?
4. Does the answer differ for live vaccines, or for a patient whose only record is a home-held vaccination card?

Give the reason and a source for each answer.
