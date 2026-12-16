/// Tests del motor de rutinas y catálogo de ejercicios (HI04-MVP).
///
/// Verifica selección por equipo, restricciones, sustitución, parámetros
/// y no regresión. Todo determinístico y offline.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:liberes_health/core/routine_engine.dart';
import 'package:liberes_health/features/training/exercise_catalog.dart';

void main() {
  group('ExerciseCatalog', () {
    test('contiene al menos 30 ejercicios', () {
      expect(exerciseCatalog.length, greaterThanOrEqualTo(30));
    });

    test('todos los ejercicios tienen ID único', () {
      final ids = exerciseCatalog.map((e) => e.id).toSet();
      expect(ids.length, exerciseCatalog.length);
    });

    test('todos los ejercicios tienen instrucciones', () {
      for (final exercise in exerciseCatalog) {
        expect(exercise.instructions, isNotEmpty,
            reason: '${exercise.name} sin instrucciones');
      }
    });

    test('todos los ejercicios tienen músculos asignados', () {
      for (final exercise in exerciseCatalog) {
        expect(exercise.muscles, isNotEmpty,
            reason: '${exercise.name} sin músculos');
      }
    });

    test('todos los ejercicios tienen al menos una alternativa', () {
      for (final exercise in exerciseCatalog) {
        expect(exercise.alternatives, isNotEmpty,
            reason: '${exercise.name} sin alternativas');
      }
    });

    test('alternativas referencian ejercicios existentes', () {
      for (final exercise in exerciseCatalog) {
        for (final altName in exercise.alternatives) {
          final found = exerciseCatalog.any((e) => e.name == altName);
          expect(found, isTrue,
              reason: '${exercise.name} referencia alternativa inexistente: $altName');
        }
      }
    });

    test('búsqueda por nombre funciona', () {
      final results = searchExercises('sentadilla');
      expect(results, isNotEmpty);
      expect(results.every((e) => e.name.toLowerCase().contains('sentadilla')),
          isTrue);
    });

    test('búsqueda por músculo funciona', () {
      final results = searchExercises('glúteos');
      expect(results, isNotEmpty);
      expect(results.every((e) => e.muscleLabels.toLowerCase().contains('glúteos')),
          isTrue);
    });

    test('filtro por equipamiento funciona', () {
      final results = filterByEquipment(Equipment.bodyweight);
      expect(results, isNotEmpty);
      expect(results.every((e) => e.equipment == Equipment.bodyweight), isTrue);
    });

    test('filtro por músculo funciona', () {
      final results = filterByMuscle(MuscleGroup.chest);
      expect(results, isNotEmpty);
      expect(results.every((e) => e.muscles.contains(MuscleGroup.chest)), isTrue);
    });

    test('exerciseById devuelve ejercicio correcto', () {
      final exercise = exerciseById('plancha');
      expect(exercise, isNotNull);
      expect(exercise!.name, 'Plancha frontal');
    });

    test('exerciseById devuelve null para ID inexistente', () {
      final exercise = exerciseById('no-existe');
      expect(exercise, isNull);
    });

    test('alternativesFor devuelve alternativas válidas', () {
      final alts = alternativesFor('plancha');
      expect(alts, isNotEmpty);
      expect(alts.every((e) => e.name.isNotEmpty), isTrue);
    });
  });

  group('RoutineEngine', () {
    const engine = RoutineEngine();

    test('genera plantilla para principiante sin restricciones', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(),
        daysPerWeek: 3,
      );

      expect(template.level, TrainingLevel.beginner);
      expect(template.daysPerWeek, 3);
      expect(template.exercises, isNotEmpty);
      expect(template.exercises.length, greaterThanOrEqualTo(4));
      expect(template.title, contains('Cuerpo completo'));
      expect(template.explanation, contains('principiante'));
    });

    test('genera plantilla para intermedio con push/pull/legs', () {
      final template = engine.generate(
        level: TrainingLevel.intermediate,
        equipment: Equipment.dumbbell,
        restrictions: const TrainingRestrictions(),
        daysPerWeek: 4,
      );

      expect(template.level, TrainingLevel.intermediate);
      expect(template.exercises, isNotEmpty);
      expect(template.exercises.length, greaterThanOrEqualTo(5));
    });

    test('plantilla principiante tiene parámetros conservadores', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(),
      );

      for (final ex in template.exercises) {
        expect(ex.sets, greaterThanOrEqualTo(2));
        expect(ex.sets, lessThanOrEqualTo(3));
        expect(ex.targetRpe, greaterThanOrEqualTo(6));
        expect(ex.targetRpe, lessThanOrEqualTo(7));
        expect(ex.restSeconds, greaterThanOrEqualTo(60));
      }
    });

    test('excluye ejercicios con dolor de rodilla', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(kneePain: true),
      );

      final excludedIds = ['zancasta', 'prensa-piernas'];
      for (final ex in template.exercises) {
        expect(excludedIds.contains(ex.exercise.id), isFalse,
            reason: 'Ejercicio excluido por dolor de rodilla presente: ${ex.exercise.id}');
      }
    });

    test('excluye ejercicios con dolor lumbar', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(backPain: true),
      );

      final excludedIds = ['peso-muerto-rumano', 'superman', 'remo-polea'];
      for (final ex in template.exercises) {
        expect(excludedIds.contains(ex.exercise.id), isFalse,
            reason: 'Ejercicio excluido por dolor lumbar presente: ${ex.exercise.id}');
      }
    });

    test('excluye ejercicios con dolor de hombro', () {
      final template = engine.generate(
        level: TrainingLevel.intermediate,
        equipment: Equipment.gym,
        restrictions: const TrainingRestrictions(shoulderPain: true),
      );

      final excludedIds = [
        'press-banda',
        'press-mancuernas',
        'jalon-polea',
        'press-banca',
      ];
      for (final ex in template.exercises) {
        expect(excludedIds.contains(ex.exercise.id), isFalse,
            reason: 'Ejercicio excluido por dolor de hombro presente: ${ex.exercise.id}');
      }
    });

    test('excluye planchas con dolor de muñeca', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(wristPain: true),
      );

      final excludedIds = ['plancha', 'plancha-lateral'];
      for (final ex in template.exercises) {
        expect(excludedIds.contains(ex.exercise.id), isFalse,
            reason: 'Ejercicio excluido por dolor de muñeca presente: ${ex.exercise.id}');
      }
    });

    test('genera ejercicios únicos en la plantilla', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(),
      );

      final ids = template.exercises.map((e) => e.exercise.id).toList();
      expect(ids.toSet().length, ids.length,
          reason: 'Plantilla contiene ejercicios duplicados');
    });

    test('plantilla incluye explicación con restricciones', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.bodyweight,
        restrictions: const TrainingRestrictions(
          kneePain: true,
          notes: 'Molestia al correr',
        ),
      );

      expect(template.explanation, contains('dolor de rodillas'));
      expect(template.explanation, contains('Molestia al correr'));
    });

    test('canApprove devuelve false con banderas rojas', () {
      final restrictions = const TrainingRestrictions(
        notes: 'dolor agudo en rodilla',
      );
      expect(engine.canApprove(restrictions), isFalse);
    });

    test('canApprove devuelve true sin banderas rojas', () {
      final restrictions = const TrainingRestrictions(kneePain: true);
      expect(engine.canApprove(restrictions), isTrue);
    });

    test('diferentes goals generan parámetros distintos', () {
      final strength = engine.generate(
        level: TrainingLevel.intermediate,
        equipment: Equipment.dumbbell,
        restrictions: const TrainingRestrictions(),
        goal: TrainingGoal.strength,
      );

      final endurance = engine.generate(
        level: TrainingLevel.intermediate,
        equipment: Equipment.dumbbell,
        restrictions: const TrainingRestrictions(),
        goal: TrainingGoal.endurance,
      );

      // Fuerza: más series, menos reps, más descanso.
      final strengthAvgSets =
          strength.exercises.map((e) => e.sets).reduce((a, b) => a + b) /
              strength.exercises.length;
      final enduranceAvgSets =
          endurance.exercises.map((e) => e.sets).reduce((a, b) => a + b) /
              endurance.exercises.length;

      expect(strengthAvgSets, greaterThan(enduranceAvgSets));
    });

    test('todos los ejercicios de la plantilla pertenecen al equipamiento', () {
      final template = engine.generate(
        level: TrainingLevel.beginner,
        equipment: Equipment.band,
        restrictions: const TrainingRestrictions(),
      );

      for (final ex in template.exercises) {
        // Puede incluir ejercicios de fallback (peso corporal) si el equipamiento
        // no tiene suficientes ejercicios.
        expect(ex.exercise.equipment, anyOf(
          Equipment.band,
          Equipment.bodyweight, // Fallback permitido
        ));
      }
    });
  });

  group('TrainingRestrictions', () {
    test('isEmpty devuelve true sin restricciones', () {
      const restrictions = TrainingRestrictions();
      expect(restrictions.isEmpty, isTrue);
    });

    test('isEmpty devuelve false con alguna restricción', () {
      const restrictions = TrainingRestrictions(kneePain: true);
      expect(restrictions.isEmpty, isFalse);
    });

    test('description incluye restricciones activas', () {
      const restrictions = TrainingRestrictions(
        kneePain: true,
        backPain: true,
        notes: 'Ejemplo',
      );
      final desc = restrictions.description;
      expect(desc, contains('dolor de rodillas'));
      expect(desc, contains('dolor lumbar'));
      expect(desc, contains('Ejemplo'));
    });

    test('description devuelve mensaje cuando está vacío', () {
      const restrictions = TrainingRestrictions();
      expect(restrictions.description, contains('Sin restricciones'));
    });
  });
}
