/// Catálogo local de alimentos USDA (datos reales, dominio público).
///
/// Fuente: USDA FoodData Central (SR Legacy). Los valores fueron verificados
/// contra la API oficial. Cada registro incluye identificador estable (fdcId),
/// fuente, versión, estado, unidades y procedencia.
///
/// Los alimentos sintéticos permanecen exclusivamente en modo demo.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

enum UsdaNutrient {
  fiber('Fibra', 'g'),
  sugars('Azúcares totales', 'g'),
  saturatedFat('Grasas saturadas', 'g'),
  iron('Hierro', 'mg'),
  potassium('Potasio', 'mg'),
  sodium('Sodio', 'mg'),
  calcium('Calcio', 'mg'),
  zinc('Zinc', 'mg'),
  magnesium('Magnesio', 'mg'),
  cholesterol('Colesterol', 'mg'),
  vitaminB12('Vitamina B12', 'µg'),
  vitaminC('Vitamina C', 'mg'),
  selenium('Selenio', 'µg');

  const UsdaNutrient(this.label, this.unit);
  final String label;
  final String unit;

  String get recordKey => 'usdaNutrient_$name';
}

class UsdaFood {
  const UsdaFood({
    required this.id,
    required this.fdcId,
    required this.name,
    required this.sourceName,
    required this.state,
    required this.foodCategory,
    required this.energyKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    this.fiberG,
    this.sugarsG,
    this.saturatedFatG,
    this.ironMg,
    this.potassiumMg,
    this.sodiumMg,
    this.calciumMg,
    this.zincMg,
    this.magnesiumMg,
    this.cholesterolMg,
    this.vitaminB12Ug,
    this.vitaminCMg,
    this.seleniumUg,
    required this.provenance,
  });

  final String id;
  final int fdcId;
  final String name;
  final String sourceName;
  final String state;
  final String foodCategory;
  final double energyKcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final double? fiberG;
  final double? sugarsG;
  final double? saturatedFatG;
  final double? ironMg;
  final double? potassiumMg;
  final double? sodiumMg;
  final double? calciumMg;
  final double? zincMg;
  final double? magnesiumMg;
  final double? cholesterolMg;
  final double? vitaminB12Ug;
  final double? vitaminCMg;
  final double? seleniumUg;
  final FoodProvenance provenance;

  factory UsdaFood.fromJson(Map<String, dynamic> json) {
    final n = json['nutrients'] as Map<String, dynamic>;
    return UsdaFood(
      id: json['id'] as String,
      fdcId: json['fdcId'] as int,
      name: json['name'] as String,
      sourceName: json['sourceName'] as String,
      state: json['state'] as String,
      foodCategory: json['foodCategory'] as String? ?? '',
      energyKcal: (n['energy_kcal'] as num?)?.toDouble() ?? 0,
      proteinG: (n['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (n['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (n['carbs_g'] as num?)?.toDouble() ?? 0,
      fiberG: (n['fiber_g'] as num?)?.toDouble(),
      sugarsG: (n['sugars_g'] as num?)?.toDouble(),
      saturatedFatG: (n['saturated_fat_g'] as num?)?.toDouble(),
      ironMg: (n['iron_mg'] as num?)?.toDouble(),
      potassiumMg: (n['potassium_mg'] as num?)?.toDouble(),
      sodiumMg: (n['sodium_mg'] as num?)?.toDouble(),
      calciumMg: (n['calcium_mg'] as num?)?.toDouble(),
      zincMg: (n['zinc_mg'] as num?)?.toDouble(),
      magnesiumMg: (n['magnesium_mg'] as num?)?.toDouble(),
      cholesterolMg: (n['cholesterol_mg'] as num?)?.toDouble(),
      vitaminB12Ug: (n['vitamin_b12_ug'] as num?)?.toDouble(),
      vitaminCMg: (n['vitamin_c_mg'] as num?)?.toDouble(),
      seleniumUg: (n['selenium_ug'] as num?)?.toDouble(),
      provenance: FoodProvenance.fromJson(
        json['provenance'] as Map<String, dynamic>,
      ),
    );
  }

  String get description =>
      '$state · ${energyKcal.round()} kcal · P${proteinG.round()}g '
      'C${carbsG.round()}g G${fatG.round()}g';

  Map<UsdaNutrient, double> nutrientsFor(double grams) {
    final values = {
      UsdaNutrient.fiber: fiberG,
      UsdaNutrient.sugars: sugarsG,
      UsdaNutrient.saturatedFat: saturatedFatG,
      UsdaNutrient.iron: ironMg,
      UsdaNutrient.potassium: potassiumMg,
      UsdaNutrient.sodium: sodiumMg,
      UsdaNutrient.calcium: calciumMg,
      UsdaNutrient.zinc: zincMg,
      UsdaNutrient.magnesium: magnesiumMg,
      UsdaNutrient.cholesterol: cholesterolMg,
      UsdaNutrient.vitaminB12: vitaminB12Ug,
      UsdaNutrient.vitaminC: vitaminCMg,
      UsdaNutrient.selenium: seleniumUg,
    };
    return {
      for (final entry in values.entries)
        if (entry.value case final value?) entry.key: value * grams / 100,
    };
  }

  /// Escala los macros a una porción en gramos.
  ({double energy, double protein, double carbs, double fat}) scaleTo(double grams) {
    final factor = grams / 100;
    return (
      energy: energyKcal * factor,
      protein: proteinG * factor,
      carbs: carbsG * factor,
      fat: fatG * factor,
    );
  }
}

class FoodProvenance {
  const FoodProvenance({
    required this.source,
    required this.version,
    required this.license,
    required this.importedAt,
    required this.verified,
  });

  final String source;
  final String version;
  final String license;
  final String importedAt;
  final bool verified;

  factory FoodProvenance.fromJson(Map<String, dynamic> json) => FoodProvenance(
    source: json['source'] as String? ?? 'desconocida',
    version: json['version'] as String? ?? '',
    license: json['license'] as String? ?? '',
    importedAt: json['importedAt'] as String? ?? '',
    verified: json['verified'] == true,
  );
}

/// Carga el catálogo USDA desde assets (offline-first).
Future<List<UsdaFood>> loadUsdaCatalog() async {
  final text = await rootBundle.loadString('assets/nutrition/usda_catalog.json');
  final data = jsonDecode(text) as Map<String, dynamic>;
  return (data['foods'] as List)
      .map((f) => UsdaFood.fromJson(f as Map<String, dynamic>))
      .toList();
}

/// Busca en el catálogo USDA por nombre o categoría.
List<UsdaFood> searchUsdaFoods(List<UsdaFood> catalog, String query) {
  if (query.trim().isEmpty) return catalog;
  final q = query.toLowerCase().trim();
  return catalog.where((f) {
    return f.name.toLowerCase().contains(q) ||
        f.foodCategory.toLowerCase().contains(q) ||
        f.sourceName.toLowerCase().contains(q);
  }).toList();
}
