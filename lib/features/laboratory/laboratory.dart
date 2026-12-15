import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/entry_form.dart';
import '../../core/ledger.dart';
import '../../core/models.dart';
import '../../core/platform.dart';
import '../../core/synthetic.dart';
import '../records/records.dart';

class LaboratoryPage extends StatelessWidget {
  const LaboratoryPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  Widget build(BuildContext context) {
    final records = ledger.records(Kind.biomarker);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Laboratorio',
          description: 'Resultados de laboratorio y sus unidades de origen.',
          action: FilledButton.icon(
            onPressed: () => _biomarkerForm(context, ledger),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar biomarcador'),
          ),
        ),
        const SizedBox(height: 24),
        if (records.isEmpty)
          const EmptyState(
            Icons.science_outlined,
            'Todavía no hay resultados',
            'Podés cargar un resultado manual o revisar las extracciones en Documentos.',
          )
        else
          Panel(
            child: Column(
              children: [
                for (var i = 0; i < records.length; i++) ...[
                  if (i > 0) const Divider(color: border, height: 1),
                  EntryRow(
                    icon: Icons.science_outlined,
                    title: records[i].text('name'),
                    detail:
                        '${recordDetail(records[i])} · ${shortDate(records[i].date)} · ${records[i].origin.label}',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: muted,
                    ),
                    onTap: () => showRecord(context, records[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> _biomarkerForm(
  BuildContext context,
  Ledger ledger, {
  Record? document,
  int? index,
  LabCandidate? candidate,
}) => showEntryForm(
  context,
  title: candidate == null ? 'Agregar biomarcador' : 'Revisar resultado',
  description: candidate == null
      ? 'Ingresá el valor y la unidad tal como aparecen en el informe.'
      : 'Página ${candidate.page} · ${candidate.evidence}',
  checkLabel: candidate == null
      ? null
      : 'Comparé este resultado con el documento original.',
  submit: candidate == null ? 'Guardar registro' : 'Confirmar resultado',
  fields: [
    InputSpec('name', 'Biomarcador', initial: candidate?.name ?? ''),
    InputSpec(
      'value',
      'Resultado numérico',
      initial: candidate?.rawValue ?? '',
      numeric: true,
      validate: (s) => parseDecimal(s) == null
          ? 'Ingresá un número; usá coma para los decimales.'
          : null,
    ),
    InputSpec('unit', 'Unidad', initial: candidate?.unit ?? ''),
    dateInput(date: candidate?.date, today: candidate == null),
    InputSpec(
      'reference',
      'Referencia del informe',
      initial: candidate?.reference ?? '',
      required: false,
    ),
    InputSpec(
      'lab',
      'Laboratorio de origen',
      initial: candidate?.lab ?? '',
      required: false,
    ),
  ],
  onSave: (f) {
    final date = parseDay(f['date']!)!;
    final fields = <String, Object?>{
      ...f,
      'rawValue': f['value'],
      'value': parseDecimal(f['value']!),
    };
    if (document == null) {
      ledger.save(ledger.create(Kind.biomarker, fields, date: date));
    } else {
      ledger.saveReviewed(document, index!, date, fields);
    }
  },
);

class DocumentsPage extends StatefulWidget {
  const DocumentsPage(this.ledger, {super.key});
  final Ledger ledger;

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  bool _importing = false;
  String? _error;

  Future<void> _import({bool sample = false}) async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final data = sample ? syntheticPdf() : await selectPdf();
      if (data != null && mounted) _open(widget.ledger.importPdf(data));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo importar el archivo. Elegí un PDF válido de hasta 12 MB y 40 páginas.',
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _open(Record document) => showDialog<void>(
    context: context,
    builder: (context) {
      return ListenableBuilder(
        listenable: widget.ledger,
        builder: (context, _) {
          final candidates = widget.ledger.candidates(document);
          return AlertDialog(
            title: Text(document.text('title')),
            content: SizedBox(
              width: 510,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (supportsPrivateVault)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final bytes = widget.ledger.store
                              .document(document.id)
                              ?.bytes;
                          if (bytes == null) return;
                          try {
                            await viewPdf(bytes);
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('No se pudo abrir el PDF.'),
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Ver original'),
                      ),
                    const SizedBox(height: 12),
                    const SectionHeading(
                      'Revisión de resultados',
                      subtitle: 'Confirmá cada valor contra el original para incorporarlo a las tendencias.',
                    ),
                    const SizedBox(height: 12),
                    if (candidates.isEmpty)
                      const Text(
                        'No se identificaron resultados con el formato admitido. El original sigue guardado.',
                      ),
                    for (final (index, candidate) in candidates.indexed)
                      EntryRow(
                        icon: Icons.science_outlined,
                        title:
                            '${candidate.name} · ${candidate.rawValue} ${candidate.unit}',
                        detail:
                            'Página ${candidate.page} · ${candidate.method} · ${widget.ledger.reviewed(document, index) ? 'Revisado' : 'Pendiente'}',
                        trailing: Icon(
                          widget.ledger.reviewed(document, index)
                              ? Icons.check_circle_outline
                              : Icons.chevron_right_rounded,
                          color: accent,
                        ),
                        onTap: widget.ledger.reviewed(document, index)
                            ? null
                            : () => _biomarkerForm(
                                context,
                                widget.ledger,
                                document: document,
                                index: index,
                                candidate: candidate,
                              ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
            ],
          );
        },
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final docs = ledger.records(Kind.document);
    final canPick = supportsPrivateVault || isWebDemo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Documentos',
          description: ledger.demo
              ? 'Probá la importación y la revisión con un PDF sintético. Usá solo archivos de prueba.'
              : 'Importá estudios desde Archivos. Los originales se guardan en tu dispositivo.',
          action: FilledButton.icon(
            onPressed: !canPick || _importing ? null : () => _import(),
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(_importing ? 'Importando…' : 'Importar PDF'),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 24),
        if (docs.isEmpty)
          EmptyState(
            Icons.description_outlined,
            'Todavía no hay documentos',
            ledger.demo
                ? 'El PDF de ejemplo incluye resultados ficticios con evidencia por página.'
                : 'Importá un estudio para conservar el original y revisar sus resultados.',
            action: ledger.demo
                ? OutlinedButton.icon(
                    onPressed: _importing ? null : () => _import(sample: true),
                    icon: const Icon(Icons.science_outlined),
                    label: const Text('Usar PDF sintético'),
                  )
                : null,
          )
        else
          Panel(
            child: Column(
              children: [
                for (var i = 0; i < docs.length; i++) ...[
                  if (i > 0) const Divider(color: border, height: 1),
                  EntryRow(
                    icon: Icons.picture_as_pdf_outlined,
                    title: docs[i].text('title'),
                    detail:
                        '${shortDate(docs[i].date)} · ${docs[i].number('pageCount')!.round()} páginas extraídas',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: muted,
                    ),
                    onTap: () => _open(docs[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
