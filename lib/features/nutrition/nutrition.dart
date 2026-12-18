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
    final List<UsdaFood> usdaCatalog;
    try {
      usdaCatalog = await loadUsdaCatalog();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir el catálogo de alimentos.'),
        ),
      );
      return;
    }

    if (!context.mounted) return;
    final result = await showDialog<FoodSelection>(
      context: context,
      builder: (context) => _FoodPickerDialog(
        foods: buildSelectableFoods(usdaCatalog, demo: widget.ledger.demo),
      ),
    );
    if (result == null || !context.mounted) return;

    final food = result.food;
    final usda = food.usda;
    final macros = food.macrosFor(result.grams);
    widget.ledger.save(
      widget.ledger.create(Kind.nutrition, {
        'name': food.name,
        'foodId': food.id,
        'amount': result.grams,
        'unit': 'g',
        'meal': result.meal,
        'energy': macros.energy,
        'protein': macros.protein,
        'carbohydrates': macros.carbs,
        'fat': macros.fat,
        'source': food.source,
        'isUsda': usda != null,
        if (food.synthetic case final synthetic?) 'note': synthetic.uncertainty,
        if (usda != null) ...{
          'foodState': usda.state,
          'foodSourceName': usda.sourceName,
          'foodSourceVersion': usda.provenance.version,
          'foodSourceVerified': usda.provenance.verified,
          for (final entry in usda.nutrientsFor(result.grams).entries)
            entry.key.recordKey: entry.value,
        },
      }),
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
  const FoodSelection(this.food, this.grams, this.meal);
  final SelectableFood food;
  final double grams;
  final String meal;
}

class SelectableFood {
  const SelectableFood.usda(UsdaFood food) : usda = food, synthetic = null;
  const SelectableFood.synthetic(FoodItem food) : synthetic = food, usda = null;

  final UsdaFood? usda;
  final FoodItem? synthetic;

  String get id => usda?.id ?? synthetic!.id;
  String get name => usda?.name ?? synthetic!.name;
  String get description => usda?.state ?? synthetic!.category;
  String get source => switch (usda) {
    final food? => '${food.provenance.source} · FDC ${food.fdcId}',
    null => 'Base local sintética (demo)',
  };

  List<Portion> get portions =>
      synthetic?.portions ??
      const [
        Portion('100 g', 100, 1),
        Portion('150 g', 150, 1.5),
        Portion('80 g', 80, 0.8),
      ];

  bool matches(String query) {
    final searchable = [
      name,
      description,
      source,
      usda?.foodCategory ?? '',
      usda?.sourceName ?? '',
    ].join(' ').toLowerCase();
    return searchable.contains(query.trim().toLowerCase());
  }

  ({double energy, double protein, double carbs, double fat}) macrosFor(
    double grams,
  ) {
    if (usda case final food?) return food.scaleTo(grams);
    final food = synthetic!;
    final base = food.portions.first;
    final factor = grams * base.factor / base.grams;
    return (
      energy: food.energy * factor,
      protein: food.protein * factor,
      carbs: food.carbohydrates * factor,
      fat: food.fat * factor,
    );
  }
}

List<SelectableFood> buildSelectableFoods(
  List<UsdaFood> catalog, {
  required bool demo,
}) => [
  for (final food in catalog) SelectableFood.usda(food),
  if (demo)
    for (final food in foodDatabase) SelectableFood.synthetic(food),
];

class _FoodPickerDialog extends StatefulWidget {
  const _FoodPickerDialog({required this.foods});
  final List<SelectableFood> foods;

  @override
  State<_FoodPickerDialog> createState() => _FoodPickerDialogState();
}

class _FoodPickerDialogState extends State<_FoodPickerDialog> {
  final _grams = TextEditingController();
  String _query = '';
  bool? _usdaOnly;
  SelectableFood? _selected;
  String _meal = 'Comida';

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  void _choose(SelectableFood food) {
    setState(() {
      _selected = food;
      _grams.text = decimal(food.portions.first.grams, digits: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final food = _selected;
    final amount = parseDecimal(_grams.text);
    final grams = amount != null && amount > 0 && amount <= 5000
        ? amount
        : null;
    final results = widget.foods.where((food) {
      final sourceMatches =
          _usdaOnly == null || (food.usda != null) == _usdaOnly;
      return sourceMatches && food.matches(_query);
    }).toList();

    return AlertDialog(
      scrollable: true,
      title: Text(food?.name ?? 'Agregar alimento'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (food == null) ...[
              TextFormField(
                initialValue: _query,
                decoration: const InputDecoration(
                  hintText: 'Buscar alimento…',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onChanged: (query) => setState(() => _query = query),
              ),
              if (widget.foods.any((item) => item.synthetic != null))
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (value, label) in const [
                      (null, 'Todos'),
                      (true, 'USDA'),
                      (false, 'Sintético'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: value == _usdaOnly,
                        onSelected: (_) => setState(() => _usdaOnly = value),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              if (results.isEmpty)
                const Text('No encontramos alimentos para esa búsqueda.')
              else
                for (final item in results)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      item.usda != null
                          ? Icons.restaurant_outlined
                          : Icons.science_outlined,
                    ),
                    title: Text(item.name),
                    subtitle: Text(
                      '${item.description} · '
                      '${item.usda != null ? 'USDA' : 'Sintético (demo)'}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _choose(item),
                  ),
            ] else ...[
              Text(
                '${food.description} · ${food.source}',
                style: const TextStyle(color: muted),
              ),
              if (food.usda case final usda?)
                Text(usda.sourceName, style: const TextStyle(color: muted)),
              if (food.synthetic case final synthetic?)
                Text('Estimación sintética · ${synthetic.uncertainty}'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final portion in food.portions)
                    ChoiceChip(
                      label: Text(
                        food.usda != null
                            ? portion.label
                            : '${portion.label} · ${decimal(portion.grams, digits: 0)} g',
                      ),
                      selected: portion.grams == grams,
                      onSelected: (_) => setState(() {
                        _grams.text = decimal(portion.grams, digits: 0);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _grams,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Cantidad (g)',
                  errorText: grams == null ? 'Ingresá hasta 5.000 g.' : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _meal,
                decoration: const InputDecoration(labelText: 'Comida del día'),
                items: [
                  for (final meal in const [
                    'Comida',
                    'Desayuno',
                    'Almuerzo',
                    'Merienda',
                    'Cena',
                  ])
                    DropdownMenuItem(value: meal, child: Text(meal)),
                ],
                onChanged: (value) => setState(() => _meal = value ?? 'Comida'),
              ),
              if (grams != null) _PortionDetails(food: food, grams: grams),
            ],
          ],
        ),
      ),
      actions: [
        if (food != null)
          TextButton(
            onPressed: () => setState(() => _selected = null),
            child: const Text('Cambiar alimento'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        if (food != null)
          FilledButton(
            onPressed: grams == null
                ? null
                : () =>
                      Navigator.pop(context, FoodSelection(food, grams, _meal)),
            child: const Text('Guardar'),
          ),
      ],
    );
  }
}

class _PortionDetails extends StatelessWidget {
  const _PortionDetails({required this.food, required this.grams});
  final SelectableFood food;
  final double grams;

  @override
  Widget build(BuildContext context) {
    final macros = food.macrosFor(grams);
    final nutrients = food.usda?.nutrientsFor(grams) ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const SectionHeading('Porción estimada'),
        Text(
          '${decimal(macros.energy)} kcal · '
          '${decimal(macros.protein)} g proteínas',
        ),
        Text(
          '${decimal(macros.carbs)} g carbohidratos · '
          '${decimal(macros.fat)} g grasas',
        ),
        if (nutrients.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            expandedAlignment: Alignment.centerLeft,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: const Text('Otros nutrientes'),
            children: [
              for (final entry in nutrients.entries)
                Text(
                  '${entry.key.label} · '
                  '${decimal(entry.value, digits: 2)} ${entry.key.unit}',
                ),
            ],
          ),
      ],
    );
  }
}
