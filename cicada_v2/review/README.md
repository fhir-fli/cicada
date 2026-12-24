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
  code of CodeSystem v2-0396 and its URL a preferred NamingSystem address.
