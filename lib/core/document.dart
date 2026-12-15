import 'dart:typed_data';

import 'models.dart';

const maxDocumentBytes = 12 * 1024 * 1024;

enum DocumentFormat {
  pdf('PDF'),
  jpeg('JPEG'),
  png('PNG'),
  heif('HEIC/HEIF');

  const DocumentFormat(this.label);
  final String label;

  static DocumentFormat? detect(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxDocumentBytes) return null;
    bool startsWith(List<int> magic) =>
        bytes.length >= magic.length &&
        Iterable<int>.generate(magic.length).every((i) => bytes[i] == magic[i]);

    if (startsWith(const [37, 80, 68, 70, 45])) return pdf;
    if (startsWith(const [0xff, 0xd8, 0xff])) return jpeg;
    if (startsWith(const [137, 80, 78, 71, 13, 10, 26, 10])) return png;
    if (bytes.length >= 16 &&
        String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
      const stillImageBrands = ['heic', 'heix', 'heim', 'heis', 'mif1'];
      if (stillImageBrands.contains(
        String.fromCharCodes(bytes.sublist(8, 12)),
      )) {
        return heif;
      }
    }
    return null;
  }
}

class DocumentImport {
  const DocumentImport(this.name, this.bytes, this.pages);
  final String name;
  final Uint8List bytes;
  final List<DocumentPage> pages;
}

class DocumentBlob {
  const DocumentBlob(this.bytes, this.pages);
  final Uint8List bytes;
  final List<DocumentPage> pages;
}

typedef DocumentPage = ({int number, String text, String method});

class LabCandidate {
  const LabCandidate({
    required this.name,
    required this.rawValue,
    required this.unit,
    required this.reference,
    required this.page,
    required this.evidence,
    required this.method,
    this.firstLine,
    this.lastLine,
    this.date,
    this.lab = '',
  });

  final String name, rawValue, unit, reference, evidence, method, lab;
  final int page;
  final int? firstLine, lastLine;
  final DateTime? date;
  Map<String, Object?> toJson() => {
    'name': name,
    'rawValue': rawValue,
    'unit': unit,
    'reference': reference,
    'page': page,
    'firstLine': firstLine,
    'lastLine': lastLine,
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
    firstLine: fields['firstLine'] as int?,
    lastLine: fields['lastLine'] as int?,
    evidence: fields['evidence'] as String,
    method: fields['method'] as String,
    date: parseDay(fields['date'] as String? ?? ''),
    lab: fields['lab'] as String,
  );
}
