/// Base de datos offline de alimentos con estimaciones sintéticas.
///
/// Los valores son estimaciones con incertidumbre declarada. No son datos
/// clínicos ni reemplazan a USDA o catálogos regionales verificados.
/// Cada alimento incluye macros aproximados y porciones comunes.
library;

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.portions,
    required this.energy,
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    this.uncertainty = 'estimado',
  });

  final String id;
  final String name;
  final String category;
  final List<Portion> portions;
  final double energy; // kcal por porción base
  final double protein; // gramos
  final double carbohydrates; // gramos
  final double fat; // gramos
  final String uncertainty;

  String get description =>
      '$category · ~$energy kcal · P${protein.round()}g C${carbohydrates.round()}g G${fat.round()}g';
}

class Portion {
  const Portion(this.label, this.grams, this.factor);

  final String label;
  final double grams;
  final double factor; // Multiplicador sobre la porción base
}

const foodDatabase = <FoodItem>[
  // ── Bebidas ────────────────────────────────────────────────────
  FoodItem(
    id: 'cafe',
    name: 'Café',
    category: 'Bebida',
    portions: [Portion('Taza', 200, 1)],
    energy: 5,
    protein: 0.3,
    carbohydrates: 0,
    fat: 0,
    uncertainty: 'sin azúcar ni leche',
  ),
  FoodItem(
    id: 'cafe-con-leche',
    name: 'Café con leche',
    category: 'Bebida',
    portions: [Portion('Taza', 200, 1)],
    energy: 80,
    protein: 6,
    carbohydrates: 9,
    fat: 4,
    uncertainty: 'leche semi-descremada',
  ),
  FoodItem(
    id: 'mate',
    name: 'Mate',
    category: 'Bebida',
    portions: [Portion('Mate (100ml)', 100, 1)],
    energy: 2,
    protein: 0.1,
    carbohydrates: 0.5,
    fat: 0,
    uncertainty: 'sin azúcar',
  ),
  FoodItem(
    id: 'jugo-naranja',
    name: 'Jugo de naranja',
    category: 'Bebida',
    portions: [Portion('Vaso', 200, 1)],
    energy: 90,
    protein: 1.5,
    carbohydrates: 21,
    fat: 0.3,
    uncertainty: 'natural sin azúcar agregada',
  ),

  // ── Cereales y panificados ─────────────────────────────────────
  FoodItem(
    id: 'medialuna',
    name: 'Medialuna',
    category: 'Panadería',
    portions: [Portion('Unidad', 60, 1), Portion('Doble', 120, 2)],
    energy: 230,
    protein: 4,
    carbohydrates: 32,
    fat: 9,
    uncertainty: 'receta tradicional argentina',
  ),
  FoodItem(
    id: 'factura-dulce',
    name: 'Factura dulce',
    category: 'Panadería',
    portions: [Portion('Unidad', 80, 1)],
    energy: 280,
    protein: 5,
    carbohydrates: 38,
    fat: 12,
    uncertainty: 'receta tradicional',
  ),
  FoodItem(
    id: 'pan-lactal',
    name: 'Pan lactal',
    category: 'Panadería',
    portions: [Portion('Rebanada', 50, 1), Portion('Doble', 100, 2)],
    energy: 130,
    protein: 4,
    carbohydrates: 24,
    fat: 2,
    uncertainty: 'pan blanco común',
  ),
  FoodItem(
    id: 'avena',
    name: 'Avena arrollada',
    category: 'Cereal',
    portions: [Portion('Taza cocida', 230, 1)],
    energy: 150,
    protein: 5,
    carbohydrates: 27,
    fat: 3,
    uncertainty: 'cocida en agua',
  ),

  // ── Proteínas ──────────────────────────────────────────────────
  FoodItem(
    id: 'huevo',
    name: 'Huevo',
    category: 'Proteína',
    portions: [Portion('Unidad', 50, 1), Portion('Doble', 100, 2)],
    energy: 70,
    protein: 6,
    carbohydrates: 0.5,
    fat: 5,
    uncertainty: 'huevo de gallina entero',
  ),
  FoodItem(
    id: 'carne-vacuna',
    name: 'Carne vacuna (asado)',
    category: 'Proteína',
    portions: [Portion('Porción', 150, 1)],
    energy: 250,
    protein: 35,
    carbohydrates: 0,
    fat: 12,
    uncertainty: 'corte magro con grasa visible',
  ),
  FoodItem(
    id: 'pollo',
    name: 'Pollo (pechuga)',
    category: 'Proteína',
    portions: [Portion('Porción', 120, 1)],
    energy: 165,
    protein: 31,
    carbohydrates: 0,
    fat: 3.6,
    uncertainty: 'sin piel, cocinado a la plancha',
  ),
  FoodItem(
    id: 'atun',
    name: 'Atún al natural',
    category: 'Proteína',
    portions: [Portion('Lata', 120, 1)],
    energy: 130,
    protein: 28,
    carbohydrates: 0,
    fat: 1,
    uncertainty: 'en agua, escurrido',
  ),
  FoodItem(
    id: 'empanada-carne',
    name: 'Empanada de carne',
    category: 'Plato único',
    portions: [Portion('Unidad', 130, 1)],
    energy: 290,
    protein: 11,
    carbohydrates: 28,
    fat: 15,
    uncertainty: 'receta tradicional, al horno',
  ),
  FoodItem(
    id: 'milanesa',
    name: 'Milanesa napolitana',
    category: 'Plato único',
    portions: [Portion('Porción', 200, 1)],
    energy: 450,
    protein: 32,
    carbohydrates: 35,
    fat: 22,
    uncertainty: 'con salsa y queso',
  ),

  // ── Lácteos ────────────────────────────────────────────────────
  FoodItem(
    id: 'leche',
    name: 'Leche',
    category: 'Lácteo',
    portions: [Portion('Vaso', 200, 1)],
    energy: 100,
    protein: 6.5,
    carbohydrates: 10,
    fat: 4,
    uncertainty: 'semi-descremada',
  ),
  FoodItem(
    id: 'yogur',
    name: 'Yogur natural',
    category: 'Lácteo',
    portions: [Portion('Vaso', 125, 1)],
    energy: 75,
    protein: 4,
    carbohydrates: 6,
    fat: 4,
    uncertainty: 'sin azúcar agregada',
  ),
  FoodItem(
    id: 'queso',
    name: 'Queso port salut',
    category: 'Lácteo',
    portions: [Portion('Feta', 30, 1)],
    energy: 100,
    protein: 7,
    carbohydrates: 1,
    fat: 8,
    uncertainty: 'queso semiduro',
  ),

  // ── Frutas y verduras ──────────────────────────────────────────
  FoodItem(
    id: 'banana',
    name: 'Banana',
    category: 'Fruta',
    portions: [Portion('Unidad mediana', 118, 1)],
    energy: 105,
    protein: 1.3,
    carbohydrates: 27,
    fat: 0.4,
    uncertainty: 'banana platano común',
  ),
  FoodItem(
    id: 'manzana',
    name: 'Manzana',
    category: 'Fruta',
    portions: [Portion('Unidad mediana', 182, 1)],
    energy: 95,
    protein: 0.5,
    carbohydrates: 25,
    fat: 0.3,
    uncertainty: 'con cáscara',
  ),
  FoodItem(
    id: 'papa',
    name: 'Papa',
    category: 'Verdura',
    portions: [Portion('Unidad mediana', 150, 1)],
    energy: 130,
    protein: 3,
    carbohydrates: 30,
    fat: 0.2,
    uncertainty: 'cocida sin piel',
  ),
  FoodItem(
    id: 'arroz',
    name: 'Arroz blanco',
    category: 'Cereal',
    portions: [Portion('Taza cocida', 185, 1)],
    energy: 205,
    protein: 4.3,
    carbohydrates: 45,
    fat: 0.4,
    uncertainty: 'arroz largo fino',
  ),
  FoodItem(
    id: 'fideo',
    name: 'Fideo cocido',
    category: 'Cereal',
    portions: [Portion('Taza', 140, 1)],
    energy: 220,
    protein: 8,
    carbohydrates: 43,
    fat: 1.3,
    uncertainty: 'sin salsa',
  ),
  FoodItem(
    id: 'ensalada-mixta',
    name: 'Ensalada mixta',
    category: 'Verdura',
    portions: [Portion('Porción', 200, 1)],
    energy: 80,
    protein: 2,
    carbohydrates: 8,
    fat: 5,
    uncertainty: 'con aceite y vinagre',
  ),
];

/// Busca alimentos por nombre o categoría.
List<FoodItem> searchFoods(String query) {
  if (query.trim().isEmpty) return foodDatabase;
  final q = query.toLowerCase().trim();
  return foodDatabase.where((f) {
    return f.name.toLowerCase().contains(q) ||
        f.category.toLowerCase().contains(q);
  }).toList();
}

/// Obtiene un alimento por ID.
FoodItem? foodById(String id) {
  try {
    return foodDatabase.firstWhere((f) => f.id == id);
  } catch (_) {
    return null;
  }
}

/// Obtiene todas las categorías únicas.
List<String> foodCategories() {
  final categories = foodDatabase.map((f) => f.category).toSet().toList();
  categories.sort();
  return categories;
}
