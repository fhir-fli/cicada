import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

class VaxObservations {
  VaxObservations({this.observation, this.pregnancyDating});

  factory VaxObservations.fromJson(Map<String, dynamic> json) {
    return VaxObservations(
      observation:
          (json['observation'] as List<dynamic>?)
              ?.map((e) => VaxObservation.fromJson(e as Map<String, dynamic>))
              .toList(),
    );
  }

  final List<VaxObservation>? observation;

  /// The current pregnancy's dating from chart codes, when the patient is
  /// pregnant on the assessment date and no observation 170 was sent
  /// ([pregnancyDating]).
  final PregnancyDating? pregnancyDating;

  VaxObservations copyWith({
    List<VaxObservation>? observation,
    PregnancyDating? pregnancyDating,
  }) {
    return VaxObservations(
      observation: observation ?? this.observation,
      pregnancyDating: pregnancyDating ?? this.pregnancyDating,
    );
  }

  /// The observations [targetDisease]'s series read: with observation 170,
  /// Onset of pregnancy, dated from the chart when none was sent
  /// ([PregnancyDating.week0For]; OpenEvidence 2026-12-24, 1a-1c). Without a
  /// week 0 for that disease, observation 170 is absent and the series'
  /// interval from it is unknown (CALCDTINT-9 has no date to read).
  VaxObservations forDisease(String targetDisease) {
    final dating = pregnancyDating;
    if (dating == null) return this;
    final week0 = dating.week0For(targetDisease);
    if (week0 == null) return this;
    final template =
        activeScheduleData.observations?.observation
            ?.where((o) => o.observationCode == onsetOfPregnancyObservation)
            .firstOrNull;
    if (template == null) return this;
    return VaxObservations(
      observation: [
        ...?observation,
        template.copyWith(period: Period(start: week0.toFhirDateTime())),
      ],
      pregnancyDating: dating,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (observation != null)
        'observation': observation?.map((e) => e.toJson()).toList(),
    };
  }

  List<int>? get codesAsInt {
    if (observation == null) {
      return null;
    } else {
      final codes =
          observation!.map((e) => e.codeAsInt ?? -1).toList()
            ..removeWhere((element) => element == -1);
      return codes;
    }
  }

  int codeIndex(String code) {
    final codes = codesAsInt;
    if (codes == null) {
      return -1;
    } else {
      final codeInt = int.tryParse(code);
      if (codeInt == null) {
        return -1;
      } else {
        return codes.indexOf(codeInt);
      }
    }
  }
}

class VaxObservation {
  VaxObservation({
    this.observationCode,
    this.observationTitle,
    this.group,
    this.indicationText,
    this.contraindicationText,
    this.clarifyingText,
    this.codedValues,
    this.period,
  });

  factory VaxObservation.fromJson(Map<String, dynamic> json) {
    return VaxObservation(
      observationCode: json['observationCode'] as String?,
      observationTitle: json['observationTitle'] as String?,
      group: json['group'] as String?,
      indicationText: json['indicationText'] as String?,
      contraindicationText: json['contraindicationText'] as String?,
      clarifyingText: json['clarifyingText'] as String?,
      codedValues:
          json['codedValues'] == null
              ? null
              : CodedValues.fromJson(
                json['codedValues'] as Map<String, dynamic>,
              ),
      period:
          json['period'] == null
              ? null
              : Period.fromJson(json['period'] as Map<String, dynamic>),
    );
  }

  final String? observationCode;
  final String? observationTitle;
  final String? group;
  final String? indicationText;
  final String? contraindicationText;
  final String? clarifyingText;
  final CodedValues? codedValues;
  final Period? period;

  /// Whether this observation holds on [date]: its period starts on or before
  /// it and ends after it, a missing start or end open. The test the
  /// vaccine-level contraindication check applies (Table 7-5 at the
  /// assessment date).
  bool isCurrentOn(VaxDate date) =>
      VaxDate.fromNullableDateTime(period?.start?.valueDateTime, false) <=
          date &&
      date < VaxDate.fromNullableDateTime(period?.end?.valueDateTime, true);

  VaxObservation copyWith({
    String? observationCode,
    String? observationTitle,
    String? group,
    String? indicationText,
    String? contraindicationText,
    String? clarifyingText,
    CodedValues? codedValues,
    Period? period,
  }) {
    return VaxObservation(
      observationCode: observationCode ?? this.observationCode,
      observationTitle: observationTitle ?? this.observationTitle,
      group: group ?? this.group,
      indicationText: indicationText ?? this.indicationText,
      contraindicationText: contraindicationText ?? this.contraindicationText,
      clarifyingText: clarifyingText ?? this.clarifyingText,
      codedValues: codedValues ?? this.codedValues,
      period: period ?? this.period,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (observationCode != null) 'observationCode': observationCode,
      if (observationTitle != null) 'observationTitle': observationTitle,
      if (group != null) 'group': group,
      if (indicationText != null) 'indicationText': indicationText,
      if (contraindicationText != null)
        'contraindicationText': contraindicationText,
      if (clarifyingText != null) 'clarifyingText': clarifyingText,
      if (codedValues != null) 'codedValues': codedValues?.toJson(),
      if (period != null) 'period': period?.toJson(),
    };
  }

  int? get codeAsInt =>
      observationCode == null ? null : int.tryParse(observationCode!);
}

class CodedValues {
  CodedValues({this.codedValue});

  factory CodedValues.fromJson(Map<String, dynamic> json) {
    return CodedValues(
      codedValue:
          (json['codedValue'] as List<dynamic>?)
              ?.map((e) => CodedValue.fromJson(e as Map<String, dynamic>))
              .toList(),
    );
  }

  final List<CodedValue>? codedValue;

  Map<String, dynamic> toJson() {
    return {
      if (codedValue != null)
        'codedValue': codedValue?.map((e) => e.toJson()).toList(),
    };
  }
}

class CodedValue {
  CodedValue({
    this.code,
    this.codeSystem,
    this.text,
  });

  factory CodedValue.fromJson(Map<String, dynamic> json) {
    return CodedValue(
      code: json['code'] as String?,
      codeSystem: json['codeSystem'] as String?,
      text: json['text'] as String?,
    );
  }

  final String? code;
  final String? codeSystem;
  final String? text;

  Map<String, dynamic> toJson() {
    return {
      if (code != null) 'code': code,
      if (codeSystem != null) 'codeSystem': codeSystem,
      if (text != null) 'text': text,
    };
  }
}
