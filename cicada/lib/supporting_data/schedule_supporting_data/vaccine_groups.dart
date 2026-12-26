import 'package:cicada/cicada.dart';

class VaccineGroups {
  new({this.vaccineGroup});

  factory fromJson(Map<String, dynamic> json) {
    return VaccineGroups(
      vaccineGroup: (json['vaccineGroup'] as List<dynamic>?)
          ?.map((e) => VaccineGroup.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final List<VaccineGroup>? vaccineGroup;

  VaccineGroups copyWith({List<VaccineGroup>? vaccineGroup}) {
    return VaccineGroups(vaccineGroup: vaccineGroup ?? this.vaccineGroup);
  }

  Map<String, dynamic> toJson() {
    return {
      if (vaccineGroup != null)
        'vaccineGroup': vaccineGroup?.map((e) => e.toJson()).toList(),
    };
  }
}

class VaccineGroup {
  new({this.name, this.administerFullVaccineGroup});

  factory fromJson(Map<String, dynamic> json) {
    return VaccineGroup(
      name: json['name'] as String?,
      administerFullVaccineGroup: json['administerFullVaccineGroup'] == null
          ? null
          : Binary.fromJson(json['administerFullVaccineGroup'] as String),
    );
  }

  final String? name;
  final Binary? administerFullVaccineGroup;

  VaccineGroup copyWith({String? name, Binary? administerFullVaccineGroup}) {
    return VaccineGroup(
      name: name ?? this.name,
      administerFullVaccineGroup:
          administerFullVaccineGroup ?? this.administerFullVaccineGroup,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (name != null) 'name': name,
      if (administerFullVaccineGroup != null)
        'administerFullVaccineGroup': administerFullVaccineGroup?.toJson(),
    };
  }
}
