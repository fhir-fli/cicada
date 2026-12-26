class ClinicalHistory {
  new({this.guidelineCode, this.guidelineTitle});

  factory fromJson(Map<String, dynamic> json) {
    return ClinicalHistory(
      guidelineCode: json['guidelineCode'] as String?,
      guidelineTitle: json['guidelineTitle'] as String?,
    );
  }

  String? guidelineCode;
  String? guidelineTitle;

  Map<String, dynamic> toJson() {
    return {
      if (guidelineCode != null) 'guidelineCode': guidelineCode,
      if (guidelineTitle != null) 'guidelineTitle': guidelineTitle,
    };
  }
}
