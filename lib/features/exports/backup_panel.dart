import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import 'backup.dart';
import 'backup_files.dart';

class BackupPanel extends StatefulWidget {
  const BackupPanel(this.ledger, {super.key, this.files});
  final Ledger ledger;
  final BackupFiles? files;

  @override
  State<BackupPanel> createState() => _BackupPanelState();
}

class _BackupPanelState extends State<BackupPanel> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _consent = false;
  bool _busy = false;
  String? _message;
  BackupSnapshot? _preview;
  BackupFiles get _files => widget.files ?? LocalBackupFiles();

  @override
  void dispose() {
    _preview = null;
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final message = await action();
      if (mounted) setState(() => _message = message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _preview = null;
          _message = 'No se pudo completar. Verificá la contraseña, el archivo y que el almacén esté vacío para restaurar.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _run(() async {
    if (!_consent || _password.text != _confirmation.text) {
      return 'Confirmá la misma contraseña y el destino de la copia.';
    }
    final encrypted = await BackupService().encrypt(
      widget.ledger,
      _password.text,
    );
    if (!mounted) return '';
    final saved = await _files.save(encrypted);
    if (mounted && saved) {
      _password.clear();
      _confirmation.clear();
    }
    return saved
        ? 'Copia cifrada guardada. Conservá la contraseña por separado.'
        : 'Guardado cancelado.';
  });

  Future<void> _inspect() => _run(() async {
    setState(() {
      _preview = null;
      _consent = false;
    });
    final bytes = await _files.pick();
    if (bytes == null) return 'Selección cancelada.';
    if (!mounted) return '';
    final snapshot = await BackupService().decrypt(bytes, _password.text);
    if (!mounted) return '';
    setState(() {
      _preview = snapshot;
      _consent = false;
    });
    return 'Copia verificada: ${snapshot.records.length} registros y ${snapshot.documents.length} originales. Revisá antes de restaurar.';
  });

  Future<void> _restore() => _run(() async {
    if (!_consent || _preview == null) return 'Confirmá la restauración.';
    _preview!.restore(widget.ledger);
    _preview = null;
    _password.clear();
    _confirmation.clear();
    _consent = false;
    return 'Restauración completada. Los resultados pendientes siguen pendientes.';
  });

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Copia cifrada y restauración'),
        const SizedBox(height: 8),
        const Text(
          'Incluye todos los registros, originales, evidencia y revisiones. La contraseña es independiente del desbloqueo del dispositivo: si la perdés, no se puede recuperar la copia.',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _password,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          enabled: !_busy,
          decoration: const InputDecoration(
            labelText: 'Contraseña de la copia (mínimo 12 caracteres)',
          ),
          onChanged: (_) => setState(() {
            _preview = null;
            _message = null;
          }),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirmation,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          enabled: !_busy,
          decoration: const InputDecoration(
            labelText: 'Repetí la contraseña para crear una copia',
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _consent,
          title: Text(
            _preview == null
                ? 'Consiento guardar la copia cifrada en el destino que elija. Un proveedor de Archivos puede sincronizarla.'
                : 'Confirmo restaurar esta copia verificada en el almacén vacío.',
          ),
          onChanged: _busy
              ? null
              : (v) => setState(() => _consent = v ?? false),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: !_busy && _consent && _preview == null
                  ? _export
                  : null,
              icon: const Icon(Icons.lock_outline),
              label: const Text('Crear copia cifrada'),
            ),
            OutlinedButton(
              onPressed: !_busy ? _inspect : null,
              child: const Text('Verificar copia para restaurar'),
            ),
            if (_preview != null)
              FilledButton(
                onPressed:
                    !_busy && _consent && widget.ledger.allRecords.isEmpty
                    ? _restore
                    : null,
                child: const Text('Restaurar copia verificada'),
              ),
          ],
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_message!),
          ),
        if (widget.ledger.allRecords.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'La restauración requiere un almacén vacío. Esta pantalla no reemplaza ni combina tus registros actuales.',
              style: TextStyle(color: muted),
            ),
          ),
      ],
    ),
  );
}
