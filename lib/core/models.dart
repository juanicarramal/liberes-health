import 'package:intl/intl.dart';

enum Kind {
  profile,
  weight,
  medication,
  history,
  document,
  biomarker,
  routine,
  session,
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

typedef PdfPage = ({int number, String text, String method});

class LabCandidate {
  const LabCandidate({
    required this.name,
    required this.rawValue,
    required this.unit,
    required this.reference,
    required this.page,
    required this.evidence,
    required this.method,
    this.date,
    this.lab = '',
  });

  final String name, rawValue, unit, reference, evidence, method, lab;
  final int page;
  final DateTime? date;
  Map<String, Object?> toJson() => {
    'name': name,
    'rawValue': rawValue,
    'unit': unit,
    'reference': reference,
    'page': page,
    'evidence': evidence,
    'method': method,
    'date': date == null ? null : dayKey(date!),
    'lab': lab,
  };

  factory LabCandidate.fromJson(Map<String, Object?> fields) => LabCandidate(
    name: fields['name'] as String,
    rawValue: fields['rawValue'] as String,
    unit: fields['unit'] as String,
    reference: fields['reference'] as String,
    page: fields['page'] as int,
    evidence: fields['evidence'] as String,
    method: fields['method'] as String,
    date: parseDay(fields['date'] as String? ?? ''),
    lab: fields['lab'] as String,
  );
}

List<LabCandidate> extractArgentineLab(List<PdfPage> pages) {
  final result = <LabCandidate>[];
  final names = RegExp(
    r'^(Glucemia(?: en ayunas)?|Glucosa(?: en ayunas)?|Hemoglobina(?: glicosilada)?|Hematocrito|Creatinina|Colesterol (?:total|HDL|LDL)|Triglicéridos|TSH|Ferritina|Vitamina D|Leucocitos|Plaquetas)\b',
    caseSensitive: false,
  );
  final value = RegExp(
    r'^\s*[:=]?\s*(\d+(?:[.,]\d+)?)\s*(mg/d[lL]|g/d[lL]|µUI/m[lL]|uUI/m[lL]|mUI/[lL]|ng/m[lL]|%|/µ[lL]|mmol/[lL])(?=\s|$)\s*(.*)$',
    caseSensitive: false,
  );
  final dateLabel = RegExp(
    r'^fecha(?: de (?:extracci[oó]n|muestra|estudio|informe))?\s*:\s*(\d{2})/(\d{2})/(\d{4})\s*$',
    caseSensitive: false,
    multiLine: true,
  );
  final labLabel = RegExp(
    r'^laboratorio\s*:\s*(.+)$',
    caseSensitive: false,
    multiLine: true,
  );
  final documentDates = <DateTime>{};
  final documentLabs = <String>{};
  for (final page in pages) {
    for (final match in dateLabel.allMatches(page.text)) {
      final day = parseDay('${match[3]}-${match[2]}-${match[1]}');
      if (day != null) documentDates.add(day);
    }
    for (final match in labLabel.allMatches(page.text)) {
      final lab = match[1]!.trim();
      if (lab.isNotEmpty) documentLabs.add(lab);
    }
  }
  for (final page in pages) {
    for (final line in page.text.split('\n').map((value) => value.trim())) {
      final match = names.firstMatch(line);
      if (match == null) continue;
      final measurement = value.firstMatch(line.substring(match.end));
      if (measurement == null) continue;
      final name = match[0]!;
      result.add(
        LabCandidate(
          name: RegExp(r'^gluc', caseSensitive: false).hasMatch(name)
              ? (name.toLowerCase().endsWith('en ayunas')
                    ? 'Glucosa en ayunas'
                    : 'Glucosa')
              : name.toUpperCase() == 'TSH'
              ? 'TSH'
              : name[0].toUpperCase() + name.substring(1).toLowerCase(),
          rawValue: measurement[1]!,
          unit: measurement[2]!,
          reference: measurement[3]!,
          page: page.number,
          evidence: line,
          method: page.method,
          date: documentDates.length == 1 ? documentDates.single : null,
          lab: documentLabs.length == 1 ? documentLabs.single : '',
        ),
      );
    }
  }
  return result;
}
