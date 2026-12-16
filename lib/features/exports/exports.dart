import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/design.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../laboratory/fhir_r4.dart';
import 'backup_panel.dart';

class ExportPage extends StatefulWidget {
  const ExportPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  bool _consented = false;
  bool _copied = false;

  Map<String, Object?> get _bundle => buildR4Bundle(
    alias: widget.ledger.profile?.text('name') ?? '',
    records: [
      ...widget.ledger.records(Kind.weight),
      ...widget.ledger.records(Kind.biomarker),
    ],
  );

  Future<void> _copy() async {
    if (!_consented) return;
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(_bundle)),
    );
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final count = (_bundle['entry'] as List).length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading(
          'Exportar datos',
          description: 'Prepará una copia FHIR R4 de tu perfil, peso y resultados de laboratorio.',
        ),
        const SizedBox(height: 22),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Interoperabilidad FHIR R4'),
              const SizedBox(height: 8),
              Text(
                '$count observaciones y el perfil personal',
                style: const TextStyle(color: muted),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 350),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    const JsonEncoder.withIndent('  ').convert(_bundle),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _consented,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Entiendo que al copiar, el portapapeles podría sincronizarse con otros dispositivos.',
                ),
                onChanged: (value) => setState(() {
                  _consented = value ?? false;
                  _copied = false;
                }),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: _consented ? _copy : null,
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                  ),
                  label: Text(
                    _copied ? 'Bundle copiado' : 'Consentir y copiar JSON FHIR',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'El Bundle conserva la procedencia de los registros y marca el perfil como personal. Revisá el contenido antes de compartirlo.',
          style: TextStyle(color: muted, height: 1.5),
        ),
        const SizedBox(height: 22),
        BackupPanel(widget.ledger),
      ],
    );
  }
}
