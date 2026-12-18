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
import math
import json
import sys
import time
from urllib.parse import urlencode
import urllib.request
from datetime import datetime, timezone

API_BASE = "https://api.nal.usda.gov/fdc/v1"

# IDs y unidades de nutrientes en la ficha original de FoodData Central.
NUTRIENTS = {
    1008: ("energy_kcal", "kcal"),
    1003: ("protein_g", "g"),
    1004: ("fat_g", "g"),
    1005: ("carbs_g", "g"),
    1079: ("fiber_g", "g"),
    2000: ("sugars_g", "g"),
    1087: ("calcium_mg", "mg"),
    1089: ("iron_mg", "mg"),
    1090: ("magnesium_mg", "mg"),
    1092: ("potassium_mg", "mg"),
    1093: ("sodium_mg", "mg"),
    1095: ("zinc_mg", "mg"),
    1103: ("selenium_ug", "µg"),
    1162: ("vitamin_c_mg", "mg"),
    1178: ("vitamin_b12_ug", "µg"),
    1253: ("cholesterol_mg", "mg"),
    1258: ("saturated_fat_g", "g"),
}
REQUIRED = {"energy_kcal", "protein_g", "fat_g", "carbs_g"}

# Los IDs se eligieron leyendo la descripción y el estado de la ficha oficial.
ARGENTINE_FOODS = (
    (173904, "Avena arrollada", "cruda/seca"),
    (171287, "Huevo entero", "crudo"),
    (168879, "Arroz blanco", "crudo"),
    (171077, "Pollo (pechuga)", "crudo"),
    (172130, "Carne vacuna magra", "cruda"),
    (173944, "Banana", "cruda"),
    (171688, "Manzana con cáscara", "cruda"),
    (172421, "Lentejas", "cocidas sin sal"),
    (170026, "Papa con cáscara", "cruda"),
    (169967, "Brócoli", "hervido y escurrido, sin sal"),
    (170457, "Tomate", "crudo"),
    (168462, "Espinaca", "cruda"),
)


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
            print(f"  FoodData Central respondió HTTP {e.code}", file=sys.stderr)
            return None
        except Exception as e:
            print(f"  Error de descarga: {type(e).__name__}", file=sys.stderr)
            time.sleep(5)
    return None


def extract_nutrients(food: dict) -> dict:
    """Extrae nutrientes clave de un alimento USDA."""
    result = {}
    for entry in food.get("foodNutrients", []):
        nutrient = entry["nutrient"]
        spec = NUTRIENTS.get(nutrient["id"])
        if spec is None:
            continue
        key, unit = spec
        amount = entry.get("amount")
        if (nutrient["unitName"] == unit and isinstance(amount, (int, float))
                and math.isfinite(amount) and amount >= 0):
            result[key] = amount
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description="Importa alimentos USDA a catálogo local")
    parser.add_argument("--api-key", default="DEMO_KEY", help="API key de USDA FDC")
    parser.add_argument("--out", default="assets/nutrition/usda_catalog.json", help="Salida JSON")
    parser.add_argument("--delay", type=float, default=2.0, help="Segundos entre requests")
    args = parser.parse_args()

    foods = []
    errors = []

    for i, (fdc_id, local_name, state) in enumerate(ARGENTINE_FOODS, 1):
        print(f"[{i}/{len(ARGENTINE_FOODS)}] {local_name} ({state})...")
        food = fetch_json(f"{API_BASE}/food/{fdc_id}?{urlencode({'api_key': args.api_key})}")
        if not food or food.get("fdcId") != fdc_id or food.get("dataType") != "SR Legacy":
            errors.append(f"{local_name} (FDC {fdc_id}): ficha SR Legacy no confirmada")
            continue

        nutrients = extract_nutrients(food)
        if not REQUIRED <= nutrients.keys():
            errors.append(f"{local_name} (FDC {fdc_id}): datos incompletos")
            continue

        records_date = datetime.strptime(food["publicationDate"], "%m/%d/%Y").date()
        foods.append({
            "id": f"usda-{fdc_id}",
            "fdcId": fdc_id,
            "name": local_name,
            "sourceName": food["description"],
            "state": state,
            "foodCategory": food.get("foodCategory", {}).get("description", ""),
            "dataType": food["dataType"],
            "nutrients": nutrients,
            "units": {"energy": "kcal", "macros": "g", "micros": "mg/µg"},
            "provenance": {
                "source": "USDA FoodData Central (SR Legacy)",
                "version": records_date.isoformat(),
                "license": "Dominio público (USDA). Términos: https://fdc.nal.usda.gov/help.html",
                "importedAt": datetime.now(timezone.utc).isoformat(),
                "verified": True,
            },
        })
        time.sleep(args.delay)

    if errors:
        print("El catálogo no se actualizó:", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1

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
    return 0


if __name__ == "__main__":
    sys.exit(main())
