# CDC IIS web service (urn:cdc:iisb:2011)

`cdc.wsdl` is CDC's WSDL for the Immunization Information System SOAP web
service ("IISServiceNew": `connectivityTest` and `submitSingleMessage`, SOAP
1.2, document/literal), copied unchanged from NIST's immunization test tool:
github.com/usnistgov/hit-iz-tool, `hit-iz-ws/src/main/resources/ws/cdc.wsdl`,
last changed in commit 861c79c781a152ff4410867ae82cbcef003da57c (checked
byte for byte on 2026-12-27). CDC's own page refuses automated downloads.

IZ Gateway's copy (`cdc-iis-2011.wsdl`, "IISService2011") was compared on
2026-12-27: the same operations, messages, elements and SOAP actions; it
takes its types from a separate schema.

The fault `Code` values are not given by the WSDL; cicada uses the ones
AIRA's own CDC WSDL server sends (github.com/immregistries/smm-tester,
`src/main/java/org/immregistries/smm/cdc/FaultDetail.java`).

The NIST repository has no licence file (GitHub reports none, 2026-12-27).
The file is an interface description, kept so the tests can check the
service against the operations and elements it names.
