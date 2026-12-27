# Test messages

## `microsoft_fhir_converter/`

Four VXU^V04 messages and the FHIR Bundles Microsoft's FHIR-Converter
produces from them, copied unchanged from github.com/microsoft/FHIR-Converter
at commit 058bb868 (MIT licence, `LICENSE` in that folder):

- messages: `data/SampleData/Hl7v2/` (VXU.hl7 is a NIST Z22 message with three
  orders; IZ_1_1.1_Admin_Child_Max_Message.hl7 a NIST child administration;
  VXU-V04-01 and -02 fill nearly every field).
- Bundles: `src/Microsoft.Health.Fhir.Liquid.Converter.FunctionalTests/TestData/Expected/Hl7v2/VXU_V04/`.

Microsoft's converter is its own template set, not HL7's Version 2 to FHIR
maps, so its Bundles are a second reading to compare against, not a
reference. `review/msconv_differences.tsv` lists every difference with its
reason.

## `cdc_ig_1_5/vxu_example.hl7`

The one VXU in the CDC's HL7 Version 2.5.1 Implementation Guide for
Immunization Messaging, Release 1.5 (2014-10-01), Appendix B, "Message
Example" (guide page 8 to 9). Transcribed from the guide's text, where
segments wrap across lines. Each wrap was joined with a space where it falls
between two words ("123 Any St", "hep B, unspec", "New admin", "not
Hispanic", "Eligibility Status", "vaccine level", "Multivaccine VIS", "left
Thigh") and with nothing where it falls inside a value ("20130309", "MD"
after its 18 component separators, "69764-9^Document type"). MSH-7 is
"201201130000-500" as the guide prints it; the zone is not corrected to
-0500.

## `cdc_ig_1_5/rsp_z42_example.hl7`

The one RSP^K11 Z42 in the same guide (2018 update of Release 1.5),
Appendix B, "Complete Example Of Evaluation And Forecasting" (guide pages 29
to 31). Transcribed from the guide's text on 2026-12-27 and checked against a
second extraction of the PDF (`pdftotext -raw`), which agrees character for
character, spaces included. Wraps joined with a space between words
("Immunization history", "10 East Main St", "Dabig Clinical System", "Hep B
Peds NOS", "Schedule used", "new immunization record") and with nothing inside
a value ("200910311452-0500", "20090214", "HIB PRP-T", "DTAP-Hep B-IPV", "CP",
ORC-12's 20 component separators, the forecast RXA's empty fields). Nothing
else is corrected: what the guide prints wrong stays wrong, and
`test/cdc_z42_example_test.dart` lists each defect.
