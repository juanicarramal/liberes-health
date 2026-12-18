#!/usr/bin/env python3
"""
Genera ilustraciones SVG esquemáticas propias para el catálogo de ejercicios.

Autoría: Liberes Health (autoría propia, verificable). No incorpora recursos
de terceros. Las ilustraciones son esquemáticas: figuras de palos con
indicadores de movimiento, revisadas para representar correctamente la
posición inicial y final de cada patrón de movimiento.

Estilos:
- Líneas limpias, trazo uniforme, sin sombreado.
- Posición inicial (fantasma, opacidad 0.35) y posición final (sólida).
- Flechas de indicación de movimiento.
- Paleta sobria compatible con el tema de la app (accent #6746ad).

Uso:
    python3 scripts/generate_exercise_svgs.py --out assets/exercises
"""

import argparse
import math
import os

STROKE = "#242137"
ACCENT = "#6746ad"
GHOST_OPACITY = "0.35"

# Definiciones reutilizables de figuras (coordenadas en viewBox 0 0 200 140)
# Cada figura es una función que devuelve el cuerpo como path/line elements.

def head(cx, cy, r=9):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{STROKE}" stroke-width="3"/>'


def limb(x1, y1, x2, y2, accent=False):
    color = ACCENT if accent else STROKE
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="3.5" stroke-linecap="round"/>'


def joint(cx, cy):
    return f'<circle cx="{cx}" cy="{cy}" r="2.5" fill="{STROKE}"/>'


def arrowhead(x, y, dx, dy):
    length = math.hypot(dx, dy)
    ux, uy = dx / length, dy / length
    left = (x - 8 * ux - 4 * uy, y - 8 * uy + 4 * ux)
    right = (x - 8 * ux + 4 * uy, y - 8 * uy - 4 * ux)
    return (
        f'<path d="M{x},{y} L{left[0]:.2f},{left[1]:.2f} '
        f'L{right[0]:.2f},{right[1]:.2f} Z" fill="{ACCENT}"/>'
    )


def arrow(x1, y1, x2, y2):
    return (
        f'<path d="M {x1} {y1} L {x2} {y2}" stroke="{ACCENT}" stroke-width="2" '
        f'fill="none" stroke-dasharray="4 3"/>'
        + arrowhead(x2, y2, x2 - x1, y2 - y1)
    )


def wrap(body):
    """Envuelve las formas SVG. La app muestra el nombre como texto accesible."""
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 140" width="200" height="140">
  <rect width="200" height="140" fill="#ffffff" rx="10"/>
  {body}
</svg>'''


# ── Figuras por patrón de movimiento ──────────────────────────────────────
# Coordinate system: figura de pie ~y 20 (cabeza) a 120 (pies).
# Acostado: figura horizontal.

def figure_squat(start_y_offset=0, end_y_offset=0):
    """Sentadilla: de parado a semisentada."""
    parts = []
    # Fantasma (posición inicial, de parado)
    gx = [
        head(100, 25),
        limb(100, 34, 100, 70),  # torso
        limb(100, 45, 82, 62), limb(100, 45, 118, 62),  # brazos
        limb(100, 70, 92, 95), limb(92, 95, 92, 118),  # pierna izq
        limb(100, 70, 108, 95), limb(108, 95, 108, 118),  # pierna der
        joint(100, 70),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(gx)}</g>')
    # Posición final (semisentada)
    fin = [
        head(100, 48),
        limb(100, 57, 104, 82),  # torso inclinado
        limb(100, 65, 78, 72), limb(100, 65, 122, 72),  # brazos adelante
        limb(104, 82, 84, 92), limb(84, 92, 90, 118),  # pierna izq flexionada
        limb(104, 82, 118, 92), limb(118, 92, 112, 118),  # pierna der
        joint(104, 82), joint(84, 92), joint(118, 92),
    ]
    parts.append("".join(fin))
    parts.append(arrow(70, 40, 70, 75))
    return "".join(parts)


def figure_pushup():
    """Flexión: plancha alta a pecho bajo."""
    parts = []
    # Fantasma (plancha alta)
    alta = [
        head(35, 52),
        limb(44, 56, 165, 78),  # torso horizontal
        limb(48, 58, 52, 90), limb(160, 76, 165, 90),  # brazos y piernas
        joint(52, 90), joint(165, 90),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(alta)}</g>')
    # Posición final (pecho bajo)
    baja = [
        head(35, 72),
        limb(44, 76, 165, 88),  # torso bajo
        limb(48, 78, 40, 100), limb(160, 86, 165, 100),  # codos flexionados
        joint(40, 100), joint(165, 100), joint(48, 78),
    ]
    parts.append("".join(baja))
    parts.append(arrow(90, 50, 90, 70))
    return "".join(parts)


def figure_chair_dip():
    chair = '<path d="M36 68 H80 M42 68 V116 M74 68 V116" fill="none" stroke="#766b88" stroke-width="3"/>'
    start = "".join([
        head(91, 25), limb(91, 34, 90, 66), limb(90, 41, 79, 68),
        limb(90, 66, 132, 88), limb(132, 88, 145, 116),
    ])
    end = "".join([
        head(91, 46), limb(91, 55, 89, 87), limb(90, 61, 69, 78),
        limb(69, 78, 79, 68), limb(89, 87, 133, 90), limb(133, 90, 145, 116),
    ])
    return chair + f'<g opacity="{GHOST_OPACITY}">{start}</g>' + end + arrow(112, 33, 112, 57)


def figure_shoulder_tap():
    return "".join([
        head(35, 55), limb(44, 59, 157, 80),
        limb(53, 61, 56, 100), limb(157, 80, 169, 97),
        limb(157, 80, 160, 100),
        f'<g opacity="{GHOST_OPACITY}">{limb(64, 63, 71, 94)}</g>',
        limb(64, 63, 77, 75, accent=True),
        limb(77, 75, 53, 63, accent=True),
        arrow(87, 98, 87, 78),
    ])


def figure_plank():
    """Plancha: línea recta estática."""
    return "".join([
        head(35, 55),
        limb(44, 59, 165, 80),
        limb(48, 61, 52, 95), limb(160, 78, 165, 95),
        joint(52, 95), joint(165, 95),
        arrow(100, 35, 100, 50),
    ])


def figure_bridge():
    """Puente de glúteo: de acostado a cadera elevada."""
    parts = []
    # Fantasma (acostado)
    acostado = [
        head(30, 95),
        limb(39, 98, 110, 100),  # torso en el piso
        limb(110, 100, 135, 80), limb(135, 80, 155, 100),  # piernas dobladas
        joint(110, 100), joint(135, 80),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(acostado)}</g>')
    # Posición final (cadera arriba)
    puente = [
        head(30, 95),
        limb(39, 98, 95, 70),  # torso elevado
        limb(95, 70, 135, 78),  # cadera-high
        limb(135, 78, 155, 100),  # pierna bajando
        joint(95, 70), joint(135, 78),
    ]
    parts.append("".join(puente))
    parts.append(arrow(100, 95, 100, 72))
    return "".join(parts)


def figure_row():
    """Remo: brazo tirando hacia la cadera."""
    parts = []
    # Fantasma (brazo estirado)
    estirado = [
        head(100, 30),
        limb(100, 39, 100, 75),
        limb(100, 48, 100, 85),  # brazo colgando
        limb(100, 75, 90, 100), limb(90, 100, 88, 120),
        limb(100, 75, 110, 100), limb(110, 100, 112, 120),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(estirado)}</g>')
    # Posición final (codo atrás, mano a cadera)
    tirado = [
        head(100, 30),
        limb(100, 39, 100, 75),
        limb(100, 48, 88, 62), limb(88, 62, 100, 72),  # codo doblado atrás
        limb(100, 75, 90, 100), limb(90, 100, 88, 120),
        limb(100, 75, 110, 100), limb(110, 100, 112, 120),
        joint(88, 62),
    ]
    parts.append("".join(tirado))
    parts.append(arrow(75, 55, 95, 68))
    return "".join(parts)


def figure_lunge():
    """Zancata: paso largo con rodilla trasera baja."""
    parts = []
    # Fantasma (de parado)
    parado = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 45, 85, 60), limb(100, 45, 115, 60),
        limb(100, 70, 95, 95), limb(95, 95, 95, 118),
        limb(100, 70, 105, 95), limb(105, 95, 105, 118),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(parado)}</g>')
    # Posición final (zancata)
    zancata = [
        head(110, 32),
        limb(110, 41, 108, 75),  # torso erguido
        limb(110, 50, 95, 62), limb(110, 50, 125, 62),
        limb(108, 75, 125, 90), limb(125, 90, 128, 118),  # pierna delantera
        limb(108, 75, 88, 95), limb(88, 95, 80, 118),  # pierna trasera
        joint(125, 90), joint(88, 95),
    ]
    parts.append("".join(zancata))
    parts.append(arrow(75, 60, 75, 95))
    return "".join(parts)


def figure_deadbug():
    """Dead bug: boca arriba, extremos opuestos extendidos."""
    parts = []
    # Fantasma (posición inicial 90/90)
    inicial = [
        head(30, 95),
        limb(39, 98, 110, 100),  # torso en piso
        limb(110, 100, 120, 70), limb(120, 70, 130, 100),  # rodillas 90
        limb(45, 96, 40, 65),  # brazo arriba
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(inicial)}</g>')
    # Posición final (pierna y brazo opuestos extendidos)
    final = [
        head(30, 95),
        limb(39, 98, 110, 100),
        limb(110, 100, 120, 70), limb(120, 70, 125, 55),  # una pierna arriba
        limb(45, 96, 38, 60),  # brazo opuesto extendido
        joint(120, 70),
    ]
    parts.append("".join(final))
    parts.append(arrow(150, 90, 165, 60))
    return "".join(parts)


def figure_bird_dog():
    """Bird dog: cuadrupedia con brazo y pierna opuestos extendidos."""
    parts = []
    # Fantasma (cuadrupedia)
    cuadru = [
        head(35, 55),
        limb(44, 59, 160, 62),  # torso horizontal
        limb(50, 61, 52, 95), limb(155, 64, 158, 95),  # 4 apoyos
        joint(52, 95), joint(158, 95),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(cuadru)}</g>')
    # Posición final (brazo der + pierna izq extendidos)
    extendido = [
        head(35, 55),
        limb(44, 59, 160, 62),
        limb(50, 61, 30, 58),  # brazo izq extendido adelante
        limb(155, 64, 180, 60),  # pierna der extendida atrás
        joint(52, 95), joint(158, 95),
    ]
    parts.append("".join(extendido))
    parts.append(arrow(20, 45, 45, 55))
    return "".join(parts)


def figure_cat_cow():
    """Gato-camello: espalda redondeada y hundida."""
    parts = []
    # Fantasma (camello, hundida)
    camello = [
        head(30, 75),
        f'<path d="M 39 78 Q 100 95 165 80" fill="none" stroke="{STROKE}" stroke-width="3.5"/>',
        limb(55, 82, 55, 105), limb(150, 84, 150, 105),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(camello)}</g>')
    # Posición final (gato, redondeada)
    gato = [
        head(30, 60),
        f'<path d="M 39 63 Q 100 40 165 62" fill="none" stroke="{STROKE}" stroke-width="3.5"/>',
        limb(55, 55, 55, 105), limb(150, 58, 150, 105),
    ]
    parts.append("".join(gato))
    parts.append(arrow(100, 30, 100, 55))
    return "".join(parts)


def figure_jumping_jack():
    """Jumping jacks: saltos con apertura de brazos y piernas."""
    parts = []
    # Fantasma (juntas)
    juntas = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 42, 92, 68), limb(100, 42, 108, 68),
        limb(100, 70, 96, 95), limb(96, 95, 95, 118),
        limb(100, 70, 104, 95), limb(104, 95, 105, 118),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(juntas)}</g>')
    # Posición final (abierta)
    abierta = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 42, 70, 25), limb(100, 42, 130, 25),  # brazos arriba
        limb(100, 70, 75, 95), limb(75, 95, 65, 118),  # piernas abiertas
        limb(100, 70, 125, 95), limb(125, 95, 135, 118),
    ]
    parts.append("".join(abierta))
    parts.append(arrow(55, 50, 75, 35))
    parts.append(arrow(145, 50, 125, 35))
    return "".join(parts)


def figure_mountain_climbers():
    """Mountain climbers: plancha con rodilla al pecho."""
    parts = []
    # Fantasma (plancha)
    plancha = [
        head(35, 50),
        limb(44, 54, 165, 75),
        limb(48, 56, 52, 90), limb(160, 73, 165, 90),
        joint(52, 90), joint(165, 90),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(plancha)}</g>')
    # Posición final (rodilla al pecho)
    rodilla = [
        head(35, 50),
        limb(44, 54, 165, 75),
        limb(48, 56, 52, 90),
        limb(160, 73, 130, 60), limb(130, 60, 120, 75),  # rodilla recogida
        joint(130, 60),
    ]
    parts.append("".join(rodilla))
    parts.append(arrow(150, 85, 130, 62))
    return "".join(parts)


def figure_superman():
    """Superman: boca abajo, brazos y piernas elevados."""
    parts = []
    # Fantasma (acostado)
    acostado = [
        head(35, 88),
        limb(44, 91, 160, 93),
        limb(50, 93, 55, 105), limb(150, 94, 155, 105),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(acostado)}</g>')
    # Posición final (elevado)
    elevado = [
        head(35, 75),
        limb(44, 78, 160, 80),
        limb(50, 80, 25, 62),  # brazo adelante-arriba
        limb(150, 82, 180, 65),  # pierna atrás-arriba
    ]
    parts.append("".join(elevado))
    parts.append(arrow(100, 100, 100, 82))
    return "".join(parts)


def figure_child_pose():
    """Child's pose: arrodillado con torso sobre muslos."""
    parts = [
        head(55, 88),
        f'<path d="M 64 90 Q 105 78 145 92" fill="none" stroke="{STROKE}" stroke-width="3.5"/>',
        limb(70, 92, 50, 108),  # brazo estirado adelante
        limb(145, 92, 150, 112),  # cadera a talones
        limb(150, 112, 120, 112),  # piernas dobladas
    ]
    return "".join(parts)


def figure_stretch_hamstring():
    """Estiramiento de isquiotibiales: sentado con pierna estirada."""
    parts = [
        head(60, 45),
        limb(60, 54, 62, 85),  # torso erguido
        limb(60, 62, 85, 95),  # brazo hacia el pie
        limb(62, 85, 130, 95),  # pierna estirada
        limb(62, 85, 45, 105),  # otra pierna doblada
        joint(85, 95),
        arrow(100, 60, 80, 85),
    ]
    return "".join(parts)


def figure_press_shoulder():
    """Press de hombro: mancuernas de hombro a techo."""
    parts = []
    # Fantasma (posición baja)
    baja = [
        head(100, 30),
        limb(100, 39, 100, 78),
        limb(100, 48, 80, 45), limb(80, 45, 80, 32),  # codo 90, mancuerna baja
        limb(100, 48, 120, 45), limb(120, 45, 120, 32),
        limb(100, 78, 92, 100), limb(92, 100, 90, 120),
        limb(100, 78, 108, 100), limb(108, 100, 110, 120),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(baja)}</g>')
    # Posición final (brazos arriba)
    arriba = [
        head(100, 30),
        limb(100, 39, 100, 78),
        limb(100, 48, 82, 28), limb(82, 28, 82, 15),
        limb(100, 48, 118, 28), limb(118, 28, 118, 15),
        limb(100, 78, 92, 100), limb(92, 100, 90, 120),
        limb(100, 78, 108, 100), limb(108, 100, 110, 120),
    ]
    parts.append("".join(arriba))
    # Mancuernas
    parts.append(f'<rect x="76" y="10" width="12" height="6" rx="2" fill="{ACCENT}"/>')
    parts.append(f'<rect x="112" y="10" width="12" height="6" rx="2" fill="{ACCENT}"/>')
    parts.append(arrow(65, 40, 65, 18))
    return "".join(parts)


def figure_curl():
    """Curl de bíceps: mancuerna de muslo a hombro."""
    parts = []
    # Fantasma (brazo estirado)
    estirado = [
        head(100, 28),
        limb(100, 37, 100, 75),
        limb(100, 46, 96, 75),  # brazo colgando
        limb(100, 75, 92, 98), limb(92, 98, 90, 118),
        limb(100, 75, 108, 98), limb(108, 98, 110, 118),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(estirado)}</g>')
    # Posición final (curl arriba)
    arriba = [
        head(100, 28),
        limb(100, 37, 100, 75),
        limb(100, 46, 88, 58), limb(88, 58, 92, 42),  # codo 90, mancuerna al hombro
        limb(100, 75, 92, 98), limb(92, 98, 90, 118),
        limb(100, 75, 108, 98), limb(108, 98, 110, 118),
        joint(88, 58),
    ]
    parts.append("".join(arriba))
    parts.append(f'<rect x="86" y="36" width="12" height="6" rx="2" fill="{ACCENT}"/>')
    parts.append(arrow(72, 70, 82, 48))
    return "".join(parts)


def figure_band_row():
    """Remo con banda: banda fija al frente, codos atrás."""
    parts = []
    # Fantasma (brazos estirados al frente)
    estirados = [
        head(100, 30),
        limb(100, 39, 100, 75),
        limb(100, 48, 130, 52), limb(130, 52, 155, 52),  # brazos al frente
        limb(100, 75, 92, 98), limb(92, 98, 90, 118),
        limb(100, 75, 108, 98), limb(108, 98, 110, 118),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(estirados)}</g>')
    # Posición final (codos atrás)
    atras = [
        head(100, 30),
        limb(100, 39, 100, 75),
        limb(100, 48, 85, 55), limb(85, 55, 95, 68),  # codos atrás
        limb(100, 75, 92, 98), limb(92, 98, 90, 118),
        limb(100, 75, 108, 98), limb(108, 98, 110, 118),
        joint(85, 55),
    ]
    parts.append("".join(atras))
    # Banda (elástica)
    parts.append(f'<path d="M 155 52 Q 145 60 130 58" fill="none" stroke="{ACCENT}" stroke-width="2.5"/>')
    parts.append(arrow(70, 45, 88, 58))
    return "".join(parts)


def figure_band_press():
    """Press con banda: pisando la banda, empuje arriba."""
    parts = []
    # Fantasma (banda a los hombros)
    abajo = [
        head(100, 32),
        limb(100, 41, 100, 80),
        limb(100, 50, 82, 48), limb(82, 48, 84, 36),
        limb(100, 50, 118, 48), limb(118, 48, 116, 36),
        limb(100, 80, 92, 102), limb(92, 102, 90, 120),
        limb(100, 80, 108, 102), limb(108, 102, 110, 120),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(abajo)}</g>')
    # Posición final (empuje)
    empuje = [
        head(100, 32),
        limb(100, 41, 100, 80),
        limb(100, 50, 84, 30), limb(84, 30, 84, 18),
        limb(100, 50, 116, 30), limb(116, 30, 116, 18),
        limb(100, 80, 92, 102), limb(92, 102, 90, 120),
        limb(100, 80, 108, 102), limb(108, 102, 110, 120),
    ]
    parts.append("".join(empuje))
    parts.append(f'<path d="M 84 120 Q 100 112 116 120" fill="none" stroke="{ACCENT}" stroke-width="2.5"/>')
    parts.append(arrow(68, 42, 78, 22))
    return "".join(parts)


def figure_hinge():
    """Bisagra de cadera: torso baja, espalda recta."""
    parts = []
    # Fantasma (de parado)
    parado = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 45, 88, 62), limb(100, 45, 112, 62),
        limb(100, 70, 94, 95), limb(94, 95, 92, 118),
        limb(100, 70, 106, 95), limb(106, 95, 108, 118),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(parado)}</g>')
    # Posición final (bisagra)
    bisagra = [
        head(65, 62),
        limb(74, 66, 118, 82),  # torso inclinado, espalda recta
        limb(80, 70, 95, 88),  # brazo colgando
        limb(118, 82, 112, 100), limb(112, 100, 110, 118),  # piernas
        joint(118, 82),
    ]
    parts.append("".join(bisagra))
    parts.append(arrow(50, 45, 62, 60))
    return "".join(parts)


def figure_side_plank():
    """Plancha lateral: cuerpo de lado en línea recta."""
    parts = [
        head(45, 45),
        limb(52, 50, 160, 85),  # cuerpo diagonal
        limb(55, 52, 58, 88),  # antebrazo abajo
        limb(155, 82, 160, 100),  # piernas
        joint(58, 88), joint(160, 100),
        arrow(100, 30, 100, 55),
    ]
    return "".join(parts)


def figure_glute_kickback():
    """Patada de glúteo: cuadrupedia, pierna atrás arriba."""
    parts = [
        head(40, 55),
        limb(49, 59, 150, 65),  # torso horizontal
        limb(55, 61, 58, 95),  # brazo adelante apoyo
        limb(150, 65, 152, 95),  # rodilla apoyo
        limb(150, 65, 185, 45),  # pierna atrás-arriba
        joint(58, 95), joint(152, 95),
        arrow(165, 80, 182, 50),
    ]
    return "".join(parts)


def figure_hollow_hold():
    """Hollow hold: boca abajo, hombros y piernas elevados (barco)."""
    parts = [
        head(40, 80),
        f'<path d="M 49 83 Q 100 60 150 82" fill="none" stroke="{STROKE}" stroke-width="3.5"/>',
        limb(55, 78, 30, 62),  # brazo atrás
        limb(150, 82, 175, 62),  # piernas arriba
    ]
    return "".join(parts)


def figure_russian_twist():
    """Russian twist: sentado, torso atrás, giro."""
    parts = [
        head(95, 40),
        limb(95, 49, 100, 78),  # torso inclinado atrás
        limb(95, 58, 75, 50), limb(75, 50, 60, 58),  # brazos adelante
        limb(100, 78, 125, 85), limb(125, 85, 145, 80),  # piernas dobladas
        joint(100, 78),
        f'<path d="M 60 45 A 25 25 0 0 1 85 35" fill="none" stroke="{ACCENT}" stroke-width="2" stroke-dasharray="4 3"/>'
        + arrowhead(85, 35, 1, 0.12),
    ]
    return "".join(parts)


def figure_burpee():
    """Burpee: de parado a plancha y de vuelta."""
    parts = []
    # Fantasma (de parado)
    parado = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 45, 88, 60), limb(100, 45, 112, 60),
        limb(100, 70, 94, 95), limb(94, 95, 92, 118),
        limb(100, 70, 106, 95), limb(106, 95, 108, 118),
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(parado)}</g>')
    # Posición final (plancha)
    plancha = [
        head(35, 52),
        limb(44, 56, 160, 76),
        limb(48, 58, 52, 92), limb(155, 74, 160, 92),
        joint(52, 92), joint(160, 92),
    ]
    parts.append("".join(plancha))
    parts.append(arrow(100, 30, 60, 50))
    return "".join(parts)


def figure_high_knees():
    """High knees: trote en el lugar con rodillas altas."""
    parts = []
    # Fantasma (pie de apoyo)
    apoyo = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 44, 85, 58), limb(100, 44, 115, 58),
        limb(100, 70, 96, 95), limb(96, 95, 94, 118),  # pierna apoyo
        limb(100, 70, 108, 88),  # otra pierna flexionada
    ]
    parts.append(f'<g opacity="{GHOST_OPACITY}">{"".join(apoyo)}</g>')
    # Posición final (rodilla arriba)
    arriba = [
        head(100, 25),
        limb(100, 34, 100, 70),
        limb(100, 44, 82, 55), limb(100, 44, 118, 55),
        limb(100, 70, 96, 95), limb(96, 95, 94, 118),
        limb(100, 70, 115, 60), limb(115, 60, 105, 50),  # rodilla alta
        joint(115, 60),
    ]
    parts.append("".join(arriba))
    parts.append(arrow(125, 85, 112, 55))
    return "".join(parts)


# ── Mapeo patrón → figura ─────────────────────────────────────────────────
PATTERNS = {
    "squat": figure_squat,
    "pushup": figure_pushup,
    "plank": figure_plank,
    "dip": figure_chair_dip,
    "shouldertap": figure_shoulder_tap,
    "bridge": figure_bridge,
    "row": figure_row,
    "lunge": figure_lunge,
    "deadbug": figure_deadbug,
    "birddog": figure_bird_dog,
    "catcow": figure_cat_cow,
    "jumpingjacks": figure_jumping_jack,
    "mountainclimbers": figure_mountain_climbers,
    "superman": figure_superman,
    "childpose": figure_child_pose,
    "stretch": figure_stretch_hamstring,
    "press": figure_press_shoulder,
    "curl": figure_curl,
    "bandrow": figure_band_row,
    "bandpress": figure_band_press,
    "hinge": figure_hinge,
    "sideplank": figure_side_plank,
    "kickback": figure_glute_kickback,
    "hollow": figure_hollow_hold,
    "twist": figure_russian_twist,
    "burpee": figure_burpee,
    "highknees": figure_high_knees,
}

# ── Mapeo ejercicio del catálogo → patrón visual ──────────────────────────
# Los ejercicios sin patrón específico usan la figura más cercana.
EXERCISE_PATTERN = {
    # Peso corporal — piernas
    "sentadilla-silla": "squat",
    "sentadilla-isometrica": "squat",
    "zancasta": "lunge",
    "zancata-asistida": "lunge",
    "sentadilla-lateral": "lunge",
    "clamshell": "sideplank",
    "puente-gluteo": "bridge",
    "puente-banda": "bridge",
    # Peso corporal — empuje
    "flexion-pared": "pushup",
    "flexion-rodillas": "pushup",
    "fondos-silla": "dip",
    # Peso corporal — core
    "plancha": "plank",
    "plancha-lateral": "sideplank",
    "plancha-rodillas": "plank",
    "plancha-lateral-rodillas": "sideplank",
    "plancha-inclinada": "plank",
    "plancha-dinamica": "plank",
    "plancha-toques-hombro": "shouldertap",
    "bird-dog": "birddog",
    "dead-bug": "deadbug",
    "superman": "superman",
    "hollow-hold": "hollow",
    "russian-twist": "twist",
    "bicicleta": "twist",
    "plancha-lateral-rotacion": "sideplank",
    # Movilidad
    "gato-camello": "catcow",
    "rotacion-toracica": "catcow",
    "child-pose": "childpose",
    "estiramiento-isquios": "stretch",
    "windmill": "stretch",
    # Cardio
    "jumping-jacks": "jumpingjacks",
    "burpee-sin-salto": "burpee",
    "mountain-climbers": "mountainclimbers",
    "high-knees": "highknees",
    # Bandas
    "remo-banda": "bandrow",
    "press-banda": "bandpress",
    "bisagra-banda": "hinge",
    "abduccion-banda": "sideplank",
    "face-pull": "bandrow",
    # Mancuernas
    "remo-mancuerna": "row",
    "press-mancuernas": "press",
    "sentadilla-mancuerna": "squat",
    "peso-muerto-rumano": "hinge",
    "curl-biceps": "curl",
    "extensores-triceps": "press",
    "elevaciones-laterales": "press",
    "curl-martillo": "curl",
    "press-frances": "press",
    "elevaciones-frontales": "press",
    "zancata-bulgara": "lunge",
    # Gimnasio
    "remo-polea": "row",
    "prensa-piernas": "squat",
    "jalon-polea": "row",
    "press-banca": "pushup",
    "curl-femoral": "hinge",
    "press-inclinado": "pushup",
    "extension-banco-romano": "superman",
}


def main():
    parser = argparse.ArgumentParser(description="Genera SVGs de ejercicios")
    parser.add_argument("--out", default="assets/exercises", help="Directorio de salida")
    args = parser.parse_args()

    os.makedirs(args.out, exist_ok=True)
    generated = 0
    for exercise_id, pattern in EXERCISE_PATTERN.items():
        svg = wrap(PATTERNS[pattern]())
        path = os.path.join(args.out, f"{exercise_id}.svg")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(svg)
        generated += 1

    print(f"✓ {generated} SVGs generados en {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
