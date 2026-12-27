import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// CDC's local codes (VXC21 "Previous history of intussusception", ...) have
/// two preferred identifiers in HL7 Terminology's NamingSystem CDCLocal
/// (hl7.terminology.r4 7.2.0, read 2026-12-27): the OID
/// 2.16.840.1.114222.4.5.274 and its PHIN VADS URI. The map keys the OID; a
/// record under the URI, which HL7 Version 2 to FHIR conversions write,
/// matched nothing until 2026-12-27. CDSi 4.66 lists VXC21 under observation
/// 028 (rotavirus contraindication).
Parameters _case(String system) => Parameters.fromJson({
  'resourceType': 'Parameters',
  'parameter': [
    {'name': 'assessmentDate', 'valueDate': '2024-01-15'},
    {
      'name': 'patient',
      'resource': {
        'resourceType': 'Patient',
        'id': 'p',
        'gender': 'female',
        'birthDate': '2023-11-15',
      },
    },
    {
      'name': 'condition',
      'resource': {
        'resourceType': 'Condition',
        'id': 'c',
        'clinicalStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': 'active',
            },
          ],
        },
        'code': {
          'coding': [
            {'system': system, 'code': 'VXC21'},
          ],
        },
        'subject': {'reference': 'Patient/p'},
      },
    },
  ],
});

String _rotavirus(Parameters input) {
  final out = forecastFromParameters(input);
  for (final p in out.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is! ImmunizationRecommendation) continue;
    for (final rec in r.recommendation) {
      if (rec.targetDisease?.text?.valueString != 'Rotavirus') continue;
      return rec.forecastStatus.coding!
          .firstWhere(
            (c) =>
                c.system?.valueString ==
                'http://hl7.org/fhir/us/immds/CodeSystem/ForecastStatus',
          )
          .code
          .toString();
    }
  }
  throw StateError('no rotavirus recommendation');
}

void main() {
  test('VXC21 under the OID contraindicates rotavirus', () {
    expect(
      _rotavirus(_case('urn:oid:2.16.840.1.114222.4.5.274')),
      'contraindicated',
    );
  });

  test('VXC21 under the PHIN VADS URI does too', () {
    expect(
      _rotavirus(
        _case(
          'https://phinvads.cdc.gov/vads/ViewCodeSystem.action?id=2.16.840.1.114222.4.5.274',
        ),
      ),
      'contraindicated',
    );
  });
}
