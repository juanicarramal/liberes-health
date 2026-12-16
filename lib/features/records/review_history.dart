import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import 'records.dart';

class ReviewHistoryPage extends StatefulWidget {
  const ReviewHistoryPage(this.ledger, {super.key});
  final Ledger ledger;
  @override
  State<ReviewHistoryPage> createState() => _ReviewHistoryPageState();
}

class _ReviewHistoryPageState extends State<ReviewHistoryPage> {
  bool _trash = false;

  Future<void> _change(Record record, String action) => showEntryForm(
    context,
    title: action,
    description: 'El original y las decisiones previas se conservan. La papelera es recuperable y sus registros no aparecen en tendencias.',
    fields: const [InputSpec('reason', 'Motivo', multiline: true)],
    onSave: (f) => action == 'Recuperar registro'
        ? widget.ledger.recover(record, reason: f['reason']!)
        : widget.ledger.moveToTrash(record, reason: f['reason']!),
  );

  Future<void> _edit(Record r) => showEntryForm(
    context,
    title: 'Corregir registro',
    fields: [
      dateInput(date: r.date),
      if (r.kind == Kind.weight)
        InputSpec(
          'value',
          'Peso (kg)',
          initial: '${r.number('value')}',
          numeric: true,
          validate: (s) => checkDecimal(s, min: 0.01),
        ),
      if (r.kind == Kind.history)
        InputSpec('title', 'Título', initial: r.text('title')),
      if (r.kind == Kind.medication)
        InputSpec('name', 'Medicación informada', initial: r.text('name')),
      InputSpec(
        'note',
        'Observaciones',
        initial: r.text('note'),
        required: false,
        multiline: true,
      ),
      const InputSpec('reason', 'Motivo de la corrección', multiline: true),
    ],
    onSave: (f) => widget.ledger.revise(
      r,
      {
        if (r.kind == Kind.weight) 'value': parseDecimal(f['value']!),
        if (r.kind == Kind.history) 'title': f['title'],
        if (r.kind == Kind.medication) 'name': f['name'],
        'note': f['note'],
      },
      date: parseDay(f['date']!),
      reason: f['reason']!,
    ),
  );

  Future<void> _history(Record r) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Historial conservado'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: SelectableText(
            const JsonEncoder.withIndent('  ')
                .convert(r.fields['revisions'] ?? []),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final entries = _trash
        ? widget.ledger.trash
        : widget.ledger.activity.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading(
          'Revisión y papelera',
          description: 'Correcciones con motivo, historial y recuperación. Los documentos y su evidencia se conservan.',
        ),
        const SizedBox(height: 18),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ver papelera'),
          value: _trash,
          onChanged: (v) => setState(() => _trash = v),
        ),
        if (entries.isEmpty) const Text('No hay registros en esta vista.'),
        for (final r in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recordTitle(r),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${shortDate(r.date)} · ${kindName(r.kind)} · ${r.origin.label}',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      TextButton(
                        onPressed: () => showRecord(context, r),
                        child: const Text('Ver detalle'),
                      ),
                      if (!_trash &&
                          [
                            Kind.weight,
                            Kind.history,
                            Kind.medication,
                          ].contains(r.kind))
                        TextButton(
                          onPressed: () => _edit(r),
                          child: const Text('Corregir'),
                        ),
                      TextButton(
                        onPressed: () => _history(r),
                        child: const Text('Ver historial'),
                      ),
                      TextButton(
                        onPressed: () => _change(
                          r,
                          _trash ? 'Recuperar registro' : 'Enviar a papelera',
                        ),
                        child: Text(_trash ? 'Recuperar' : 'Enviar a papelera'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
