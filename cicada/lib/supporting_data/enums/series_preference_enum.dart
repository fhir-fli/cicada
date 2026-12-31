/// CDSi Series Preference: the rank that breaks a tie between scored series
/// (SELECTBEST-2). CDC's 4.66 data uses 1 to 10; until 2026-12-30 a 10 was
/// read as no preference at all ("HepB Twinrix 4-dose series"). A value this
/// does not know is an error, so the next one stops the build.
enum SeriesPreference {
  one,

  two,

  three,

  four,

  five,

  six,

  seven,

  eight,

  nine,

  ten,

  none;

  static SeriesPreference? fromString(String? string) {
    if (string == null) return null;
    final text = string.trim();
    if (text.isEmpty) return SeriesPreference.none;
    // Text that is not a number (n/a) states no preference. A number must
    // be one of the ranks below: one that is not must not pass as "none".
    final number = num.tryParse(text);
    if (number == null) return null;
    const ranks = [one, two, three, four, five, six, seven, eight, nine, ten];
    if (number != number.roundToDouble() ||
        number < 1 ||
        number > ranks.length) {
      throw FormatException('Series Preference $string has no case');
    }
    return ranks[number.toInt() - 1];
  }

  static SeriesPreference? fromJson(Object? json) => switch (json) {
    final String text => fromString(text),
    final num number => fromString('$number'),
    _ => null,
  };

  @override
  String toString() {
    switch (this) {
      case SeriesPreference.one:
        return '1';
      case SeriesPreference.two:
        return '2';
      case SeriesPreference.three:
        return '3';
      case SeriesPreference.four:
        return '4';
      case SeriesPreference.five:
        return '5';
      case SeriesPreference.six:
        return '6';
      case SeriesPreference.seven:
        return '7';
      case SeriesPreference.eight:
        return '8';
      case SeriesPreference.nine:
        return '9';
      case SeriesPreference.ten:
        return '10';
      case SeriesPreference.none:
        return '';
    }
  }

  String toJson() => toString();
}
