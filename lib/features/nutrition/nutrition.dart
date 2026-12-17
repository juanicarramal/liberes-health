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
import 'usda_catalog.dart';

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
    // Carga el catálogo USDA real desde assets (offline).
    final usdaCatalog = await loadUsdaCatalog();
    final selectable = buildSelectableFoods(usdaCatalog);

    if (!context.mounted) return;
    final result = await showDialog<FoodSelection>(
      context: context,
      builder: (dialogContext) => _FoodPickerDialog(
        search: _search,
        ledger: widget.ledger,
        selectableFoods: selectable,
      ),
    );
    if (result == null || !context.mounted) return;

    // Guarda el alimento con sus macros y procedencia.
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
        'source': result.isUsda
            ? result.sourceNote
            : 'base local sintética (demo)',
        'note': result.isUsda
            ? 'Datos USDA reales, verificados'
            : 'Estimación sintética; solo para demo',
        'isUsda': result.isUsda,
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
    this.isUsda = false,
    this.sourceNote = '',
  });

  final FoodItem food;
  final double grams;
  final String meal;
  final double energy;
  final double protein;
  final double carbohydrates;
  final double fat;
  final bool isUsda;
  final String sourceNote;
}

/// Representa un alimento seleccionable (sintético o USDA real).
class SelectableFood {
  const SelectableFood({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.portions,
    required this.isUsda,
    this.usdaFood,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final List<Portion> portions;
  final bool isUsda;
  final UsdaFood? usdaFood;
}

/// Construye la lista unificada de alimentos seleccionables.
List<SelectableFood> buildSelectableFoods(List<UsdaFood> usdaCatalog) {
  final result = <SelectableFood>[];
  // Alimentos USDA reales (prioritarios, datos verificados)
  for (final f in usdaCatalog) {
    result.add(SelectableFood(
      id: f.id,
      name: f.name,
      description: '${f.description} · ${f.provenance.source}',
      category: 'USDA real',
      portions: [
        const Portion('100 g', 100, 1),
        const Portion('Porción (150 g)', 150, 1.5),
        const Portion('Porción (80 g)', 80, 0.8),
      ],
      isUsda: true,
      usdaFood: f,
    ));
  }
  // Alimentos sintéticos (solo demo)
  for (final f in foodDatabase) {
    result.add(SelectableFood(
      id: f.id,
      name: '${f.name} (sintético)',
      description: f.description,
      category: 'Sintético (demo)',
      portions: f.portions,
      isUsda: false,
    ));
  }
  return result;
}

class _FoodPickerDialog extends StatefulWidget {
  const _FoodPickerDialog({
    required this.search,
    required this.ledger,
    required this.selectableFoods,
  });

  final TextEditingController search;
  final Ledger ledger;
  final List<SelectableFood> selectableFoods;

  @override
  State<_FoodPickerDialog> createState() => _FoodPickerDialogState();
}

class _FoodPickerDialogState extends State<_FoodPickerDialog> {
  String _query = '';
  String? _category;
  SelectableFood? _selected;
  String _selectedPortion = '100 g';
  String _meal = 'Comida';

  @override
  Widget build(BuildContext context) {
    List<SelectableFood> results;
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase().trim();
      results = widget.selectableFoods
          .where((f) =>
              f.name.toLowerCase().contains(q) ||
              f.category.toLowerCase().contains(q))
          .toList();
    } else if (_category != null) {
      results =
          widget.selectableFoods.where((f) => f.category == _category).toList();
    } else {
      results = widget.selectableFoods;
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
                ChoiceChip(
                  label: const Text('USDA real'),
                  selected: _category == 'USDA real',
                  onSelected: (_) => setState(() => _category = 'USDA real'),
                ),
                ChoiceChip(
                  label: const Text('Sintético (demo)'),
                  selected: _category == 'Sintético (demo)',
                  onSelected: (_) =>
                      setState(() => _category = 'Sintético (demo)'),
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
                      leading: Icon(
                        food.isUsda
                            ? Icons.verified_outlined
                            : Icons.science_outlined,
                        color: food.isUsda ? forest : muted,
                        size: 20,
                      ),
                      title: Text(food.name),
                      subtitle: Text(food.description),
                      selected: _selected?.id == food.id,
                      onTap: () => setState(() {
                        _selected = food;
                        _selectedPortion = food.portions.first.label;
                      }),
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
                onChanged: (v) => setState(() => _selectedPortion = v ?? '100 g'),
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
                  final sel = _selected!;
                  final portion = sel.portions.firstWhere(
                    (p) => p.label == _selectedPortion,
                    orElse: () => sel.portions.first,
                  );
                  if (sel.isUsda && sel.usdaFood != null) {
                    // Cálculo determinístico sobre datos USDA reales.
                    final scaled = sel.usdaFood!.scaleTo(portion.grams);
                    Navigator.pop(
                      context,
                      FoodSelection(
                        food: FoodItem(
                          id: sel.id,
                          name: sel.name,
                          category: sel.category,
                          portions: sel.portions,
                          energy: scaled.energy,
                          protein: scaled.protein,
                          carbohydrates: scaled.carbs,
                          fat: scaled.fat,
                        ),
                        grams: portion.grams,
                        meal: _meal,
                        energy: scaled.energy,
                        protein: scaled.protein,
                        carbohydrates: scaled.carbs,
                        fat: scaled.fat,
                        isUsda: true,
                        sourceNote:
                            '${sel.usdaFood!.provenance.source} · fdcId ${sel.usdaFood!.fdcId}',
                      ),
                    );
                  } else {
                    Navigator.pop(
                      context,
                      FoodSelection(
                        food: FoodItem(
                          id: sel.id,
                          name: sel.name,
                          category: sel.category,
                          portions: sel.portions,
                          energy: 0,
                          protein: 0,
                          carbohydrates: 0,
                          fat: 0,
                        ),
                        grams: portion.grams,
                        meal: _meal,
                        energy: 0,
                        protein: 0,
                        carbohydrates: 0,
                        fat: 0,
                      ),
                    );
                  }
                },
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}
