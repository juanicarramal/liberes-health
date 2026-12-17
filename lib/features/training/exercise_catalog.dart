/// Catálogo offline de ejercicios con fichas en español.
///
/// Autoría propia: descripciones, músculos y alternativas redactadas para
/// esta aplicación. No se incorporaron medios ni datos de terceros.
/// Cada ficha explica la ejecución, la respiración y las precauciones.
library;

enum Equipment {
  bodyweight('Peso corporal'),
  band('Bandas elásticas'),
  dumbbell('Mancuernas'),
  gym('Gimnasio');

  const Equipment(this.label);
  final String label;
}

enum MuscleGroup {
  chest('Pecho'),
  back('Espalda'),
  shoulders('Hombros'),
  arms('Brazos'),
  core('Core'),
  legs('Piernas'),
  glutes('Glúteos'),
  fullBody('Cuerpo completo');

  const MuscleGroup(this.label);
  final String label;
}

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.equipment,
    required this.muscles,
    required this.instructions,
    required this.breathing,
    required this.tips,
    this.alternatives = const [],
    this.beginnerFriendly = true,
    this.provenance = 'Autoría propia Liberes Health',
  });

  final String id;
  final String name;
  final Equipment equipment;
  final List<MuscleGroup> muscles;
  final List<String> instructions;
  final String breathing;
  final List<String> tips;
  final List<String> alternatives;
  final bool beginnerFriendly;
  final String provenance;

  String get muscleLabels => muscles.map((m) => m.label).join(', ');

  /// Ruta del asset SVG de ilustración (autoría propia, offline).
  String get illustrationAsset => 'assets/exercises/$id.svg';
}

const exerciseCatalog = <Exercise>[
  // ── Peso corporal ──────────────────────────────────────────────
  Exercise(
    id: 'sentadilla-silla',
    name: 'Sentadilla a silla',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes],
    instructions: [
      'Colocá una silla robusta detrás de vos, a la altura de las rodillas.',
      'Pies al ancho de caderas, puntas levemente hacia afuera.',
      'Inspirá y bajá la cadera hacia atrás hasta tocar suavemente la silla.',
      'Exhalá y empujá el piso con los talones para volver a parado.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'Rodillas en línea con los pies, sin que se metan hacia adentro.',
      'Pecho arriba y mirada al frente.',
      'Si la silla resbala, usá una contra la pared.',
    ],
    alternatives: ['Sentadilla goblet con mancuerna', 'Sentadilla isométrica contra pared'],
  ),
  Exercise(
    id: 'flexion-pared',
    name: 'Flexión contra pared',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.chest, MuscleGroup.arms],
    instructions: [
      'Parate frente a una pared a un paso de distancia.',
      'Apoyá las manos a la altura de los hombros, dedos abiertos.',
      'Doblá los codos y acercá el pecho a la pared.',
      'Empujá la pared para volver a la posición inicial.',
    ],
    breathing: 'Inspirá al acercarte, exhalá al empujar.',
    tips: [
      'Cuerpo en línea recta desde la cabeza al talón.',
      'Codos a 45° del torso, no a 90°.',
      'Menos ángulo = más fácil. Más ángulo = más difícil.',
    ],
    alternatives: ['Press de banca con mancuernas', 'Press de hombro con mancuernas'],
  ),
  Exercise(
    id: 'plancha',
    name: 'Plancha frontal',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.shoulders],
    instructions: [
      'Apoyá antebrazos y puntas de los pies en el piso.',
      'Codos debajo de los hombros, cuerpo en línea recta.',
      'Contrá abdomen y glúteos sin dejar caer la cadera.',
      'Mantené la posición respirando con normalidad.',
    ],
    breathing: 'Respirá corto y constante; no aguantes el aire.',
    tips: [
      'Si sentís dolor lumbar, bajá las rodillas o acortá el tiempo.',
      'No dejes subir la cadera: la plancha vale por calidad, no por duración.',
      'Mirá el piso para no forzar el cuello.',
    ],
    alternatives: ['Plancha con rodillas', 'Plancha inclinada'],
  ),
  Exercise(
    id: 'puente-gluteo',
    name: 'Puente de glúteo',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.glutes, MuscleGroup.legs, MuscleGroup.core],
    instructions: [
      'Acostate boca arriba, rodillas dobladas, pies apoyados cerca de los glúteos.',
      'Exhalá y empujá con los talones elevando la cadera.',
      'Apretá glúteos arriba; no arquees la espalda lumbar.',
      'Bajá controladamente hasta casi tocar el piso.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'El movimiento nace de los glúteos, no de la espalda.',
      'Podés hacer una pausa de 2 segundos arriba.',
      'Si es muy fácil, agregá una banda sobre las rodillas.',
    ],
    alternatives: ['Puente de glúteo con banda', 'Abducción de cadera con banda'],
  ),
  Exercise(
    id: 'zancasta',
    name: 'Zancata estática (split squat)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes, MuscleGroup.core],
    instructions: [
      'Da un paso largo hacia adelante con un pie y otro atrás.',
      'Baja la rodilla trasera hacia el piso manteniendo el torso erguido.',
      'La rodilla delantera queda sobre el tobillo, sin pasar los dedos.',
      'Empujá con el talón delantero para volver a subir.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'Apoyá una mano en la pared si necesitás equilibrio.',
      'Empezá con poco rango de movimiento.',
      'Alterná la pierna delantera en cada serie.',
    ],
    alternatives: ['Zancata asistida con pared', 'Sentadilla búlgara'],
  ),
  Exercise(
    id: 'plancha-lateral',
    name: 'Plancha lateral',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Acostate de costado y apoyá el antebrazo debajo del hombro.',
      'Doblá las rodillas a 90° si necesitás empezar más fácil.',
      'Elevá la cadera formando una línea recta cabeza-talones.',
      'Mantené arriba el hombro, sin dejarlo caer.',
    ],
    breathing: 'Respirá constante durante la held.',
    tips: [
      'Empezá con 10–15 segundos por lado.',
      'La versión con rodillas dobladas reduce la carga a la mitad.',
      'No dejes que la cadera caiga hacia el piso.',
    ],
    alternatives: ['Plancha lateral con rodillas', 'Plancha inclinada'],
  ),
  Exercise(
    id: 'superman',
    name: 'Superman lumbar',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.back, MuscleGroup.glutes],
    instructions: [
      'Acostate boca abajo con brazos estirados hacia adelante.',
      'Exhalá y elevá simultáneamente brazos, pecho y piernas.',
      'Mirá el piso para no forzar el cuello.',
      'Bajá controladamente y repetí.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'Movimiento lento y controlado, no impulsivo.',
      'Si sentís molestia lumbar, hacelo más pequeño o saltalo.',
      'Mantené la pausa 1–2 segundos arriba.',
    ],
    alternatives: ['Bird dog', 'Extensión lumbar en banco romano'],
  ),
  Exercise(
    id: 'bird-dog',
    name: 'Bird dog',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.back],
    instructions: [
      'Apoyá manos debajo de hombros y rodillas debajo de caderas.',
      'Extendé brazo derecho y pierna izquierda hasta la horizontal.',
      'Pausá 2 segundos, volvé y cambiá de lado.',
      'La cadera se mantiene nivelada, sin girar.',
    ],
    breathing: 'Exhalá al extender, inspirá al volver.',
    tips: [
      'Calidad sobre cantidad: movimiento lento.',
      'Imaginá que equilibrás un vaso sobre la espalda.',
      'Si temblás, reducí el rango.',
    ],
    alternatives: ['Dead bug (insecto muerto)', 'Plancha dinámica (toques de hombro)'],
  ),

  // ── Bandas elásticas ───────────────────────────────────────────
  Exercise(
    id: 'remo-banda',
    name: 'Remo con banda',
    equipment: Equipment.band,
    muscles: [MuscleGroup.back, MuscleGroup.arms],
    instructions: [
      'Fijá la banda a la altura del pecho frente a vos.',
      'Agarrá los extremos, brazos estirados, hombros relajados.',
      'Llevá los codos hacia atrás apretando los omóplatos.',
      'Volvé extendiendo los brazos sin dejar que la banda tire.',
    ],
    breathing: 'Exhalá al tirar, inspirá al volver.',
    tips: [
      'Pecho abierto durante todo el movimiento.',
      'No compactes lumbar: el movimiento es de hombros y codos.',
      'Menos tensión = banda más corta o agarre más cerrado.',
    ],
    alternatives: ['Remo a una mano con mancuerna', 'Face pull con banda'],
  ),
  Exercise(
    id: 'press-banda',
    name: 'Press de hombro con banda',
    equipment: Equipment.band,
    muscles: [MuscleGroup.shoulders, MuscleGroup.arms],
    instructions: [
      'Pisá la banda en el centro y agarrá los extremos a la altura de los hombros.',
      'Palmas hacia adelante, codos doblados a 90°.',
      'Empujá los brazos hacia arriba sin bloquear codos.',
      'Bajá controladamente hasta la posición inicial.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'No arquees la espalda: contraé el core.',
      'Rango completo > peso alto.',
      'Si los hombros molestan, reducí el rango.',
    ],
    alternatives: ['Press de hombro con mancuernas', 'Elevaciones laterales'],
  ),
  Exercise(
    id: 'bisagra-banda',
    name: 'Bisagra con banda (hip hinge)',
    equipment: Equipment.band,
    muscles: [MuscleGroup.glutes, MuscleGroup.back, MuscleGroup.legs],
    instructions: [
      'Pisá la banda y agarrá los extremos frente a las caderas.',
      'Rodillas levemente dobladas, empujá la cadera hacia atrás.',
      'El torso baja casi paralelo al piso manteniendo la espalda recta.',
      'Exhalá y apretá glúteos para volver a parado.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'La espalda SIEMPRE recta: si se redondea, bajá el rango.',
      'Sentís el estiramiento en isquiotibiales: es correcto.',
      'El movimiento nace de la cadera, no de la espalda.',
    ],
    alternatives: ['Peso muerto rumano con mancuernas', 'Puente de glúteo'],
  ),
  Exercise(
    id: 'abduccion-banda',
    name: 'Abducción de cadera con banda',
    equipment: Equipment.band,
    muscles: [MuscleGroup.glutes, MuscleGroup.legs],
    instructions: [
      'Colocá la banda sobre los tobillos o por encima de las rodillas.',
      'Semiflexioná rodillas y llevá una pierna hacia el lado.',
      'El movimiento nace de la cadera, el torso se mantiene quieto.',
      'Volvé lentamente sin que la banda tire la pierna.',
    ],
    breathing: 'Exhalá al abrir, inspirá al cerrar.',
    tips: [
      'No te inclines hacia el lado contrario.',
      'Pies paralelos, sin girar los tobillos.',
      'Menos rango con tensión constante > más rango con rebote.',
    ],
    alternatives: ['Sentadilla lateral (curtsy lunge)', 'Clamshell (almeja)'],
  ),

  // ── Mancuernas ─────────────────────────────────────────────────
  Exercise(
    id: 'remo-mancuerna',
    name: 'Remo a una mano con mancuerna',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.back, MuscleGroup.arms],
    instructions: [
      'Apoyá una mano y una rodilla en un banco o silla.',
      'Espalda recta, brazo colgando con la mancuerna.',
      'Llevá la mancuerna hacia la cadera manteniendo el codo pegado.',
      'Bajá controladamente hasta estirar el brazo.',
    ],
    breathing: 'Exhalá al tirar, inspirá al bajar.',
    tips: [
      'No gires el torso: el movimiento es solo del brazo.',
      'Codo pegado al cuerpo, no hacia afuera.',
      'Apretá la espalda media segundo arriba.',
    ],
    alternatives: ['Remo con banda', 'Remo en polea baja'],
  ),
  Exercise(
    id: 'press-mancuernas',
    name: 'Press de hombro con mancuernas',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.shoulders, MuscleGroup.arms],
    instructions: [
      'Sentate o parate con mancuernas a la altura de los hombros.',
      'Palmas hacia adelante, codos a 90°.',
      'Empujá hacia arriba hasta casi extender los codos.',
      'Bajá controladamente hasta la posición inicial.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'No bloquees los codos arriba: mantené tensión.',
      'Core contraído para no arquear la espalda.',
      'Si molestia en hombro, probá press en banco inclinado.',
    ],
    alternatives: ['Press de hombro con banda', 'Elevaciones frontales'],
  ),
  Exercise(
    id: 'sentadilla-mancuerna',
    name: 'Sentadilla goblet con mancuerna',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes, MuscleGroup.core],
    instructions: [
      'Sostené una mancuerna pegada al pecho con ambas manos.',
      'Pies al ancho de hombros, puntas levemente afuera.',
      'Bajá la cadera hacia atrás y abajo manteniendo el torso erguido.',
      'Empujá el piso con los talones para subir.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'El peso pegado al pecho ayuda a mantener la espalda recta.',
      'Bajá hasta donde la movilidad lo permita sin redondear.',
      'Codos dentro de las rodillas al bajar.',
    ],
    alternatives: ['Sentadilla a silla', 'Sentadilla isométrica contra pared'],
  ),
  Exercise(
    id: 'peso-muerto-rumano',
    name: 'Peso muerto rumano con mancuernas',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.glutes, MuscleGroup.back, MuscleGroup.legs],
    instructions: [
      'Parate con mancuernas frente a los muslos, hombros atrás.',
      'Rodillas levemente dobladas, empujá la cadera hacia atrás.',
      'Bajá las mancuernas pegadas a las piernas hasta media espinilla.',
      'Exhalá y apretá glúteos para volver a parado.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'La espalda SIEMPRE neutra: si se redondea, subí el peso o el rango.',
      'Sentís estiramiento en isquiotibiales: es correcto.',
      'Las mancuernas rozan las piernas durante todo el recorrido.',
    ],
    alternatives: ['Bisagra con banda (hip hinge)', 'Puente de glúteo'],
  ),
  Exercise(
    id: 'curl-biceps',
    name: 'Curl de bíceps',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.arms],
    instructions: [
      'Parate con mancuernas a los lados, palmas hacia adelante.',
      'Codos pegados al torso, subí las mancuernas hacia los hombros.',
      'Apretá el bíceps arriba un segundo.',
      'Bajá en 3 segundos hasta estirar completamente.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'No balancees el torso para subir el peso.',
      'Codos quietos: solo mueven el antebrazo.',
      'La bajada lenta construye más que la subida rápida.',
    ],
    alternatives: ['Curl martillo', 'Face pull con banda'],
  ),
  Exercise(
    id: 'extensores-triceps',
    name: 'Extensión de tríceps sobre la cabeza',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.arms],
    instructions: [
      'Sostené una mancuerna con ambas manos detrás de la cabeza.',
      'Codos apuntando hacia arriba, pegados a la cabeza.',
      'Extendé los codos elevando la mancuerna.',
      'Bajá controladamente detrás de la cabeza.',
    ],
    breathing: 'Exhalá al extender, inspirá al bajar.',
    tips: [
      'Codos quietos, no los abras hacia los lados.',
      'Rango completo > peso alto.',
      'Si molestia en codo, reducí el peso.',
    ],
    alternatives: ['Press francés con mancuernas', 'Fondos en silla'],
  ),
  Exercise(
    id: 'elevaciones-laterales',
    name: 'Elevaciones laterales',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.shoulders],
    instructions: [
      'Parate con mancuernas a los lados, codos levemente doblados.',
      'Elevá los brazos hacia los lados hasta la altura del hombro.',
      'Pausá un segundo arriba, bajá en 3 segundos.',
      'No subir por encima del hombro.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'Imaginá que servís agua de jarros laterales.',
      'Menos peso, más control: 2–4 kg es suficiente.',
      'Si balanceás el torso, el peso es muy alto.',
    ],
    alternatives: ['Elevaciones frontales', 'Press de hombro con mancuernas'],
  ),

  // ── Gimnasio ───────────────────────────────────────────────────
  Exercise(
    id: 'remo-polea',
    name: 'Remo en polea baja',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.back, MuscleGroup.arms],
    instructions: [
      'Sentate frente a la polea baja, pies en la plataforma, rodillas dobladas.',
      'Agarrá el asa con ambos brazos estirados, torso erguido.',
      'Llevá el asa hacia el abdomen apretando omóplatos.',
      'Volvé extendiendo los brazos sin dejar que el peso tire.',
    ],
    breathing: 'Exhalá al tirar, inspirá al volver.',
    tips: [
      'Pecho abierto, hombros atrás durante todo el movimiento.',
      'No balancees el torso: el movimiento es de brazos y espalda.',
      'Pausa de 1 segundo con los omóplatos juntos.',
    ],
    alternatives: ['Remo a una mano con mancuerna', 'Remo con banda'],
  ),
  Exercise(
    id: 'prensa-piernas',
    name: 'Prensa de piernas',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes],
    instructions: [
      'Sentate en la prensa con la espalda y cabeza apoyadas.',
      'Pies al ancho de hombros en la plataforma.',
      'Bajá la plataforma doblando rodillas hasta 90°.',
      'Empujá con los talones sin bloquear rodillas arriba.',
    ],
    breathing: 'Inspirá al bajar, exhalá al empujar.',
    tips: [
      'Rodillas en línea con los pies, nunca hacia adentro.',
      'No despegues la cadera del asiento al bajar mucho.',
      'Rango completo con peso moderado > medio rango con peso alto.',
    ],
    alternatives: ['Sentadilla goblet con mancuerna', 'Sentadilla a silla'],
  ),
  Exercise(
    id: 'jalon-polea',
    name: 'Jalón al pecho en polea',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.back, MuscleGroup.arms],
    instructions: [
      'Sentate bajo la polea alta, muslos bajo los soportes.',
      'Agarrá la barra más ancho que los hombros, palmas adelante.',
      'Llevá la barra hacia el pecho upper, codos hacia abajo.',
      'Volvé extendiendo los brazos controladamente.',
    ],
    breathing: 'Exhalá al tirar, inspirá al subir la barra.',
    tips: [
      'No lleves la barra detrás de la cabeza: riesgo de hombro.',
      'Pecho arriba, no te reclines demasiado.',
      'Pensá en "llevar los codos al bolsillo", no en tirar con las manos.',
    ],
    alternatives: ['Remo en polea baja', 'Remo a una mano con mancuerna'],
  ),
  Exercise(
    id: 'press-banca',
    name: 'Press de banca con mancuernas',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.chest, MuscleGroup.arms, MuscleGroup.shoulders],
    instructions: [
      'Acostate en un banco con mancuernas sobre el pecho, palmas adelante.',
      'Bajá los codos hasta que el torso esté a 45° respecto de los brazos.',
      'Exhalá y empujá hacia arriba hasta casi extender codos.',
      'Bajá en 3 segundos hasta el pecho.',
    ],
    breathing: 'Inspirá al bajar, exhalá al empujar.',
    tips: [
      'Usá un spotter o mancuernas con tope de seguridad.',
      'Muñecas rectas, peso sobre la base de la palma.',
      'No toques el pecho con las mancuernas: mantené tensión.',
    ],
    alternatives: ['Flexión con rodillas apoyadas', 'Press de hombro con mancuernas'],
  ),
  Exercise(
    id: 'curl-femoral',
    name: 'Curl femoral en máquina',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.legs],
    instructions: [
      'Acostate boca abajo en la máquina con los tobillos bajo el rodillo.',
      'Rodillas levemente dobladas, apuntando al piso.',
      'Doblá las rodillas llevando el peso hacia los glúteos.',
      'Bajá en 3 segundos sin dejar caer el peso.',
    ],
    breathing: 'Exhalá al flexionar, inspirá al extender.',
    tips: [
      'Cadera pegada al banco, no se eleve.',
      'Movimiento controlado, sin impulsos.',
      'Si molesta la rodilla, reducí el rango.',
    ],
    alternatives: ['Peso muerto rumano con mancuernas', 'Bisagra con banda (hip hinge)'],
  ),
  Exercise(
    id: 'dead-bug',
    name: 'Dead bug (insecto muerto)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Acostate boca arriba, brazos y rodillas apuntando al techo (90°).',
      'Exhalá y bajá el brazo derecho y la pierna izquierda hasta casi el piso.',
      'La zona lumbar se mantiene pegada al piso durante todo el movimiento.',
      'Volvé a la posición inicial y cambiá de lado.',
    ],
    breathing: 'Exhalá al extender, inspirá al volver.',
    tips: [
      'Si la lumbar se despega, reducí el rango.',
      'Movimiento lento: 3 segundos por lado.',
      'Contrá el abdomen como si fueras a recibir un golpe suave.',
    ],
    alternatives: ['Bird dog', 'Plancha frontal'],
  ),
  Exercise(
    id: 'sentadilla-isometrica',
    name: 'Sentadilla isométrica contra pared',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes, MuscleGroup.core],
    instructions: [
      'Apoyá la espalda plana contra una pared.',
      'Deslizá hacia abajo hasta que las rodillas flexionen ~90°.',
      'Muslos paralelos al piso, rodillas sobre tobillos.',
      'Mantené la posición respirando con normalidad.',
    ],
    breathing: 'Respirá constante; no aguantes el aire.',
    tips: [
      'Empezá con 20 segundos y sumá 5–10s por semana.',
      'Si arden los muslos, está funcionando.',
      'Bajá lento al soltar la posición.',
    ],
    alternatives: ['Sentadilla a silla', 'Sentadilla goblet con mancuerna'],
  ),
  Exercise(
    id: 'flexion-rodillas',
    name: 'Flexión con rodillas apoyadas',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.chest, MuscleGroup.arms, MuscleGroup.core],
    instructions: [
      'Colocá una alfombra y apoya las rodillas.',
      'Manos un poco más anchas que los hombros.',
      'Bajá el pecho hacia el piso doblando codos a 45°.',
      'Empujá el piso para subir manteniendo el cuerpo en línea.',
    ],
    breathing: 'Inspirá al bajar, exhalá al empujar.',
    tips: [
      'Glúteos y abdomen contraídos: no dejes caer la cadera.',
      'Codo detrás de la línea del torso al bajar.',
      'Cuando domines 3×12, pasá a flexión completa.',
    ],
    alternatives: ['Flexión contra pared', 'Press de banca con mancuernas'],
  ),
  Exercise(
    id: 'face-pull',
    name: 'Face pull con banda',
    equipment: Equipment.band,
    muscles: [MuscleGroup.shoulders, MuscleGroup.back],
    instructions: [
      'Fijá la banda a la altura de la cara frente a vos.',
      'Agarrá los extremos cerca de la cara, codos alto.',
      ' jalá hacia el centro de la frente abriendo los codos.',
      'Volvé lentamente hasta la posición inicial.',
    ],
    breathing: 'Exhalá al tirar, inspirá al volver.',
    tips: [
      'Codos más altos que las manos durante todo el recorrido.',
      'Omóplatos juntos al final del tirón.',
      'Poco peso/tensión: es un ejercicio de postura, no de fuerza bruta.',
    ],
    alternatives: ['Remo con banda', 'Elevaciones laterales'],
  ),
  Exercise(
    id: 'curl-martillo',
    name: 'Curl martillo',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.arms],
    instructions: [
      'Parate con mancuernas a los lados, palmas hacia adentro (neutras).',
      'Subí las mancuernas hacia los hombros sin girar las muñecas.',
      'Apretá el bíceps y el braquial arriba.',
      'Bajá en 3 segundos.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'Las muñecas quedan "de apretón de manos" todo el recorrido.',
      'Trabaja braquial y braquiorradial: el brazo se ve más grueso.',
      'Codos pegados al torso.',
    ],
    alternatives: ['Curl de bíceps', 'Face pull con banda'],
  ),
  Exercise(
    id: 'press-frances',
    name: 'Press francés con mancuernas',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.arms],
    instructions: [
      'Tumbate en un banco o usá una silla; subí los brazos hacia el techo.',
      'Bajá una mancuerna detrás de la cabeza doblando solo los codos.',
      'Exhalá y extendé los codos volviendo arriba.',
      'Controlá la bajada: 3 segundos.',
    ],
    breathing: 'Inspirá al bajar, exhalá al extender.',
    tips: [
      'Codos quietos apuntando al techo, no hacia los lados.',
      'Si molesta el codo, usá agarre neutro o cambiá de ejercicio.',
      'Menos peso y más rango siempre.',
    ],
    alternatives: ['Extensión de tríceps sobre la cabeza', 'Fondos en silla'],
  ),
  Exercise(
    id: 'fondos-silla',
    name: 'Fondos en silla',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.arms, MuscleGroup.chest],
    instructions: [
      'Apoyá las manos al borde de una silla firme, detrás de la cadera.',
      'Estirá las piernas adelante o doblalas rodillas a 90°.',
      'Bajá la cadera cerca del piso doblando codos hacia atrás.',
      'Exhalá y empujá para volver a la posición alta.',
    ],
    breathing: 'Inspirá al bajar, exhalá al empujar.',
    tips: [
      'Hombros lejos de las orejas, pecho abierto.',
      'Codos hacia atrás, nunca hacia los lados.',
      'Silla contra la pared para que no resbale.',
    ],
    alternatives: ['Flexión contra pared', 'Press francés con mancuernas'],
  ),
  Exercise(
    id: 'elevaciones-frontales',
    name: 'Elevaciones frontales',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.shoulders],
    instructions: [
      'Parate con mancuernas delante de los muslos, palmas hacia vos.',
      'Subí un brazo (o los dos) hacia adelante hasta la altura del hombro.',
      'Bajá en 3 segundos controladamente.',
      'Alterná o ambos brazos según preferencia.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'No balancees el torso: si lo hacés, el peso es alto.',
      'Rango hasta la altura del hombro, no más arriba.',
      'Poco peso: 2–5 kg alcanza.',
    ],
    alternatives: ['Elevaciones laterales', 'Press de hombro con mancuernas'],
  ),
  Exercise(
    id: 'plancha-dinamica',
    name: 'Plancha dinámica (toques de hombro)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.shoulders],
    instructions: [
      'Posición de plancha alta sobre las manos.',
      'Levantá una mano y tocá el hombro contrario.',
      'Cadera lo más quieta posible: el giro es mínimo.',
      'Alterná lados con control.',
    ],
    breathing: 'Respirá constante y corto.',
    tips: [
      'Pies más anchos = más estable.',
      'Si la cadera gira mucho, hacelo contra la pared.',
      'Calidad > velocidad.',
    ],
    alternatives: ['Plancha frontal', 'Bird dog'],
  ),
  Exercise(
    id: 'sentadilla-lateral',
    name: 'Sentadilla lateral (curtsy lunge)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes],
    instructions: [
      'Parate con los pies al ancho de caderas.',
      'Cruzá una pierna por detrás de la otra y flexioná la rodilla delantera.',
      'La pierna cruzada baja hacia el piso por detrás.',
      'Volvé empujando con el talón de la pierna delantera.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'Movimiento controlado, sin rebotes.',
      'Profundidad según movilidad: sin dolor de rodilla.',
      'Apoyá una mano en la pared si necesitás equilibrio.',
    ],
    alternatives: ['Abducción de cadera con banda', 'Puente de glúteo'],
  ),
  Exercise(
    id: 'clamshell',
    name: 'Clamshell (almeja)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.glutes],
    instructions: [
      'Acostate de costado, rodillas dobladas a 45°, pies juntos.',
      'Sin mover la pelvis, abrí la rodilla de arriba hacia el lado.',
      'Pausá arriba apretando el glúteo.',
      'Cerrá lentamente sin dejar caer la rodilla.',
    ],
    breathing: 'Exhalá al abrir, inspirá al cerrar.',
    tips: [
      'La pelvis no gira: el movimiento es solo de la cadera.',
      'Podés poner una banda sobre las rodillas para más tensión.',
      '2–3 series de 12–15 repeticiones por lado.',
    ],
    alternatives: ['Abducción de cadera con banda', 'Puente de glúteo'],
  ),
  Exercise(
    id: 'puente-banda',
    name: 'Puente de glúteo con banda',
    equipment: Equipment.band,
    muscles: [MuscleGroup.glutes, MuscleGroup.legs],
    instructions: [
      'Colocá una banda sobre las rodillas, parcialmente abierta.',
      'Acostate boca arriba, rodillas dobladas, pies apoyados.',
      'Exhalá y elevá la cadera abriendo las rodillas contra la banda.',
      'Apretá glúteos 2 segundos arriba y bajá controlado.',
    ],
    breathing: 'Exhalá al subir, inspirá al bajar.',
    tips: [
      'Las rodillas se abren pero los pies siguen paralelos.',
      'No dejes que las rodillas caigan hacia adentro.',
      'Subí la tensión con banda más gruesa o ankles más lejos.',
    ],
    alternatives: ['Puente de glúteo', 'Abducción de cadera con banda'],
  ),
  Exercise(
    id: 'zancata-asistida',
    name: 'Zancata asistida con pared',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes],
    instructions: [
      'Parate frente a una pared y agarrate con una mano.',
      'Da un paso atrás con la otra pierna y bajá la rodilla trasera.',
      'La rodilla delantera queda sobre el tobillo.',
      'Usá la pared para equilibrarte y volvé a subir.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'La pared quita carga del equilibrio, no del trabajo de piernas.',
      'Rango parcial está bien al principio.',
      'Alterná la pierna delantera en cada repetición.',
    ],
    alternatives: ['Zancata estática (split squat)', 'Sentadilla a silla'],
  ),
  Exercise(
    id: 'plancha-inclinada',
    name: 'Plancha inclinada',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.shoulders],
    instructions: [
      'Apoyá los antebrazos en un banco, silla o mesa firme.',
      'Los talones quedan en el piso, cuerpo en línea recta.',
      'Contrá abdomen y glúteos.',
      'Mantené la posición respirando normal.',
    ],
    breathing: 'Respirá constante.',
    tips: [
      'Cuanto más alta la superficie, más fácil.',
      'Ideal para construir hacia la plancha en el piso.',
      'Mismo criterio: calidad sobre duración.',
    ],
    alternatives: ['Plancha frontal', 'Plancha con rodillas'],
  ),
  Exercise(
    id: 'plancha-rodillas',
    name: 'Plancha con rodillas',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Apoyá antebrazos y rodillas en el piso (alfombra).',
      'Codos debajo de hombros, cuerpo de cabeza a rodillas en línea.',
      'Contrá abdomen sin dejar caer la cadera.',
      'Mantené respirando con normalidad.',
    ],
    breathing: 'Respirá corto y constante.',
    tips: [
      'Primera escala de la plancha: dominá 30–45 segundos.',
      'La columna no debe arquear ni redondear.',
      'Cuando sea fácil, pasá a plancha con rodillas estiradas atrás.',
    ],
    alternatives: ['Plancha inclinada', 'Bird dog'],
  ),
  Exercise(
    id: 'plancha-lateral-rodillas',
    name: 'Plancha lateral con rodillas',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Acostate de costado, rodillas dobladas a 90°.',
      'Antebrazo debajo del hombro, cuerpo de cabeza a rodillas en línea.',
      'Elevá la cadera y mantené el hombro arriba.',
      'Empezá con 10–15 segundos por lado.',
    ],
    breathing: 'Respirá constante.',
    tips: [
      'Versión inicial de la plancha lateral.',
      'Si la cadera cae, pará y volvé a empezar.',
      'Progresá a rodillas estiradas cuando domines 30s.',
    ],
    alternatives: ['Plancha lateral', 'Plancha frontal'],
  ),
  Exercise(
    id: 'extension-banco-romano',
    name: 'Extensión lumbar en banco romano',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.back, MuscleGroup.glutes],
    instructions: [
      'Ajustá el banco para que la cadera quede cerca del borde.',
      'Cruzá los brazos o sostén peso en el pecho.',
      'Bajá el torso doblando la cadera con espalda recta.',
      'Subí hasta la línea del cuerpo, sin hiperextender.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'El movimiento es de cadera: la espalda no se redondea.',
      'Parada arriba = glúteos y lumbares Working, no espalda alta.',
      'Si no hay banco, usá superman.',
    ],
    alternatives: ['Superman lumbar', 'Bird dog'],
  ),
  Exercise(
    id: 'zancata-bulgara',
    name: 'Sentadilla búlgara',
    equipment: Equipment.dumbbell,
    muscles: [MuscleGroup.legs, MuscleGroup.glutes, MuscleGroup.core],
    instructions: [
      'Parate frente a un banco, pie trasero arriba sobre el banco.',
      'Bajá la rodilla delantera flexionando la cadera y la rodilla.',
      'El torso levemente adelante, rodilla delantera sobre el tobillo.',
      'Subí empujando con el talón de la pierna delantera.',
    ],
    breathing: 'Inspirá al bajar, exhalá al subir.',
    tips: [
      'Ejercicio avanzado: dominá la zancata estática primero.',
      'Empezá sin peso hasta dominar el equilibrio.',
      'Mancuernas a los lados o goblet según nivel.',
    ],
    alternatives: ['Zancata estática (split squat)', 'Peso muerto rumano con mancuernas'],
  ),
  Exercise(
    id: 'press-inclinado',
    name: 'Press de banca inclinado',
    equipment: Equipment.gym,
    muscles: [MuscleGroup.chest, MuscleGroup.shoulders],
    instructions: [
      'Banco a 30–45° con mancuernas sobre el pecho superior.',
      'Bajá controlado hacia la clavícula, codos a 45°.',
      'Exhalá y empujá hacia arriba y levemente adelante.',
      'Bajá en 3 segundos.',
    ],
    breathing: 'Inspirá al bajar, exhalá al empujar.',
    tips: [
      'Enfatiza la parte superior del pecho y hombros.',
      'Si molesta el hombro, reducí la inclinación.',
      'Muñecas rectas sobre los codos.',
    ],
    alternatives: ['Press de banca con mancuernas', 'Flexión con rodillas apoyadas'],
  ),

  // ── Movilidad y calentamiento ──────────────────────────────────
  Exercise(
    id: 'gato-camello',
    name: 'Gato-camello',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.back, MuscleGroup.core],
    instructions: [
      'Apoyá manos debajo de hombros y rodillas debajo de caderas.',
      'Exhalá y redondeá la espalda hacia arriba como un gato enojado.',
      'Inspirá y hundí la espalda hacia abajo elevando la cabeza.',
      'Alterná lentamente, moviendo vértebra por vértebra.',
    ],
    breathing: 'Exhalá al redondear, inspirá al hundir.',
    tips: [
      'Movimiento lento y consciente, no impulsivo.',
      'Sentí cómo se mueve columna por columna.',
      'Ideal para calentamiento lumbar o解放 tensión.',
    ],
    alternatives: ['Rotación torácica', "Child's pose (postura del niño)"],
  ),
  Exercise(
    id: 'rotacion-toracica',
    name: 'Rotación torácica',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.back, MuscleGroup.core],
    instructions: [
      'Parate o en cuadrupedia con manos bajo hombros.',
      'Una mano detrás de la cabeza o cruzada sobre el pecho.',
      'Girá el torso hacia el lado de la mano, siguiendo con la mirada.',
      'Volvé al centro y cambiá de lado.',
    ],
    breathing: 'Inspirá al abrir, exhalá al cerrar.',
    tips: [
      'Las caderas se mantienen quietas: el giro es de espalda media.',
      'Rango según movilidad, sin forzar.',
      'Movimiento controlado, respirá fluido.',
    ],
    alternatives: ['Gato-camello', 'Windmill (molino de viento)'],
  ),
  Exercise(
    id: 'child-pose',
    name: "Child's pose (postura del niño)",
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.back, MuscleGroup.shoulders],
    instructions: [
      'Arrodillate y sentá los glúteos sobre los talones.',
      'Estirá los brazos hacia adelante, frente pegada al piso.',
      'La frente se apoya suavemente en el suelo o alfombra.',
      'Respirá expandiendo la espalda baja.',
    ],
    breathing: 'Respirá profundo hacia la espalda, expandiendo los costados.',
    tips: [
      'Posición de descanso y estiramiento suave.',
      'Si los rodillas molestan, poné una almohada entre glúteos y talones.',
      'Mantené 30s–2min o más según comodidad.',
    ],
    alternatives: ['Rotación torácica', 'Gato-camello'],
  ),
  Exercise(
    id: 'estiramiento-isquios',
    name: 'Estiramiento de isquiotibiales',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs],
    instructions: [
      'Sentate con una pierna estirada y la otra doblada.',
      'Alcanzá el pie de la pierna estirada con la mano del mismo lado.',
      'Espalda recta, incliná el torso desde la cadera hacia la pierna.',
      'Mantené 20–30 segundos y cambiá de pierna.',
    ],
    breathing: 'Respirá constante, exhalá para profundizar suavemente.',
    tips: [
      'No reboten: estiramiento sostenido.',
      'Sentí el estiramiento en la parte posterior del muslo, no en la lumbar.',
      'Espalda larga, pecho hacia arriba.',
    ],
    alternatives: ['Windmill (molino de viento)', 'Rotación torácica'],
  ),
  Exercise(
    id: 'windmill',
    name: 'Windmill (molino de viento)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.back, MuscleGroup.legs],
    instructions: [
      'Parate con pies separados al ancho de caderas, brazos a los lados.',
      'Incliná el torso hacia un lado, brazo opuesto estirado hacia el pie.',
      'El otro brazo apunta hacia el cielo,following la mirada.',
      'Volvé al centro y cambiá de lado.',
    ],
    breathing: 'Inspirá al subir, exhalá al bajar.',
    tips: [
      'Rodillas levemente dobladas, no bloqueadas.',
      'Movimiento lento, sentí el estiramiento en isquios y costados.',
      'Si no llegás al pie, estirá hacia la rodilla.',
    ],
    alternatives: ['Rotación torácica', 'Estiramiento de isquiotibiales'],
  ),

  // ── Cardio sin equipamiento ────────────────────────────────────
  Exercise(
    id: 'jumping-jacks',
    name: 'Jumping jacks (saltos de tijera)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.fullBody, MuscleGroup.legs],
    instructions: [
      'Parate con pies juntos, brazos a los lados.',
      'Saltá abriendo piernas hacia afuera y subiendo los brazos sobre la cabeza.',
      'Saltá de nuevo cerrando piernas y bajando los brazos.',
      'Mantené ritmo constante y respiración fluida.',
    ],
    breathing: 'Ritmo constante: un ciclo respiratorio por 2–4 repeticiones.',
    tips: [
      'Alternativa de bajo impacto: paso lateral con brazos arriba.',
      'Aterrizá con rodillas levemente dobladas, no rígidas.',
      'Ideal para calentamiento cardiovascular.',
    ],
    alternatives: ['Burpee sin salto', 'High knees (rodillas arriba)'],
  ),
  Exercise(
    id: 'burpee-sin-salto',
    name: 'Burpee sin salto',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.fullBody, MuscleGroup.core],
    instructions: [
      'De parado, bajá a sentadilla y apoyá manos en el piso.',
      'Llevá los pies hacia atrás a posición de plancha.',
      'Hacé una flexión (opcional) y volvés los pies hacia las manos.',
      'Parate sin saltar, brazos arriba, y bajá los brazos.',
    ],
    breathing: 'Exhalá al bajar, inspirá al subir.',
    tips: [
      'Versión de bajo impacto: omití el salto final.',
      'Ritmo controlado > velocidad.',
      'Modificá profundidad de la flexión según nivel.',
    ],
    alternatives: ['Mountain climbers (escaladores)', 'High knees (rodillas arriba)'],
  ),
  Exercise(
    id: 'mountain-climbers',
    name: 'Mountain climbers (escaladores)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.fullBody],
    instructions: [
      'Posición de plancha alta sobre las manos.',
      'Llevá una rodilla hacia el pecho, volvé y cambiá de pierna.',
      'Alterná rápidamente como si correrás hacia el frente.',
      'Cadera baja, core activo.',
    ],
    breathing: 'Respiración rápida y rítmica.',
    tips: [
      'Hombros sobre codos, core contraído.',
      'Si la cadera sube, bajá el ritmo.',
      'Alternativa: rodillas más lentas, una por vez.',
    ],
    alternatives: ['Plancha con toques de hombro', 'Burpee sin salto'],
  ),
  Exercise(
    id: 'high-knees',
    name: 'High knees (rodillas arriba)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.legs, MuscleGroup.core],
    instructions: [
      'Parate con pies al ancho de caderas.',
      'Corré en el lugar elevando las rodillas a la altura de la cadera.',
      'Brazos se mueven en oposición (como al correr).',
      'Mantené ritmo constante.',
    ],
    breathing: 'Respiración rítmica, coordiná con los pasos.',
    tips: [
      'Aterrizá con antepié, no con talón.',
      'Torso erguido, core activo.',
      'Intensidad: subí rodillas más alto o más rápido.',
    ],
    alternatives: ['Jumping jacks (saltos de tijera)', 'High knees (rodillas arriba)'],
  ),
  Exercise(
    id: 'plancha-toques-hombro',
    name: 'Plancha con toques de hombro',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.shoulders],
    instructions: [
      'Posición de plancha alta sobre las manos.',
      'Levantá una mano y tocá el hombro contrario.',
      'Cadera lo más quieta posible: el giro es mínimo.',
      'Alterná lados con control.',
    ],
    breathing: 'Respirá constante y corto.',
    tips: [
      'Pies más anchos = más estable.',
      'Si la cadera gira mucho, hacelo contra la pared.',
      'Calidad > velocidad.',
    ],
    alternatives: ['Plancha frontal', 'Bird dog'],
  ),

  // ── Core avanzado ──────────────────────────────────────────────
  Exercise(
    id: 'hollow-hold',
    name: 'Hollow hold (barco)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Acostate boca arriba, piernas estiradas, brazos hacia atrás.',
      'Exhalá y elevá hombros y piernas del piso formando "barco".',
      'Zona lumbar pegada al suelo: es crucial.',
      'Mantené la posición respirando con normalidad.',
    ],
    breathing: 'Respirá corto y constante durante la held.',
    tips: [
      'Si la lumbar se despega, bajá las piernas o doblá rodillas.',
      'Empezá con 10–20 segundos y progresá.',
      'Qualidad > cantidad: mejor 20s perfectos que 60s con espalda arqueada.',
    ],
    alternatives: ['Dead bug (insecto muerto)', 'Plancha frontal'],
  ),
  Exercise(
    id: 'russian-twist',
    name: 'Russian twist (ruso)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Sentate con rodillas dobladas, talones en el piso o elevados.',
      'Incliná el torso hacia atrás 45° manteniendo espalda recta.',
      'Girá el torso de un lado al otro, llevando las manos hacia el piso.',
      'Alterná lados con control.',
    ],
    breathing: 'Exhalá al girar a un lado, inspirá al volver al centro.',
    tips: [
      'Versión fácil: talones en el piso.',
      'Versión difícil: talones elevados o agregá peso.',
      'El movimiento es de torso, no solo de brazos.',
    ],
    alternatives: ['Bicicleta (abdominal bicicleta)', 'Plancha lateral con rotación'],
  ),
  Exercise(
    id: 'bicicleta',
    name: 'Bicicleta (abdominal bicicleta)',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core],
    instructions: [
      'Acostate boca arriba, manos detrás de la cabeza.',
      'Elevá hombros del piso y llevá codo derecho hacia rodilla izquierda.',
      'Estirá la pierna izquierda mientras girás el torso.',
      'Alterná lados como pedalearás.',
    ],
    breathing: 'Exhalá al girar, inspirá al volver.',
    tips: [
      'Movimiento lento y controlado, no rápido.',
      'Codo se acerca a la rodilla, no al contrário.',
      'Zona lumbar siempre pegada al piso.',
    ],
    alternatives: ['Hollow hold (barco)', 'Plancha frontal'],
  ),
  Exercise(
    id: 'plancha-lateral-rotacion',
    name: 'Plancha lateral con rotación',
    equipment: Equipment.bodyweight,
    muscles: [MuscleGroup.core, MuscleGroup.shoulders],
    instructions: [
      'Posición de plancha lateral sobre antebrazo.',
      'Llevá el brazo superior hacia el techo abriendo el torso.',
      'Girá hacia atrás pasando por debajo del brazo superior.',
      'Volvé a la posición inicial y cambiá de lado.',
    ],
    breathing: 'Inspirá al abrir, exhalá al rotar.',
    tips: [
      'Cadera se mantiene elevada todo el movimiento.',
      'Versión fácil: solo levantá el brazo sin rotar.',
      'Rango según movilidad de hombro.',
    ],
    alternatives: ['Plancha lateral', 'Russian twist (ruso)'],
  ),
];

/// Busca ejercicios por nombre o músculo.
List<Exercise> searchExercises(String query) {
  if (query.trim().isEmpty) return exerciseCatalog;
  final q = query.toLowerCase().trim();
  return exerciseCatalog.where((e) {
    return e.name.toLowerCase().contains(q) ||
        e.muscleLabels.toLowerCase().contains(q) ||
        e.equipment.label.toLowerCase().contains(q);
  }).toList();
}

/// Filtra ejercicios por equipamiento.
List<Exercise> filterByEquipment(Equipment equipment) =>
    exerciseCatalog.where((e) => e.equipment == equipment).toList();

/// Filtra ejercicios por grupo muscular.
List<Exercise> filterByMuscle(MuscleGroup muscle) =>
    exerciseCatalog.where((e) => e.muscles.contains(muscle)).toList();

/// Obtiene un ejercicio por ID.
Exercise? exerciseById(String id) {
  try {
    return exerciseCatalog.firstWhere((e) => e.id == id);
  } catch (_) {
    return null;
  }
}

/// Obtiene alternativas para un ejercicio por ID.
List<Exercise> alternativesFor(String id) {
  final exercise = exerciseById(id);
  if (exercise == null) return [];
  final result = <Exercise>[];
  for (final name in exercise.alternatives) {
    for (final e in exerciseCatalog) {
      if (e.name == name) {
        result.add(e);
        break;
      }
    }
  }
  return result;
}
