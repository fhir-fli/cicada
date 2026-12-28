import 'package:cicada/cicada.dart';

/// OpenEvidence 2026-12-28 (oe_answers/therapy-wait-hiv-mmr-2026-12-28.md,
/// question 2): with HIV recorded and no CD4 result, "show MMR as needed but
/// on hold until a CD4 result is confirmed"; "If the engine can only show
/// 'due' or 'not recommended,' use 'not recommended until confirmed' for the
/// no-CD4 row"; and for varicella, "apply the same hold". CDC defines the
/// absence of severe immunosuppression by documented CD4 values, and the
/// engine reads none, so a CD4 result reaches it only as an observation that
/// states the immune status.

/// CDSi 186 HIV Infection.
const Set<String> hivObservations = {'186'};

/// HIV with its immune status stated: CDSi 154 (HIV/AIDS - severely
/// immunocompromised), 155 (not severely immunocompromised) and 026 ("Persons
/// with perinatal HIV infection who do not have evidence of severe
/// immunosuppression and who were vaccinated with MMR before establishment
/// of antiviral therapy [ART]", schedule supporting data 4.66, read
/// 2026-12-28, verbatim).
const Set<String> hivStatusObservations = {'154', '155', '026'};

/// The antigens held: MMR's three and varicella.
const Set<String> hivHeldAntigens = {
  'Measles',
  'Mumps',
  'Rubella',
  'Varicella',
};

/// Whether HIV infection is recorded with no immune status (154, 155).
bool hivCd4Unconfirmed(List<VaxObservation>? observations) {
  final codes = {
    for (final o in observations ?? const <VaxObservation>[]) o.observationCode,
  };
  return codes.any(hivObservations.contains) &&
      !codes.any(hivStatusObservations.contains);
}

/// OpenEvidence's suggested note, with varicella added as it ruled.
const String hivCd4HoldText =
    'MMR and varicella vaccine are needed but on hold. HIV infection is '
    'recorded with no current CD4 result, and ART is not confirmed. Check '
    'CD4 percentage and count now, and confirm ART status and dates. Give '
    'MMR promptly if CD4 criteria are met. If exposed to measles, seek urgent '
    'advice about immune globulin.';

/// The contraindication that holds [hivHeldAntigens], on observation 186.
final GroupContraindication hivCd4Hold = GroupContraindication(
  observationCode: '186',
  observationTitle: 'HIV Infection',
  contraindicationText: hivCd4HoldText,
);
