import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';

const equipmentOptions = [
  'Peso corporal',
  'Bandas elásticas',
  'Mancuernas',
  'Gimnasio',
];

class ProfilePage extends StatelessWidget {
  const ProfilePage(this.ledger, {super.key, this.lock});
  final Ledger ledger;
  final VoidCallback? lock;

  @override
  Widget build(BuildContext context) {
    final profile = ledger.profile;
    final name = profile?.text('name') ?? '';
    final equipment = profile?.text('equipment') ?? '';
    final restrictions = profile?.text('restrictions') ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Mi perfil',
          description: 'Datos personales y preferencias de entrenamiento.',
          action: FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar perfil'),
            onPressed: () => showEntryForm(
              context,
              title: 'Editar perfil',
              submit: 'Guardar perfil',
              fields: [
                InputSpec('name', 'Nombre o alias', initial: name),
                InputSpec(
                  'equipment',
                  'Equipamiento habitual',
                  initial: equipment,
                  required: false,
                  options: equipmentOptions,
                ),
                InputSpec(
                  'restrictions',
                  'Restricciones informadas',
                  initial: restrictions,
                  required: false,
                  multiline: true,
                ),
              ],
              onSave: (fields) => ledger.save(
                ledger.create(Kind.profile, {
                  ...?ledger.profile?.fields,
                  ...fields,
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Panel(
          child: Column(
            children: [
              EntryRow(
                icon: Icons.person_outline_rounded,
                title: name.isEmpty ? 'Nombre o alias' : name,
                detail: 'Perfil personal',
              ),
              const Divider(color: border),
              EntryRow(
                icon: Icons.fitness_center_rounded,
                title: 'Equipamiento habitual',
                detail: equipment.isEmpty ? 'Sin configurar' : equipment,
              ),
              const Divider(color: border),
              EntryRow(
                icon: Icons.fact_check_outlined,
                title: 'Restricciones informadas',
                detail: restrictions.isEmpty
                    ? 'Sin restricciones registradas'
                    : restrictions,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Privacidad'),
              const SizedBox(height: 10),
              EntryRow(
                icon: Icons.lock_outline_rounded,
                title: ledger.demo
                    ? 'Sesión de demostración'
                    : 'Almacén cifrado local',
                detail: ledger.demo
                    ? 'Los datos de esta demo se descartan al recargar.'
                    : 'Acceso protegido por la autenticación del dispositivo.',
              ),
              if (lock != null)
                OutlinedButton.icon(
                  onPressed: lock,
                  icon: const Icon(Icons.lock_outline_rounded),
                  label: const Text('Bloquear ahora'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
