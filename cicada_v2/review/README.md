# Review files

Written by the tools in `tool/`; rerun them after any change to the mapping
files or the errata.

- `hl7_map_closure.tsv` (`generate_maps.dart`): every link followed from
  VXU_V04, the file it resolved to, and whether the name matched exactly or
  only ignoring case, spaces and '/' ("folded", HL7's converter's own rule).
- `hl7_map_conditions.tsv` (`list_conditions.dart`): every row with a
  condition. `hl7_map_condition_parses.tsv` (`parse_all_conditions.dart`):
  how each distinct ANTLR cell parsed.
- `conceptmap_check.tsv` (`check_against_conceptmaps.dart`): our maps against
  HL7's published ConceptMaps (hl7.fhir.uv.v2mappings 1.0.0). 2026-12-23: 145
  match, 3 differ, 6 have no ConceptMap. The 3 differences are ours on
  purpose: PV2-9 and DLN.1 carry a correction from `cellErrata` that HL7's
  copy does not, and table 0301 code `L,M,N` is a real v2-0301 code that
  HL7's converter cut to `L`.
- `table_0396_check.tsv` (`check_table_0396.dart`): each table 0396 entry is a
  code of CodeSystem v2-0396 and its URL a preferred NamingSystem address;
  each PHIN VADS entry (NIP001, NIP002) a v2-0396 code whose OID is the
  system of a PHIN VADS value set.
- `narrative_options.tsv` (`list_narrative_options.dart`): every narrative
  condition in the VXU chain (76 cells, 75 options on 2026-12-24) with the
  option cicada takes and why; the tool fails if a cell has no option or an
  option no cell.
- `r4b_differences.tsv` (`list_r4b_differences.dart <r4 core> <r4b core>`):
  every element that differs between FHIR 4.0.1, which the maps target, and
  R4B 4.3.0, which our fhir_r4 reads. 2026-12-24: 158 differences, 3 in types
  the VXU chain writes (Extension.value[x] types, Group.member.entity and
  Observation.subject targets); none changes what the interpreter writes.
- `msconv_differences.tsv` (`run_msconv_comparison.sh <work dir>`): the
  four VXU samples of Microsoft's FHIR-Converter (MIT, in
  test/fixtures/microsoft_fhir_converter) converted by cicada and compared
  both ways with Microsoft's expected Bundles. Every unpaired resource and
  every differing leaf has a class and a reason from
  `msconv_difference_rules.tsv`; the script fails if a row has no rule or a
  rule no row. 2026-12-24, after OpenEvidence's rulings were applied: 412
  rows; 247 HL7 map (ours follows a row Microsoft does not), 31 Microsoft
  scope (IN1, IN2, GT1, TQ1, outside the HL7 VXU map), 26 OE ruling, 26
  placeholder systems, 24 text only, 13 time zone, 10 local rule, 10 source
  defect, 7 pairing, 6 Microsoft CDC layer, 4 Microsoft extension, 3 source
  gap, 3 R4, 1 CDC rule, 1 Microsoft default.
- `source_defects.tsv` (by hand): defects in HL7's maps that cicada reports
  and does not correct, each with why; the corrected ones are in
  lib/src/maps/errata.dart.
