import 'dart:convert';

import 'package:flutter/services.dart';

import 'document.dart';
import 'ledger.dart';
import 'models.dart';

Ledger demoLedger({DateTime? today}) {
  final now = today ?? DateTime.now();
  final ledger = Ledger(MemoryStore(), demo: true);
  void add(Kind kind, int days, Map<String, Object?> fields) => ledger.save(
    ledger.create(
      kind,
      fields,
      date: DateTime(now.year, now.month, now.day - days, 12),
    ),
  );
  add(Kind.profile, 0, {
    'name': 'Alex',
    'equipment': 'Mancuernas',
    'restrictions': '',
  });
  final weights = [
    74.4,
    74.2,
    74.35,
    73.65,
    73.8,
    73.35,
    73.55,
    72.95,
    73.1,
    72.65,
    72.8,
  ];
  for (var i = 0; i < weights.length; i++) {
    add(Kind.weight, (weights.length - 1 - i) * 3, {'value': weights[i]});
  }
  add(Kind.medication, 0, {
    'name': 'Medicación de ejemplo',
    'detail': 'Registro ficticio',
  });
  add(Kind.history, 5, {
    'title': 'Control de ejemplo',
    'type': 'Consulta',
    'note': 'Entrada sintética para explorar el historial.',
  });
  add(Kind.routine, 2, {
    'title': 'Fuerza · cuerpo completo',
    'exercise': 'Remo con mancuerna',
    'equipment': 'Mancuernas',
    'approved': true,
  });
  add(Kind.session, 2, {
    'title': 'Fuerza · cuerpo completo',
    'exercise': 'Remo con mancuerna',
    'sets': 3,
    'reps': 10,
  });
  add(Kind.session, 5, {
    'title': 'Fuerza · cuerpo completo',
    'exercise': 'Remo con mancuerna',
    'sets': 3,
    'reps': 8,
  });
  add(Kind.biomarker, 27, {
    'name': 'Glucosa',
    'value': 94,
    'unit': 'mg/dL',
    'rawValue': '94',
  });
  add(Kind.biomarker, 6, {
    'name': 'Glucosa',
    'value': 91,
    'unit': 'mg/dL',
    'rawValue': '91',
  });
  add(Kind.biomarker, 6, {
    'name': 'Hemoglobina',
    'value': 13.2,
    'unit': 'g/dL',
    'rawValue': '13,2',
  });
  return ledger;
}

DocumentImport syntheticPdf() {
  const lines = [
    'INFORME SINTETICO - SIN DATOS REALES',
    'Laboratorio: Laboratorio Sintetico',
    'Fecha de muestra: 08/12/2026',
    'Glucosa: 91 mg/dL 70 - 99',
    'Hemoglobina: 13,2 g/dL 12,0 - 16,0',
  ];
  final stream =
      'BT /F1 13 Tf 45 740 Td ${lines.map((l) => '($l) Tj 0 -24 Td').join(' ')} ET';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${stream.length} >>\nstream\n$stream\nendstream',
  ];
  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = pdf.length;
  pdf.write('xref\n0 6\n0000000000 65535 f \n');
  for (final offset in offsets) {
    pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  pdf.write('trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return DocumentImport(
    'Análisis sintético.pdf',
    Uint8List.fromList(ascii.encode(pdf.toString())),
    [(number: 1, text: lines.join('\n'), method: 'fixture')],
  );
}

const syntheticLabImageAsset = 'assets/synthetic/laboratorio.png';

const syntheticLabImageText =
    'INFORME SINTÉTICO · SIN DATOS REALES\n'
    'Laboratorio: Laboratorio Sintético\n'
    'Fecha de extracción: 8/12/2026 08:30\n'
    'Fecha de informe: 09/12/2026\n'
    'Determinación\tResultado\tUnidad\tReferencia\n'
    'Glucemia en ayunas\t94\tmg/dL\t70 - 99\n'
    'Hemoglobina glicosilada\t5,4\t%\t4,0 - 5,6\n'
    'Glóbulos blancos\t8.450\t/mm³\t4.000 - 10.000\n'
    'Colesterol HDL\t52\tmg/dL\t40 - 90\n'
    'TSH ultrasensible\t1,24\tµUI/mL\t0,40 - 4,00';

Future<DocumentImport> syntheticLabImage() async {
  final data = await rootBundle.load(syntheticLabImageAsset);
  return DocumentImport(
    'Laboratorio sintético.png',
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    const [
      (number: 1, text: syntheticLabImageText, method: 'fixture sintético'),
    ],
  );
}
