import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/design.dart';
import 'core/ledger.dart';
import 'core/platform.dart';
import 'core/synthetic.dart';
import 'features/dashboard/dashboard.dart';
import 'features/laboratory/laboratory.dart';
import 'features/exports/exports.dart';
import 'features/profile/profile.dart';
import 'features/records/records.dart';
import 'features/training/training.dart';
import 'features/trends/trends.dart';
import 'features/wellness/wellness.dart';
import 'features/nutrition/nutrition.dart';
import 'core/models.dart';
import 'features/records/review_history.dart';

void main() => runApp(const LiberesApp());

class LiberesApp extends StatefulWidget {
  const LiberesApp({super.key, this.initialLedger});
  final Ledger? initialLedger;

  @override
  State<LiberesApp> createState() => _LiberesAppState();
}

class _LiberesAppState extends State<LiberesApp> with WidgetsBindingObserver {
  late Ledger? _ledger;
  int _session = 0;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ledger = widget.initialLedger ?? (isWebDemo ? demoLedger() : null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        supportsPrivateVault &&
        _ledger?.demo == false) {
      _lock();
    }
  }

  Future<void> _unlock() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ledger = await openPrivateVault();
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) {
        ledger.dispose();
        return;
      }
      setState(() {
        _ledger = ledger;
        _session++;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo desbloquear el almacén. Verificá la autenticación del dispositivo e intentá de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _lock() {
    if (!mounted) return;
    final ledger = _ledger;
    setState(() {
      _ledger = null;
      _session++;
    });
    ledger?.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.initialLedger == null) _ledger?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = _ledger;
    return MaterialApp(
      key: ValueKey(_session),
      debugShowCheckedModeBanner: false,
      title: 'Liberes Health',
      locale: const Locale('es', 'AR'),
      supportedLocales: const [Locale('es', 'AR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: liberesTheme(),
      home: ledger == null
          ? Scaffold(
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 410),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Panel(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Mark(size: 48),
                            ),
                            const SizedBox(height: 18),
                            const PageHeading(
                              'Liberes Health',
                              description: 'Tu registro personal de salud.',
                            ),
                            const SizedBox(height: 20),
                            if (supportsPrivateVault)
                              FilledButton.icon(
                                onPressed: _busy ? null : _unlock,
                                icon: const Icon(Icons.lock_open_rounded),
                                label: Text(
                                  _busy
                                      ? 'Desbloqueando…'
                                      : 'Desbloquear almacén',
                                ),
                              ),
                            if (_error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(color: rust),
                                ),
                              ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                      _ledger = demoLedger();
                                      _session++;
                                    }),
                              child: const Text(
                                'Explorar con datos sintéticos',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : ProviderScope(
              overrides: [ledgerProvider.overrideWithValue(ledger)],
              child: HealthShell(
                lock: !isWebDemo && widget.initialLedger == null ? _lock : null,
              ),
            ),
    );
  }
}

enum Destination {
  dashboard('Resumen', Icons.grid_view_rounded),
  history('Historia clínica', Icons.history_rounded),
  documents('Documentos', Icons.description_outlined),
  laboratory('Laboratorio', Icons.science_outlined),
  medication('Medicación', Icons.medication_outlined),
  weight('Peso', Icons.monitor_weight_outlined),
  training('Entrenamiento', Icons.fitness_center_rounded),
  wellness('Sueño y bienestar', Icons.bedtime_outlined),
  nutrition('Nutrición', Icons.restaurant_outlined),
  trends('Tendencias', Icons.insights_rounded),
  profile('Mi perfil', Icons.person_outline_rounded),
  export('Exportar datos', Icons.ios_share_rounded),
  review('Revisión y papelera', Icons.restore_rounded);

  const Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

class HealthShell extends ConsumerStatefulWidget {
  const HealthShell({super.key, this.lock});
  final VoidCallback? lock;
  @override
  ConsumerState<HealthShell> createState() => _HealthShellState();
}

class _HealthShellState extends ConsumerState<HealthShell> {
  Destination _current = Destination.dashboard;

  void _open(Destination target) => setState(() => _current = target);

  @override
  Widget build(BuildContext context) {
    final ledger = ref.watch(ledgerProvider);
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final page = switch (_current) {
          Destination.dashboard => Dashboard(
            ledger: ledger,
            history: () => _open(Destination.history),
            training: () => _open(Destination.training),
            labs: () => _open(Destination.laboratory),
            trends: () => _open(Destination.trends),
            medications: () => _open(Destination.medication),
            documents: () => _open(Destination.documents),
          ),
          Destination.history => RecordsPage(ledger, Kind.history),
          Destination.documents => DocumentsPage(ledger),
          Destination.laboratory => LaboratoryPage(ledger),
          Destination.medication => RecordsPage(ledger, Kind.medication),
          Destination.weight => RecordsPage(ledger, Kind.weight),
          Destination.training => TrainingPage(ledger),
          Destination.wellness => WellnessPage(ledger),
          Destination.nutrition => NutritionPage(ledger),
          Destination.trends => TrendsPage(ledger),
          Destination.profile => ProfilePage(ledger, lock: widget.lock),
          Destination.export => ExportPage(ledger),
          Destination.review => ReviewHistoryPage(ledger),
        };
        return LayoutBuilder(
          builder: (context, c) {
            final desktop = c.maxWidth >= 960;
            final name = ledger.profile?.text('name') ?? '';
            return Scaffold(
              backgroundColor: canvas,
              body: SafeArea(
                child: Row(
                  children: [
                    if (desktop)
                      SizedBox(
                        width: 224,
                        child: _Sidebar(
                          current: _current,
                          onOpen: _open,
                          name: name,
                          demo: ledger.demo,
                        ),
                      ),
                    Expanded(
                      child: Column(
                        children: [
                          _TopBar(
                            current: _current,
                            desktop: desktop,
                            demo: ledger.demo,
                            profile: () => _open(Destination.profile),
                          ),
                          Expanded(
                            child: Scrollbar(
                              child: SingleChildScrollView(
                                key: ValueKey(_current),
                                primary: true,
                                padding: EdgeInsets.fromLTRB(
                                  desktop ? 30 : 17,
                                  desktop ? 24 : 18,
                                  desktop ? 30 : 17,
                                  35,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1160,
                                    ),
                                    child: page,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: desktop
                  ? null
                  : _MobileNav(current: _current, onOpen: _open),
            );
          },
        );
      },
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({this.small = false});
  final bool small;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Mark(size: small ? 30 : 38),
      SizedBox(width: small ? 7 : 10),
      const Text(
        'Liberes',
        style: TextStyle(
          color: ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -.45,
        ),
      ),
      const SizedBox(width: 4),
      const Text(
        'Health',
        style: TextStyle(
          color: accent,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: -.45,
        ),
      ),
    ],
  );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.current,
    required this.onOpen,
    required this.name,
    required this.demo,
  });
  final Destination current;
  final ValueChanged<Destination> onOpen;
  final String name;
  final bool demo;

  @override
  Widget build(BuildContext context) => Material(
    color: paper,
    shape: const Border(right: BorderSide(color: border)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(19, 18, 15, 18),
          child: FittedBox(fit: BoxFit.scaleDown, child: _Brand()),
        ),
        const Divider(height: 1, color: border),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(13, 15, 13, 10),
            children: [
              const _NavLabel('GENERAL'),
              _button(Destination.dashboard),
              _button(Destination.trends),
              const SizedBox(height: 13),
              const _NavLabel('MI SALUD'),
              for (final item in [
                Destination.history,
                Destination.documents,
                Destination.laboratory,
                Destination.medication,
                Destination.weight,
              ])
                _button(item),
              const SizedBox(height: 13),
              const _NavLabel('ACTIVIDAD'),
              _button(Destination.training),
              _button(Destination.nutrition),
              _button(Destination.wellness),
              _button(Destination.export),
              _button(Destination.review),
            ],
          ),
        ),
        const Divider(height: 1, color: border),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
          child: ListTile(
            onTap: () => onOpen(Destination.profile),
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
            selected: current == Destination.profile,
            selectedTileColor: lilac,
            leading: CircleAvatar(
              backgroundColor: lilac,
              foregroundColor: accent,
              radius: 17,
              child: name.isEmpty
                  ? const Icon(Icons.person_outline_rounded, size: 17)
                  : Text(
                      name.characters.first.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
            ),
            title: Text(
              name.isEmpty ? 'Mi perfil' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            subtitle: Text(
              demo ? 'Perfil de demostración' : 'Perfil personal',
              style: const TextStyle(fontSize: 10, color: muted),
            ),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: muted,
              size: 17,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _button(Destination destination) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: _NavButton(
      destination,
      selected: current == destination,
      onTap: () => onOpen(destination),
    ),
  );
}

class _NavLabel extends StatelessWidget {
  const _NavLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 4, 8, 7),
    child: Text(
      text,
      style: const TextStyle(
        color: muted,
        fontSize: 9.5,
        letterSpacing: 1.15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _NavButton extends StatelessWidget {
  const _NavButton(
    this.destination, {
    required this.selected,
    required this.onTap,
  });
  final Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? lilac : paper,
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
        child: Row(
          children: [
            Icon(destination.icon, color: selected ? accent : muted, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                destination.label,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? accent : ink,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            if (selected) const Icon(Icons.circle, color: accent, size: 5),
          ],
        ),
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.current,
    required this.desktop,
    required this.demo,
    required this.profile,
  });
  final Destination current;
  final bool desktop, demo;
  final VoidCallback profile;

  @override
  Widget build(BuildContext context) => Container(
    height: desktop ? 62 : 54,
    padding: EdgeInsets.symmetric(horizontal: desktop ? 28 : 15),
    decoration: const BoxDecoration(
      color: paper,
      border: Border(bottom: BorderSide(color: border)),
    ),
    child: Row(
      children: [
        if (desktop) ...[
          const Icon(Icons.home_outlined, color: muted, size: 17),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: muted, size: 15),
          const SizedBox(width: 8),
          Text(
            current.label,
            style: const TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
        ] else
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _Brand(small: true),
              ),
            ),
          ),
        Flexible(
          fit: FlexFit.loose,
          child: Pill(
            demo
                ? 'Modo demo'
                : desktop
                ? 'En este dispositivo'
                : 'Local',
            color: demo ? accent : forest,
            background: demo ? lilac : mint,
            icon: demo ? Icons.science_outlined : Icons.lock_outline_rounded,
          ),
        ),
        if (!desktop)
          IconButton(
            onPressed: profile,
            tooltip: 'Mi perfil',
            icon: const Icon(Icons.person_outline_rounded, size: 20),
          ),
      ],
    ),
  );
}

class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.current, required this.onOpen});
  final Destination current;
  final ValueChanged<Destination> onOpen;

  static const primary = [
    Destination.dashboard,
    Destination.history,
    Destination.training,
    Destination.trends,
  ];

  @override
  Widget build(BuildContext context) {
    final index = primary.indexOf(current);
    return NavigationBar(
      height: 65,
      backgroundColor: paper,
      indicatorColor: lilac,
      selectedIndex: index < 0 ? primary.length : index,
      destinations: [
        for (final item in primary)
          NavigationDestination(
            icon: Icon(item.icon),
            label: item == Destination.history
                ? 'Historia'
                : item == Destination.training
                ? 'Entreno'
                : item.label,
          ),
        const NavigationDestination(
          icon: Icon(Icons.more_horiz_rounded),
          label: 'Más',
        ),
      ],
      onDestinationSelected: (index) async {
        if (index < primary.length) {
          onOpen(primary[index]);
          return;
        }
        final result = await showModalBottomSheet<Destination>(
          context: context,
          showDragHandle: true,
          backgroundColor: paper,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final item in Destination.values.where(
                  (d) => !primary.contains(d),
                ))
                  ListTile(
                    leading: Icon(item.icon, color: accent),
                    title: Text(item.label),
                    onTap: () => Navigator.pop(context, item),
                  ),
              ],
            ),
          ),
        );
        if (result != null) onOpen(result);
      },
    );
  }
}
