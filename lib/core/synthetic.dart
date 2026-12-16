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
    'trainingLevel': 'beginner',
    'trainingGoal': 'general',
    'trainingDays': 3,
    'trainingRestrictions': 'Sin restricciones informadas',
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
  // Create a multi-exercise routine
  final routine = ledger.create(Kind.routine, {
    'title': 'Fuerza · cuerpo completo',
    'equipment': 'Mancuernas',
    'place': 'Casa',
    'approved': true,
    'approvedRestrictions': '',
    'exerciseCount': 3,
  }, date: DateTime(now.year, now.month, now.day - 2, 12));
  ledger.save(routine);

  // Add routine exercises
  final routineExercises = [
    {
      'routineId': routine.id,
      'exercise': 'Remo con mancuerna',
      'equipment': 'Mancuernas',
      'targetSets': 3.0,
      'repRangeMin': 8.0,
      'repRangeMax': 12.0,
      'targetRpe': 8.0,
      'restTime': 90.0,
      'order': 0,
    },
    {
      'exercise': 'Press con mancuernas',
      'equipment': 'Mancuernas',
      'targetSets': 3.0,
      'repRangeMin': 8.0,
      'repRangeMax': 12.0,
      'targetRpe': 8.0,
      'restTime': 90.0,
      'order': 1,
    },
    {
      'exercise': 'Sentadilla con mancuerna',
      'equipment': 'Mancuernas',
      'targetSets': 3.0,
      'repRangeMin': 10.0,
      'repRangeMax': 15.0,
      'targetRpe': 7.0,
      'restTime': 120.0,
      'order': 2,
    },
  ];

  for (final re in routineExercises) {
    ledger.save(ledger.create(Kind.routineExercise, {
      'routineId': routine.id,
      ...re,
    }, date: DateTime(now.year, now.month, now.day - 2, 12)));
  }

  // Session 1 (2 days ago)
  final session1 = ledger.create(Kind.session, {
    'title': 'Fuerza · cuerpo completo',
    'routineId': routine.id,
    'approvedRestrictions': '',
    'exerciseCount': 3,
  }, date: DateTime(now.year, now.month, now.day - 2, 12));
  ledger.save(session1);

  // Session 1 exercises with heterogeneous series
  final session1Exercises = [
    // Remo con mancuerna - 3 sets
    {'exercise': 'Remo con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 1, 'load': 12.0, 'reps': 10, 'rpe': 8.0, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Remo con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 2, 'load': 12.0, 'reps': 9, 'rpe': 8.5, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Remo con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 3, 'load': 10.0, 'reps': 10, 'rpe': 8.0, 'rest': 90, 'duration': 1.5, 'pain': 0},
    // Press con mancuernas - 3 sets
    {'exercise': 'Press con mancuernas', 'equipment': 'Mancuernas', 'setNumber': 1, 'load': 14.0, 'reps': 10, 'rpe': 8.0, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Press con mancuernas', 'equipment': 'Mancuernas', 'setNumber': 2, 'load': 14.0, 'reps': 9, 'rpe': 8.5, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Press con mancuernas', 'equipment': 'Mancuernas', 'setNumber': 3, 'load': 12.0, 'reps': 10, 'rpe': 8.0, 'rest': 90, 'duration': 1.5, 'pain': 0},
    // Sentadilla con mancuerna - 3 sets
    {'exercise': 'Sentadilla con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 1, 'load': 16.0, 'reps': 12, 'rpe': 7.0, 'rest': 120, 'duration': 2.0, 'pain': 0},
    {'exercise': 'Sentadilla con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 2, 'load': 16.0, 'reps': 11, 'rpe': 7.5, 'rest': 120, 'duration': 2.0, 'pain': 0},
    {'exercise': 'Sentadilla con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 3, 'load': 14.0, 'reps': 12, 'rpe': 7.0, 'rest': 120, 'duration': 2.0, 'pain': 0},
  ];

  for (final se in session1Exercises) {
    ledger.save(ledger.create(Kind.sessionExercise, {
      'sessionId': session1.id,
      ...se,
    }, date: DateTime(now.year, now.month, now.day - 2, 12)));
  }

  // Session 2 (5 days ago)
  final session2 = ledger.create(Kind.session, {
    'title': 'Fuerza · cuerpo completo',
    'routineId': routine.id,
    'approvedRestrictions': '',
    'exerciseCount': 3,
  }, date: DateTime(now.year, now.month, now.day - 5, 12));
  ledger.save(session2);

  final session2Exercises = [
    // Remo con mancuerna - 3 sets
    {'exercise': 'Remo con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 1, 'load': 10.0, 'reps': 8, 'rpe': 7.5, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Remo con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 2, 'load': 10.0, 'reps': 8, 'rpe': 8.0, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Remo con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 3, 'load': 10.0, 'reps': 7, 'rpe': 8.5, 'rest': 90, 'duration': 1.5, 'pain': 0},
    // Press con mancuernas - 3 sets
    {'exercise': 'Press con mancuernas', 'equipment': 'Mancuernas', 'setNumber': 1, 'load': 12.0, 'reps': 8, 'rpe': 7.5, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Press con mancuernas', 'equipment': 'Mancuernas', 'setNumber': 2, 'load': 12.0, 'reps': 8, 'rpe': 8.0, 'rest': 90, 'duration': 1.5, 'pain': 0},
    {'exercise': 'Press con mancuernas', 'equipment': 'Mancuernas', 'setNumber': 3, 'load': 12.0, 'reps': 7, 'rpe': 8.5, 'rest': 90, 'duration': 1.5, 'pain': 0},
    // Sentadilla con mancuerna - 3 sets
    {'exercise': 'Sentadilla con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 1, 'load': 14.0, 'reps': 10, 'rpe': 6.5, 'rest': 120, 'duration': 2.0, 'pain': 0},
    {'exercise': 'Sentadilla con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 2, 'load': 14.0, 'reps': 10, 'rpe': 7.0, 'rest': 120, 'duration': 2.0, 'pain': 0},
    {'exercise': 'Sentadilla con mancuerna', 'equipment': 'Mancuernas', 'setNumber': 3, 'load': 12.0, 'reps': 10, 'rpe': 6.5, 'rest': 120, 'duration': 2.0, 'pain': 0},
  ];

  for (final se in session2Exercises) {
    ledger.save(ledger.create(Kind.sessionExercise, {
      'sessionId': session2.id,
      ...se,
    }, date: DateTime(now.year, now.month, now.day - 5, 12)));
  }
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

  // Sueño y bienestar (HI-DEMO)
  final sleepData = [
    (days: 1, duration: 7.5, quality: 'Buena'),
    (days: 2, duration: 6.8, quality: 'Regular'),
    (days: 3, duration: 8.2, quality: 'Muy buena'),
    (days: 4, duration: 7.0, quality: 'Buena'),
    (days: 5, duration: 6.5, quality: 'Regular'),
    (days: 6, duration: 7.8, quality: 'Buena'),
    (days: 7, duration: 7.2, quality: 'Buena'),
  ];
  for (final sleep in sleepData) {
    add(Kind.sleep, sleep.days, {
      'duration': sleep.duration,
      'value': sleep.duration,
      'quality': sleep.quality,
      'note': 'Registro sintético',
    });
  }

  // Síntomas y composición
  add(Kind.symptom, 3, {
    'name': 'Fatiga leve',
    'severity': 3.0,
    'bodyArea': 'General',
    'note': 'Después de entrenamiento intenso',
  });
  add(Kind.composition, 7, {
    'name': 'Grasa corporal',
    'value': 18.5,
    'unit': '%',
    'note': 'Medición sintética',
  });
  add(Kind.composition, 7, {
    'name': 'Masa muscular',
    'value': 32.0,
    'unit': 'kg',
    'note': 'Medición sintética',
  });

  // Nutrición (HI-DEMO)
  final nutritionData = [
    (days: 0, name: 'Avena arrollada', foodId: 'avena', amount: 230, meal: 'Desayuno', energy: 150, protein: 5, carbs: 27, fat: 3),
    (days: 0, name: 'Huevo', foodId: 'huevo', amount: 100, meal: 'Desayuno', energy: 140, protein: 12, carbs: 1, fat: 10),
    (days: 0, name: 'Pollo (pechuga)', foodId: 'pollo', amount: 120, meal: 'Almuerzo', energy: 165, protein: 31, carbs: 0, fat: 3.6),
    (days: 0, name: 'Arroz blanco', foodId: 'arroz', amount: 185, meal: 'Almuerzo', energy: 205, protein: 4.3, carbs: 45, fat: 0.4),
    (days: 0, name: 'Banana', foodId: 'banana', amount: 118, meal: 'Merienda', energy: 105, protein: 1.3, carbs: 27, fat: 0.4),
    (days: 1, name: 'Café con leche', foodId: 'cafe-con-leche', amount: 200, meal: 'Desayuno', energy: 80, protein: 6, carbs: 9, fat: 4),
    (days: 1, name: 'Medialuna', foodId: 'medialuna', amount: 60, meal: 'Desayuno', energy: 230, protein: 4, carbs: 32, fat: 9),
    (days: 1, name: 'Carne vacuna (asado)', foodId: 'carne-vacuna', amount: 150, meal: 'Almuerzo', energy: 250, protein: 35, carbs: 0, fat: 12),
    (days: 1, name: 'Ensalada mixta', foodId: 'ensalada-mixta', amount: 200, meal: 'Almuerzo', energy: 80, protein: 2, carbs: 8, fat: 5),
    (days: 2, name: 'Yogur natural', foodId: 'yogur', amount: 125, meal: 'Desayuno', energy: 75, protein: 4, carbs: 6, fat: 4),
    (days: 2, name: 'Empanada de carne', foodId: 'empanada-carne', amount: 130, meal: 'Almuerzo', energy: 290, protein: 11, carbs: 28, fat: 15),
  ];
  for (final food in nutritionData) {
    add(Kind.nutrition, food.days, {
      'name': food.name,
      'foodId': food.foodId,
      'amount': food.amount,
      'unit': 'g',
      'meal': food.meal,
      'energy': food.energy,
      'protein': food.protein,
      'carbohydrates': food.carbs,
      'fat': food.fat,
      'source': 'base local sintética',
      'note': 'Registro sintético para demo',
    });
  }

  // Hidratación
  add(Kind.hydration, 0, {
    'value': 500.0,
    'name': 'Agua',
    'note': 'Mañana',
  });
  add(Kind.hydration, 0, {
    'value': 750.0,
    'name': 'Agua',
    'note': 'Tarde',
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
