#!/usr/bin/env python3
"""
Pipeline reproducible: importación de datos nutricionales USDA FoodData Central
a un catálogo local versionado para Liberes Health.

Fuentes:
- USDA FoodData Central API (https://api.nal.usda.gov/fdc/) — datos de dominio público.
- Licencia: los datos SR Legacy de USDA son de dominio público (términos en
  https://fdc.nal.usda.gov/help.html).

Uso:
    python3 scripts/import_usda_foods.py --api-key TU_CLAVE --out assets/nutrition/usda_catalog.json

La API key gratuita se obtiene en https://fdc.nal.usda.gov/api-key-signup.html
Sin --api-key, el script usa DEMO_KEY (limitada a 30 requests/hora).

Cada registro incluye: identificador estable (fdcId), nombre, fuente y versión,
estado crudo/cocido, energía, macronutrientes, micronutrientes disponibles,
unidades y procedencia. No se inventan valores faltantes.
"""

import argparse
import hashlib
import json
import sys
import time
import urllib.parse
import urllib.request
from datetime import datetime, timezone

API_BASE = "https://api.nal.usda.gov/fdc/v1"

# Nutrientes clave a extraer (nombre USDA → clave local)
NUTRIENT_MAP = {
    "Energy (kcal)": "energy_kcal",
    "Protein": "protein_g",
    "Total lipid (fat)": "fat_g",
    "Carbohydrate, by difference": "carbs_g",
    "Fiber, total dietary": "fiber_g",
    "Sugars, Total including NLEA sugars": "sugars_g",
    "Calcium, Ca": "calcium_mg",
    "Iron, Fe": "iron_mg",
    "Magnesium, Mg": "magnesium_mg",
    "Phosphorus, P": "phosphorus_mg",
    "Potassium, K": "potassium_mg",
    "Sodium, Na": "sodium_mg",
    "Zinc, Zn": "zinc_mg",
    "Cholesterol": "cholesterol_mg",
    "Fatty acids, total saturated": "saturated_fat_g",
    "Fatty acids, total monounsaturated": "monounsaturated_fat_g",
    "Fatty acids, total polyunsaturated": "polyunsaturated_fat_g",
    "Vitamin C, total ascorbic acid": "vitamin_c_mg",
    "Vitamin B-12": "vitamin_b12_ug",
    "Thiamin": "thiamin_mg",
    "Riboflavin": "riboflavin_mg",
    "Niacin": "niacin_mg",
    "Selenium, Se": "selenium_ug",
}

# Alimentos habituales en Argentina con sus términos de búsqueda USDA.
# La descripción USDA se mapea manualmente al nombre local en español.
ARGENTINE_FOODS = [
    {"query": "oats,regular,quick,not,fortified", "local_name": "Avena arrollada", "state": "cruda/seca"},
    {"query": "rice,white,medium-grain,raw,enriched", "local_name": "Arroz blanco", "state": "crudo"},
    {"query": "egg,whole,raw,fresh", "local_name": "Huevo entero", "state": "crudo"},
    {"query": "chicken,broiler,breast,skinless,boneless,raw", "local_name": "Pollo (pechuga)", "state": "crudo"},
    {"query": "chicken,broiler,breast,skinless,boneless,cooked,braised", "local_name": "Pollo (pechuga)", "state": "cocido"},
    {"query": "beef,round,steak,separable,lean,select,raw", "local_name": "Carne vacuna magra", "state": "cruda"},
    {"query": "bananas,raw", "local_name": "Banana", "state": "cruda"},
    {"query": "milk,whole,fortified", "local_name": "Leche entera", "state": "cruda"},
    {"query": "bread,wheat,white,commercially", "local_name": "Pan blanco", "state": "cocido"},
    {"query": "potato,raw,skinless", "local_name": "Papa", "state": "cruda"},
    {"query": "wheat,flour,soft,medium,promote", "local_name": "Harina de trigo", "state": "cruda"},
    {"query": "sunflower,seeds,dried,whole", "local_name": "Semillas de girasol", "state": "crudas"},
    {"query": "soybean,mature,raw", "local_name": "Soja", "state": "cruda"},
    {"query": "pork,leg,rump,half,with,skin,separable,lean,fat,trimmed", "local_name": "Cerdo (pierna)", "state": "crudo"},
    {"query": "yogurt,greek,plain,nonfat", "local_name": "Yogur griego natural", "state": "crudo"},
    {"query": "cheese,cheddar", "local_name": "Queso cheddar", "state": "curado"},
    {"query": "olive,oil,extravirgin", "local_name": "Aceite de oliva", "state": "virgen extra"},
    {"query": "tomatoes,raw", "local_name": "Tomate", "state": "crudo"},
    {"query": "onions,raw", "local_name": "Cebolla", "state": "cruda"},
    {"query": "carrots,raw", "local_name": "Zanahoria", "state": "cruda"},
]


def fetch_json(url, retries=3):
    """Descarga JSON con reintentos y respaldo ante rate limiting."""
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "liberes-health-importer/1.0"})
            with urllib.request.urlopen(req, timeout=30) as resp:
                return json.loads(resp.read().decode())
        except urllib.error.HTTPError as e:
            if e.code == 429:
                wait = 60 * (attempt + 1)
                print(f"  Rate limit (429). Esperando {wait}s...", file=sys.stderr)
                time.sleep(wait)
                continue
            print(f"  HTTP {e.code} en {url}", file=sys.stderr)
            return None
        except Exception as e:
            print(f"  Error: {e}", file=sys.stderr)
            time.sleep(5)
    return None


def extract_nutrients(food: dict) -> dict:
    """Extrae nutrientes clave de un alimento USDA."""
    result = {}
    for nutrient in food.get("foodNutrients", []):
        name = nutrient.get("nutrientName", "")
        if name in NUTRIENT_MAP:
            result[NUTRIENT_MAP[name]] = nutrient.get("value")
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description="Importa alimentos USDA a catálogo local")
    parser.add_argument("--api-key", default="DEMO_KEY", help="API key de USDA FDC")
    parser.add_argument("--out", default="assets/nutrition/usda_catalog.json", help="Salida JSON")
    parser.add_argument("--delay", type=float, default=2.0, help="Segundos entre requests")
    args = parser.parse_args()

    foods = []
    errors = []

    for i, item in enumerate(ARGENTINE_FOODS):
        print(f"[{i+1}/{len(ARGENTINE_FOODS)}] {item['local_name']} ({item['state']})...")
        query = urllib.parse.quote(item["query"])
        url = f"{API_BASE}/foods/search?api_key={args.api_key}&query={query}&pageSize=1&dataType=SR%20Legacy"
        data = fetch_json(url)
        if not data or not data.get("foods"):
            errors.append(f"{item['local_name']}: sin resultados")
            continue

        food = data["foods"][0]
        nutrients = extract_nutrients(food)

        # Verificar que tenga al menos energía y proteína (evitar registros incompletos)
        if nutrients.get("energy_kcal") is None or nutrients.get("protein_g") is None:
            errors.append(f"{item['local_name']} (fdcId {food.get('fdcId')}): datos incompletos")
            continue

        record = {
            "id": f"usda-{food['fdcId']}",
            "fdcId": food["fdcId"],
            "name": item["local_name"],
            "sourceName": food.get("description", ""),
            "state": item["state"],
            "foodCategory": food.get("foodCategory", ""),
            "dataType": food.get("dataType", ""),
            "nutrients": nutrients,
            "units": {"energy": "kcal", "macros": "g", "micros": "mg/µg"},
            "provenance": {
                "source": "USDA FoodData Central (SR Legacy)",
                "version": "2026-12-16",
                "license": "Dominio público (USDA)",
                "importedAt": datetime.now(timezone.utc).isoformat(),
            },
        }
        foods.append(record)
        time.sleep(args.delay)

    # Manifiesto con hashes para trazabilidad
    manifest = {
        "generatedAt": datetime.now(timezone.utc).isoformat(),
        "source": "USDA FoodData Central API (SR Legacy)",
        "license": "Dominio público (USDA). Términos: https://fdc.nal.usda.gov/help.html",
        "foodCount": len(foods),
        "errorCount": len(errors),
        "errors": errors,
        "records": [
            {
                "id": f["id"],
                "fdcId": f["fdcId"],
                "name": f["name"],
                "sha256": hashlib.sha256(
                    json.dumps(f["nutrients"], sort_keys=True).encode()
                ).hexdigest()[:16],
            }
            for f in foods
        ],
    }

    out_path = args.out
    with open(out_path, "w", encoding="utf-8") as fh:
        json.dump({"foods": foods, "manifest": manifest}, fh, ensure_ascii=False, indent=2)

    print(f"\n✓ {len(foods)} alimentos importados a {out_path}")
    if errors:
        print(f"✗ {len(errors)} errores:")
        for e in errors:
            print(f"  - {e}")
    return 0 if foods else 1


if __name__ == "__main__":
    sys.exit(main())
