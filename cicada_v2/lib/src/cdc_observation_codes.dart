/// The LOINC codes the CDC immunization guide lists for OBX-3, and LOINC's
/// check digit.
library;

/// CDC-defined table NIP003 "Observation identifiers", HL7 Version 2.5.1
/// Implementation Guide for Immunization Messaging, release 1.5 (2014-10-01),
/// every LOINC code in the table (read 2026-12-24 from the guide's text; 28
/// codes).
const Set<String> cdcObservationLoincCodes = {
  '29768-9', '29769-7', '30944-3', '30945-0', '30946-8', '30956-7', //
  '30963-3', '30973-2', '30979-9', '30980-7', '30981-5', '30982-3', //
  '31044-1', '38890-0', '46249-9', '46250-7', '59777-3', '59778-1', //
  '59779-9', '59780-7', '59781-5', '59782-3', '59783-1', '59784-9', //
  '59785-6', '64994-7', '69764-9', '75505-8', //
};

/// Whether [code] has LOINC's form, digits, a hyphen and a check digit, and
/// the check digit is right by the mod 10 (Luhn) algorithm over the digits
/// before the hyphen: from the right, every other digit starting with the
/// first is doubled and its digits summed, and the check digit brings the
/// total to a multiple of 10. Checked 2026-12-24 against all 28 codes of
/// [cdcObservationLoincCodes] (test/cdc_observation_codes_test.dart).
bool isValidLoinc(String code) {
  final m = RegExp(r'^(\d{1,7})-(\d)$').firstMatch(code);
  if (m == null) return false;
  final digits = m[1]!.split('').map(int.parse).toList().reversed.toList();
  var total = 0;
  for (var i = 0; i < digits.length; i++) {
    var d = digits[i];
    if (i.isEven) {
      d *= 2;
      if (d > 9) d -= 9;
    }
    total += d;
  }
  return (10 - total % 10) % 10 == int.parse(m[2]!);
}
