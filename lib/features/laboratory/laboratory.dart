import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';
import '../../core/document.dart';
import '../../core/entry_form.dart';
import '../../core/lab_parser.dart';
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
  Widget? originalAction,
}) => showEntryForm(
  context,
  title: candidate == null ? 'Agregar biomarcador' : 'Revisar resultado',
  description: candidate == null
      ? 'Ingresá el valor y la unidad tal como aparecen en el informe.'
      : 'Página ${candidate.page} · ${candidate.method}\n${candidate.evidence}'
            '${labValueForReview(candidate.rawValue).isEmpty ? '\nIngresá el número tal como lo verificaste en el original.' : ''}',
  descriptionAction: originalAction,
  checkLabel: candidate == null
      ? null
      : 'Comparé este resultado con el documento original.',
  submit: candidate == null ? 'Guardar registro' : 'Confirmar resultado',
  fields: [
    InputSpec('name', 'Biomarcador', initial: candidate?.name ?? ''),
    InputSpec(
      'value',
      'Resultado numérico',
      initial: candidate == null ? '' : labValueForReview(candidate.rawValue),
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

  Future<void> _import({DocumentFormat? sample}) async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final data = switch (sample) {
        DocumentFormat.pdf => syntheticPdf(),
        DocumentFormat.png => await syntheticLabImage(),
        _ => await selectDocument(),
      };
      if (data == null || !mounted) return;
      final imported = widget.ledger.importDocument(data);
      _open(imported.document, duplicate: imported.duplicate);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo importar. Elegí una imagen JPEG, PNG o HEIC/HEIF, o un PDF de hasta 40 páginas. El límite por archivo es de 12 MB.',
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _showOriginal(
    BuildContext context,
    DocumentBlob blob, {
    int page = 1,
  }) async {
    if (supportsPrivateVault) {
      try {
        await viewDocument(blob.bytes, page: page);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se pudo abrir el original.')),
          );
        }
      }
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Imagen original'),
        content: SizedBox(
          width: 600,
          height: 440,
          child: InteractiveViewer(
            child: Image.memory(
              blob.bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Center(child: Text('La imagen no se pudo mostrar.')),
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
  }

  void _showPage(BuildContext context, DocumentPage page) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Página ${page.number}'),
      content: SizedBox(
        width: 510,
        child: SingleChildScrollView(
          child: SelectableText(
            page.text.isEmpty
                ? 'No se extrajo texto de esta página.'
                : page.text,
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

  void _open(Record document, {bool duplicate = false}) {
    final ledger = widget.ledger;
    final blob = ledger.store.document(document.id);
    final format = blob == null ? null : DocumentFormat.detect(blob.bytes);
    final canView =
        blob != null &&
        (supportsPrivateVault ||
            format == DocumentFormat.jpeg ||
            format == DocumentFormat.png);
    final candidates = ledger.candidates(document);
    showDialog<void>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: ledger,
        builder: (context, _) => AlertDialog(
          title: Text(document.text('title')),
          content: SizedBox(
            width: 510,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (duplicate)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Este archivo ya estaba guardado. Se abrió el registro existente.',
                      ),
                    ),
                  if (canView)
                    OutlinedButton.icon(
                      onPressed: () => _showOriginal(context, blob),
                      icon: const Icon(Icons.description_outlined),
                      label: const Text('Ver original'),
                    ),
                  if (blob != null && blob.pages.isNotEmpty)
                    ExpansionTile(
                      title: const Text('Texto por página'),
                      children: [
                        for (final page in blob.pages)
                          ListTile(
                            title: Text('Página ${page.number}'),
                            subtitle: Text(page.method),
                            onTap: () => _showPage(context, page),
                          ),
                      ],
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
                    _reviewRow(
                      context,
                      document,
                      index,
                      candidate,
                      canView ? blob : null,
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
        ),
      ),
    );
  }

  Widget _reviewRow(
    BuildContext context,
    Record document,
    int index,
    LabCandidate candidate,
    DocumentBlob? preview,
  ) {
    final ledger = widget.ledger;
    final reviewed = ledger.reviewed(document, index);
    return EntryRow(
      icon: Icons.science_outlined,
      title: '${candidate.name} · ${candidate.rawValue} ${candidate.unit}',
      detail:
          'Página ${candidate.page} · ${candidate.method} · ${reviewed ? 'Revisado' : 'Pendiente'}',
      trailing: Icon(
        reviewed ? Icons.check_circle_outline : Icons.chevron_right_rounded,
        color: accent,
      ),
      onTap: reviewed
          ? null
          : () => _biomarkerForm(
              context,
              ledger,
              document: document,
              index: index,
              candidate: candidate,
              originalAction: preview == null
                  ? null
                  : TextButton.icon(
                      onPressed: () =>
                          _showOriginal(context, preview, page: candidate.page),
                      icon: const Icon(Icons.visibility_outlined),
                      label: Text('Ver original · página ${candidate.page}'),
                    ),
            ),
    );
  }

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
              ? 'Probá el flujo con una imagen o un PDF sintético. Usá solo archivos de prueba.'
              : 'Importá imágenes y PDF desde Archivos. Los originales se guardan en tu dispositivo.',
          action: FilledButton.icon(
            onPressed: !canPick || _importing ? null : () => _import(),
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(_importing ? 'Importando…' : 'Importar estudio'),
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
                ? 'Los ejemplos incluyen resultados ficticios con evidencia por página.'
                : 'Importá un estudio para conservar el original y revisar sus resultados.',
            action: ledger.demo
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _importing
                            ? null
                            : () => _import(sample: DocumentFormat.png),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('Usar imagen sintética'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _importing
                            ? null
                            : () => _import(sample: DocumentFormat.pdf),
                        icon: const Icon(Icons.science_outlined),
                        label: const Text('Usar PDF sintético'),
                      ),
                    ],
                  )
                : null,
          )
        else
          Panel(
            child: Column(
              children: [
                for (final (index, document) in docs.indexed) ...[
                  if (index > 0) const Divider(color: border, height: 1),
                  EntryRow(
                    icon:
                        document.text('format').isEmpty ||
                            document.text('format') == 'pdf'
                        ? Icons.picture_as_pdf_outlined
                        : Icons.image_outlined,
                    title: document.text('title'),
                    detail:
                        '${shortDate(document.date)} · ${document.number('pageCount')!.round()} páginas procesadas',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: muted,
                    ),
                    onTap: () => _open(document),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
