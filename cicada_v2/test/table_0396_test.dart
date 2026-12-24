import 'package:cicada_v2/src/table_0396.dart';
import 'package:test/test.dart';

void main() {
  test('names in the CDC guide map to HL7 Terminology preferred URLs', () {
    expect(systemForCodingSystem('CVX'), 'http://hl7.org/fhir/sid/cvx');
    expect(systemForCodingSystem('MVX'), 'http://hl7.org/fhir/sid/mvx');
    expect(systemForCodingSystem('SCT'), 'http://snomed.info/sct');
    expect(systemForCodingSystem('I10'), 'http://hl7.org/fhir/sid/icd-10');
  });

  test('HL7nnnn is the address HL7 Terminology gives the table', () {
    expect(
      systemForCodingSystem('HL70064'),
      'http://terminology.hl7.org/CodeSystem/v2-0064',
    );
    // Not always v2-nnnn: HL7 Terminology gives each table its own address.
    expect(systemForCodingSystem('HL70292'), 'http://hl7.org/fhir/sid/cvx');
    expect(systemForCodingSystem('HL70227'), 'http://hl7.org/fhir/sid/mvx');
    expect(
      systemForCodingSystem('HL70136'),
      'http://terminology.hl7.org/CodeSystem/v2-0532',
    );
    // A table HL7 Terminology gives no address.
    expect(systemForCodingSystem('HL70078'), isNull);
    // Table 0396 restricts HL7nnnn to four digits.
    expect(systemForCodingSystem('HL701'), isNull);
  });

  test('an unknown or local name gets no system', () {
    expect(systemForCodingSystem('99ABC'), isNull);
    expect(systemForCodingSystem('L'), isNull);
    expect(systemForCodingSystem('cvx'), isNull);
  });
}
