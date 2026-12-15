import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../profile/profile.dart';
import '../records/records.dart';

const _catalogue = <String, List<String>>{
  'Peso corporal': ['Sentadilla a silla', 'Flexión contra pared', 'Plancha'],
  'Bandas elásticas': [
    'Remo con banda',
    'Press con banda',
    'Bisagra con banda',
  ],
  'Mancuernas': [
    'Remo con mancuerna',
    'Press con mancuernas',
    'Sentadilla con mancuerna',
  ],
  'Gimnasio': ['Remo en polea', 'Prensa de piernas', 'Jalón en polea'],
};

class TrainingPage extends StatefulWidget {
  const TrainingPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<TrainingPage> createState() => _TrainingPageState();
}

class _TrainingPageState extends State<TrainingPage> {
  String? _equipment;
  String? _place;

  Future<void> _routine(String equipment, {String? exercise}) {
    final restrictions = widget.ledger.profile?.text('restrictions') ?? '';
    return showEntryForm(
      context,
      title: 'Crear rutina',
      submit: 'Guardar rutina',
      description: restrictions.isEmpty
          ? 'Elegí un ejercicio que quieras incorporar.'
          : 'Restricciones que informaste: $restrictions',
      checkLabel: 'Apruebo este ejercicio para mi rutina.',
      fields: [
        const InputSpec('title', 'Nombre de la rutina'),
        InputSpec(
          'place',
          'Lugar',
          initial: _place ?? (equipment == 'Gimnasio' ? 'Gimnasio' : 'Casa'),
          options: const ['Casa', 'Gimnasio'],
        ),
        InputSpec(
          'exercise',
          'Ejercicio',
          initial: exercise ?? '',
          options: _catalogue[equipment]!,
        ),
      ],
      onSave: (fields) => widget.ledger.save(
        widget.ledger.create(Kind.routine, {
          ...fields,
          'equipment': equipment,
          'approved': true,
          'approvedRestrictions': restrictions,
        }),
      ),
    );
  }

  Future<void> _session(Record routine) {
    final restrictions = widget.ledger.profile?.text('restrictions') ?? '';
    final requiresApproval =
        !routine.flag('approved') ||
        restrictions != routine.text('approvedRestrictions');
    return showEntryForm(
      context,
      title: 'Registrar sesión',
      description:
          '${routine.text('exercise')}${requiresApproval && restrictions.isNotEmpty ? '\nRestricciones que informaste: $restrictions' : ''}',
      checkLabel: requiresApproval
          ? 'Apruebo este ejercicio con mis restricciones actuales.'
          : null,
      fields: [
        dateInput(),
        InputSpec(
          'sets',
          'Cantidad de series',
          numeric: true,
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'reps',
          'Repeticiones por serie',
          numeric: true,
          validate: (s) => checkDecimal(s, min: 1, integer: true),
        ),
        InputSpec(
          'load',
          'Carga (kg)',
          numeric: true,
          required: false,
          validate: (s) => checkDecimal(s),
        ),
        InputSpec(
          'rpe',
          'RPE (0–10)',
          numeric: true,
          required: false,
          validate: (s) => checkDecimal(s, max: 10),
        ),
        InputSpec(
          'rest',
          'Descanso (segundos)',
          numeric: true,
          required: false,
          validate: (s) => checkDecimal(s),
        ),
        InputSpec(
          'duration',
          'Duración (minutos)',
          numeric: true,
          required: false,
          validate: (s) => checkDecimal(s),
        ),
        InputSpec(
          'pain',
          'Dolor informado (0–10)',
          numeric: true,
          required: false,
          validate: (s) => checkDecimal(s, max: 10),
        ),
      ],
      onSave: (fields) => widget.ledger.save(
        widget.ledger.create(Kind.session, {
          'title': routine.text('title'),
          'exercise': routine.text('exercise'),
          'routineId': routine.id,
          'approvedRestrictions': restrictions,
          for (final key in [
            'sets',
            'reps',
            'load',
            'rpe',
            'rest',
            'duration',
            'pain',
          ])
            key: parseDecimal(fields[key]!),
        }, date: parseDay(fields['date']!)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final preference = ledger.profile?.text('equipment') ?? '';
    final equipment =
        _equipment ??
        (equipmentOptions.contains(preference)
            ? preference
            : equipmentOptions.first);
    final routines = ledger.records(Kind.routine);
    final sessions = ledger.records(Kind.session);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Entrenamiento',
          description: 'Armá rutinas y registrá lo que hiciste en cada sesión.',
          action: FilledButton.icon(
            onPressed: () => _routine(equipment),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Crear rutina'),
          ),
        ),
        const SizedBox(height: 23),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Ejercicios por equipamiento'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final item in equipmentOptions)
                    ChoiceChip(
                      label: Text(item),
                      selected: equipment == item,
                      onSelected: (_) => setState(() {
                        _equipment = item;
                        _place = item == 'Gimnasio' ? 'Gimnasio' : 'Casa';
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              for (final exercise in _catalogue[equipment]!)
                EntryRow(
                  icon: Icons.fitness_center_rounded,
                  title: exercise,
                  detail: equipment,
                  trailing: const Icon(Icons.add_rounded, color: accent),
                  onTap: () => _routine(equipment, exercise: exercise),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Mis rutinas'),
              const SizedBox(height: 9),
              if (routines.isEmpty)
                const Text(
                  'Todavía no guardaste rutinas.',
                  style: TextStyle(color: muted),
                ),
              for (final routine in routines)
                EntryRow(
                  icon: Icons.play_arrow_rounded,
                  title: routine.text('title'),
                  detail:
                      '${routine.text('exercise')} · ${routine.text('equipment')}',
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: muted,
                  ),
                  onTap: () => _session(routine),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Sesiones registradas'),
              const SizedBox(height: 9),
              if (sessions.isEmpty)
                const Text(
                  'Registrá tu primera sesión desde una rutina.',
                  style: TextStyle(color: muted),
                ),
              for (final session in sessions)
                EntryRow(
                  icon: Icons.check_circle_outline_rounded,
                  title: recordTitle(session),
                  detail:
                      '${shortDate(session.date)} · ${recordDetail(session)}',
                  onTap: () => showRecord(context, session),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
