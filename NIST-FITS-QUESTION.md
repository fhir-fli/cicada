# Questions for NIST FITS (send from Grey's account; not sent)

Where: reply in the FITS Google Group thread where NIST answered on 2026-08-31
("our team has identified at least part of the bug and made a fix, and the code
is ready in a separate branch. This issue is limited to the FHIR R4
Connector."). Evidence: cicada branch `fits-2026-11-02` (FITS reports and every
request and response from the 2026-11-02 and 2026-11-03 runs).

---

Hello again,

Following up on the FHIR R4 Connector evaluation issue from August. We re-ran
FITS against cicada on 2 and 3 November 2026. On the 131-case run of 2
November the forecasts had 0 errors (81 of 81 dose numbers and dates, 67 of 67
past-due dates). Three questions:

1. Was the R4 Connector evaluation fix deployed? In that run all 288
   evaluations came back NO MATCH, and the same on 3 November, for example all
   8 evaluations in AART-DTAP-9 (run 2026-11-03 14:34 UTC).

2. When the expected dose number is "-" (series complete or aged out), FITS
   grades our forecast's dose number as incomplete. We send no dose number in
   that case, since there is no next dose. Seen in AART-CONF-4 and AART-CONF-6.
   What should a forecaster send there?

3. AART-CONF-5 expects the Hep A dose 2 past-due date 11/29/2027 (12 months +
   4 weeks). CDSi supporting data 4.65 and 4.66 give Hep A dose 2 a latest
   recommended interval of "19 months + 4 weeks", which gives 06/29/2028.
   Which CDSi version are the FITS expectations built on?

Thank you,
J. Grey Faulkenberry, MD MPH
