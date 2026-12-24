# HL7 Version 2 to FHIR mapping sources

`mappings/` is a verbatim copy of the `mappings/` folder of
https://github.com/HL7/v2-to-fhir at tag `1.0.0`, commit
`873b331b3890c8bc5d62ef9b4dabb41801aac70d`, fetched 2026-12-23. These CSV files are the
source HL7 builds the published ConceptMaps of HL7 Version 2 to FHIR 1.0.0
(`hl7.fhir.uv.v2mappings`) from. They are read here because the ConceptMaps leave out three
columns the mapping needs: the message map's Segment Map and References, and the segment and
data type maps' Data Type Mapping (HL7's converter, `ConverterImpl.addConstraints`, writes only
type, cardinality, assignment and vocabulary).

License: Apache License 2.0 (`LICENSE`, copied from the same commit). Nothing here is edited.
Corrections we apply when reading these files are listed, each with its reason, in
`lib/src/maps/errata.dart`.
