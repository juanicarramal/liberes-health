/// Página de nutrición (HI-DEMO).
///
/// Diario de alimentación con búsqueda de alimentos, porciones editables
/// y cálculo determinístico sobre la base sintética local. Muestra
/// calorías estimadas, incertidumbre e ingredientes faltantes.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../records/records.dart';
import 'food_database.dart';

class NutritionPage extends StatefulWidget {
  const NutritionPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends State<NutritionPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.ledger.records(Kind.nutrition);
    final today = DateTime.now();
    final todayEntries = entries
        .where((r) => dayKey(r.date) == dayKey(today))
        .toList();

    // Suma de macros del día.
    double energy = 0, protein = 0, carbs = 0, fat = 0;
    for (final e in todayEntries) {
      energy += e.number('energy') ?? 0;
      protein += e.number('protein') ?? 0;
      carbs += e.number('carbohydrates') ?? 0;
      fat += e.number('fat') ?? 0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading(
          'Nutrición',
          description:
              'Diario de alimentación con estimaciones locales. '
              'No reemplaza a un nutricionista ni usa datos clínicos.',
        ),
        const SizedBox(height: 20),
        // Resumen del día
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading(
                'Hoy',
                subtitle: 'Total estimado de calorías y macros',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MacroCard(
                      label: 'Energía',
                      value: '${energy.round()} kcal',
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroCard(
                      label: 'Proteínas',
                      value: '${protein.round()} g',
                      color: forest,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroCard(
                      label: 'Carbos',
                      value: '${carbs.round()} g',
                      color: rust,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroCard(
                      label: 'Grasas',
                      value: '${fat.round()} g',
                      color: muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Acciones
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _addFood(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Agregar alimento'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _addWater(context),
                icon: const Icon(Icons.water_drop_outlined),
                label: const Text('Registrar agua'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Diario de hoy
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading(
                'Registros de hoy',
                subtitle: '${todayEntries.length} alimentos',
              ),
              const SizedBox(height: 12),
              if (todayEntries.isEmpty)
                const Text(
                  'Todavía no registraste alimentos hoy.',
                  style: TextStyle(color: muted),
                )
              else
                for (var i = 0; i < todayEntries.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  EntryRow(
                    icon: kindIcon(todayEntries[i].kind),
                    title: recordTitle(todayEntries[i]),
                    detail: recordDetail(todayEntries[i]),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () => _deleteEntry(todayEntries[i]),
                    ),
                    onTap: () => showRecord(context, todayEntries[i]),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Historial reciente
        if (entries.length > todayEntries.length) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  'Historial reciente',
                  subtitle: 'Últimos ${entries.length - todayEntries.length} registros',
                ),
                const SizedBox(height: 12),
                for (final entry in entries.skip(todayEntries.length).take(10))
                  EntryRow(
                    icon: kindIcon(entry.kind),
                    title: recordTitle(entry),
                    detail:
                        '${shortDate(entry.date)} · ${recordDetail(entry)}',
                    onTap: () => showRecord(context, entry),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _addFood(BuildContext context) async {
    final result = await showDialog<FoodSelection>(
      context: context,
      builder: (context) => _FoodPickerDialog(search: _search, ledger: widget.ledger),
    );
    if (result == null || !mounted) return;

    // Guarda el alimento con sus macros.
    widget.ledger.save(
      widget.ledger.create(Kind.nutrition, {
        'name': result.food.name,
        'foodId': result.food.id,
        'amount': result.grams,
        'unit': 'g',
        'meal': result.meal,
        'energy': result.energy,
        'protein': result.protein,
        'carbohydrates': result.carbohydrates,
        'fat': result.fat,
        'source': 'base local sintética',
        'note': result.food.uncertainty,
      }, date: DateTime.now()),
    );
  }

  Future<void> _addWater(BuildContext context) async {
    await showEntryForm(
      context,
      title: 'Registrar agua',
      fields: [
        InputSpec(
          'amount',
          'Cantidad (mL)',
          numeric: true,
          initial: '250',
          validate: (s) => checkDecimal(s, min: 1, max: 2000),
        ),
        const InputSpec('note', 'Nota opcional', required: false),
      ],
      onSave: (fields) {
        widget.ledger.save(
          widget.ledger.create(Kind.hydration, {
            'value': parseDecimal(fields['amount']!),
            'name': 'Agua',
            'note': fields['note'],
          }),
        );
      },
    );
  }

  Future<void> _deleteEntry(Record entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar registro'),
        content: Text(
          '¿Eliminar "${recordTitle(entry)}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      widget.ledger.moveToTrash(entry, reason: 'Eliminado desde UI de nutrición');
    }
  }
}

class _MacroCard extends StatelessWidget {
  const _MacroCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
          ),
        ),
      ],
    ),
  );
}

class FoodSelection {
  const FoodSelection({
    required this.food,
    required this.grams,
    required this.meal,
    required this.energy,
    required this.protein,
    required this.carbohydrates,
    required this.fat,
  });

  final FoodItem food;
  final double grams;
  final String meal;
  final double energy;
  final double protein;
  final double carbohydrates;
  final double fat;
}

class _FoodPickerDialog extends StatefulWidget {
  const _FoodPickerDialog({required this.search, required this.ledger});

  final TextEditingController search;
  final Ledger ledger;

  @override
  State<_FoodPickerDialog> createState() => _FoodPickerDialogState();
}

class _FoodPickerDialogState extends State<_FoodPickerDialog> {
  String _query = '';
  String? _category;
  FoodItem? _selected;
  String _selectedPortion = 'Porción';
  String _meal = 'Comida';

  @override
  Widget build(BuildContext context) {
    List<FoodItem> results;
    if (_query.isNotEmpty) {
      results = searchFoods(_query);
    } else if (_category != null) {
      results = foodDatabase.where((f) => f.category == _category).toList();
    } else {
      results = foodDatabase;
    }

    return AlertDialog(
      title: const Text(
        'Agregar alimento',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: widget.search,
              decoration: const InputDecoration(
                hintText: 'Buscar alimento…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (q) => setState(() => _query = q),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final cat in foodCategories())
                  ChoiceChip(
                    label: Text(cat),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SizedBox(
                height: 300,
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final food = results[index];
                    return ListTile(
                      title: Text(food.name),
                      subtitle: Text(food.description),
                      selected: _selected?.id == food.id,
                      onTap: () => setState(() => _selected = food),
                    );
                  },
                ),
              ),
            ),
            if (_selected != null) ...[
              const Divider(height: 20),
              DropdownButtonFormField<String>(
                initialValue: _selectedPortion,
                decoration: const InputDecoration(labelText: 'Porción'),
                items: _selected!.portions
                    .map((p) => DropdownMenuItem(
                          value: p.label,
                          child: Text('${p.label} (${p.grams.round()}g)'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _selectedPortion = v ?? 'Porción'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _meal,
                decoration: const InputDecoration(labelText: 'Comida del día'),
                items: const [
                  DropdownMenuItem(value: 'Desayuno', child: Text('Desayuno')),
                  DropdownMenuItem(value: 'Almuerzo', child: Text('Almuerzo')),
                  DropdownMenuItem(value: 'Merienda', child: Text('Merienda')),
                  DropdownMenuItem(value: 'Cena', child: Text('Cena')),
                ],
                onChanged: (v) => setState(() => _meal = v ?? 'Comida'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _selected == null
              ? null
              : () {
                  final portion = _selected!.portions.firstWhere(
                    (p) => p.label == _selectedPortion,
                    orElse: () => _selected!.portions.first,
                  );
                  Navigator.pop(
                    context,
                    FoodSelection(
                      food: _selected!,
                      grams: portion.grams,
                      meal: _meal,
                      energy: _selected!.energy * portion.factor,
                      protein: _selected!.protein * portion.factor,
                      carbohydrates: _selected!.carbohydrates * portion.factor,
                      fat: _selected!.fat * portion.factor,
                    ),
                  );
                },
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}
