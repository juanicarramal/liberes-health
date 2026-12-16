import 'package:intl/intl.dart';

enum Kind {
  profile,
  weight,
  medication,
  history,
  document,
  biomarker,
  routine,
  routineExercise,
  session,
  sessionExercise,
  sleep,
  symptom,
  composition,
  medicationUse,
  nutrition,
  hydration,
  habit,
  substance,
}

enum Origin {
  declared('Declarado'),
  reviewed('Revisado por vos'),
  derived('Calculado'),
  synthetic('Sintético');

  const Origin(this.label);
  final String label;
}

String dayKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

DateTime? parseDay(String input) {
  final text = input.trim();
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
  final day = DateTime.tryParse(text);
  return day != null && dayKey(day) == text ? day : null;
}

String shortDate(DateTime value) => DateFormat('d MMM', 'es_AR').format(value);
String fullDate(DateTime value) =>
    DateFormat("EEEE d 'de' MMMM", 'es_AR').format(value);
String decimal(num value, {int digits = 1}) =>
    NumberFormat.decimalPatternDigits(
      locale: 'es_AR',
      decimalDigits: digits,
    ).format(value);

double? parseDecimal(String input) {
  final text = input.trim();
  if (!RegExp(r'^[+-]?\d+(?:[.,]\d+)?$').hasMatch(text)) return null;
  final value = double.tryParse(text.replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

class Record {
  Record({
    required this.id,
    required this.kind,
    required this.date,
    required this.origin,
    required Map<String, Object?> fields,
  }) : fields = Map.unmodifiable(fields);

  final String id;
  final Kind kind;
  final DateTime date;
  final Origin origin;
  final Map<String, Object?> fields;

  String text(String key) => fields[key] as String? ?? '';
  double? number(String key) => (fields[key] as num?)?.toDouble();
  bool flag(String key) => fields[key] == true;
}
