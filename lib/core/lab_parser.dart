import 'document.dart';
import 'models.dart';

const labParserVersion = 2;

// The order matters when one label is a prefix of another.
const _names = {
  r'gluc(?:emia|osa) en ayunas': 'Glucosa en ayunas',
  r'gluc(?:emia|osa) basal': 'Glucosa basal',
  r'gluc(?:emia|osa)(?: plasmatica)?': 'Glucosa',
  r'hemoglobina (?:glicosilada|glucosilada|glicada)(?:\s*\(hba1c\))?|hba1c':
      'Hemoglobina glicosilada',
  r'hemoglobina|hgb': 'Hemoglobina',
  r'hematocrito|hto|hct': 'Hematocrito',
  r'globulos blancos|recuento de leucocitos|leucocitos': 'Leucocitos',
  r'recuento de plaquetas|plaquetas': 'Plaquetas',
  r'globulos rojos|recuento de (?:hematies|eritrocitos)|hematies|eritrocitos':
      'Eritrocitos',
  r'creatinina(?: serica)?': 'Creatinina',
  r'urea(?: serica)?': 'Urea',
  r'(?:colesterol[ -]hdl|hdl[ -]colesterol|hdl)': 'Colesterol HDL',
  r'(?:colesterol[ -]ldl|ldl[ -]colesterol|ldl)': 'Colesterol LDL',
  r'colesterol total': 'Colesterol total',
  r'trigliceridos': 'Triglicéridos',
  r'tsh(?: ultrasensible)?': 'TSH',
  r't4 libre|tiroxina libre': 'T4 libre',
  r'ferritina': 'Ferritina',
  r'vitamina d|25[ -]oh vitamina d': 'Vitamina D',
  r'(?:got|ast)\s*\((?:ast|got)\)|got|ast|aspartato aminotransferasa': 'AST',
  r'(?:gpt|alt)\s*\((?:alt|gpt)\)|gpt|alt|alanina aminotransferasa': 'ALT',
  r'velocidad de eritrosedimentacion|eritrosedimentacion|vsg':
      'Eritrosedimentación',
  r'sodio(?: serico)?': 'Sodio',
  r'potasio(?: serico)?': 'Potasio',
};

final _labels = {
  for (final entry in _names.entries)
    RegExp(
      '^(?:${entry.key})'
      r'(?=[\s:;|=]|$)',
    ): entry.value,
};

const _number =
    r'(?:\d{1,3}(?:\.\d{3})+,\d+|\d{1,3}(?:\.\d{3}){2,}|\d+(?:[.,]\d+)?)';
const _unit =
    r'(?:mg\s*/\s*dL|g\s*/\s*dL|mg\s*/\s*L|g\s*/\s*L|'
    r'[µμu]UI\s*/\s*mL|mUI\s*/\s*L|UI\s*/\s*L|U\s*/\s*L|'
    r'(?:ng|pg|[µμu]g)\s*/\s*(?:mL|dL|L)|'
    r'(?:mmol|mEq)\s*/\s*L|mm\s*/\s*h|%'
    r'|(?:[x×]\s*)?10\s*(?:\^[369]|[³⁶⁹]|[369])\s*/\s*(?:[µμu]L|L)'
    r'|(?:c[eé]lulas\s*)?/\s*(?:[µμu]L|mm[³3]))';

final _measurement = RegExp(
  r'^\s*[:;|=]?\s*(' +
      _number +
      r')\s*(?:[;|]\s*)?(' +
      _unit +
      r')(?=\s|[;|]|$)\s*(?:[;|]\s*)?(.*)$',
  caseSensitive: false,
);
final _valueOnly = RegExp(r'^\s*[:;|=]?\s*' + _number + r'\s*$');
final _unitAtStart = RegExp(
  r'^\s*' + _unit + r'(?=\s|[;|]|$)',
  caseSensitive: false,
);
final _separatorOnly = RegExp(r'^\s*[:;|=]?\s*$');

final _resultLabel = RegExp(r'^resultado\s*[:=]\s*', caseSensitive: false);
final _referenceLabel = RegExp(
  r'^(?:referencia|valores de referencia|v\.\s*r\.)\s*[:=]\s*(.+)$',
  caseSensitive: false,
);

final _dateLabel = RegExp(
  r'^(fecha(?:\s+(?:de\s+|del\s+)?(?:toma(?:\s+de\s+muestra)?|extraccion|muestra|estudio|informe|emision))?)(?:\s*[:=]\s*|\s+)'
  r'(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})(?:\s+\d{1,2}:\d{2}(?::\d{2})?)?\s*$',
);
final _sampleLabel = RegExp(r'toma|extraccion|muestra|estudio');
final _labLabel = RegExp(
  r'^laboratorio(?: de analisis clinicos)?\s*[:=]\s*(.+)$',
);

String _fold(String value) => value
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('\u00a0', ' ');

/// Returns an editable numeric string only when the printed notation is clear.
String labValueForReview(String rawValue) {
  if (RegExp(r'^\d{1,3}(?:\.\d{3})+,\d+$').hasMatch(rawValue) ||
      RegExp(r'^\d{1,3}(?:\.\d{3}){2,}$').hasMatch(rawValue)) {
    return rawValue.replaceAll('.', '');
  }
  // A single dot before three digits can be either a decimal or grouping.
  if (RegExp(r'^[1-9]\d{0,2}\.\d{3}$').hasMatch(rawValue)) return '';
  return parseDecimal(rawValue) == null ? '' : rawValue;
}

List<LabCandidate> extractArgentineLab(List<DocumentPage> pages) {
  final samples = <DateTime>{};
  final dates = <DateTime>{};
  final labs = <String>{};
  for (final page in pages) {
    for (final raw in page.text.split('\n')) {
      final line = raw.trim();
      final dateMatch = _dateLabel.firstMatch(_fold(line));
      if (dateMatch != null) {
        final day = parseDay(
          '${dateMatch[4]}-${dateMatch[3]!.padLeft(2, '0')}-${dateMatch[2]!.padLeft(2, '0')}',
        );
        if (day != null) {
          (_sampleLabel.hasMatch(dateMatch[1]!) ? samples : dates).add(day);
        }
      }
      final lab = _labLabel.firstMatch(_fold(line));
      if (lab != null) {
        labs.add(line.substring(line.length - lab[1]!.length).trim());
      }
    }
  }
  final selectedDates = samples.isNotEmpty ? samples : dates;
  final date = selectedDates.length == 1 ? selectedDates.single : null;
  final lab = labs.length == 1 ? labs.single : '';

  final result = <LabCandidate>[];
  for (final page in pages) {
    final lines = page.text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final folded = _fold(line);
      for (final entry in _labels.entries) {
        final label = entry.key.firstMatch(folded);
        if (label == null) continue;
        var tail = line.substring(label.end);
        var last = i;
        if (_separatorOnly.hasMatch(tail) && last + 1 < lines.length) {
          tail = '$tail ${lines[++last].trim().replaceFirst(_resultLabel, '')}';
        }
        if (_valueOnly.hasMatch(tail) &&
            last + 1 < lines.length &&
            _unitAtStart.hasMatch(lines[last + 1])) {
          tail = '$tail ${lines[++last].trim()}';
        }
        final measurement = _measurement.firstMatch(tail);
        if (measurement != null) {
          var reference = measurement[3]!.trim();
          if (reference.isEmpty && last + 1 < lines.length) {
            final continuation = _referenceLabel.firstMatch(
              lines[last + 1].trim(),
            );
            if (continuation != null) {
              reference = continuation[1]!;
              last++;
            }
          }
          result.add(
            LabCandidate(
              name: entry.value,
              rawValue: measurement[1]!,
              unit: measurement[2]!,
              reference: reference,
              page: page.number,
              firstLine: i + 1,
              lastLine: last + 1,
              evidence: lines.sublist(i, last + 1).join('\n'),
              method: page.method,
              date: date,
              lab: lab,
            ),
          );
          i = last;
        }
        break;
      }
    }
  }
  return result;
}
