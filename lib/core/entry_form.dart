import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'models.dart';

class InputSpec {
  const InputSpec(
    this.key,
    this.label, {
    this.initial = '',
    this.required = true,
    this.multiline = false,
    this.numeric = false,
    this.readOnly = false,
    this.options = const [],
    this.validate,
  });
  final String key, label, initial;
  final bool required, multiline, numeric, readOnly;
  final List<String> options;
  final String? Function(String)? validate;
}

String? checkDecimal(
  String input, {
  double min = 0,
  double? max,
  bool integer = false,
}) {
  final number = parseDecimal(input);
  if (number == null ||
      number < min ||
      (max != null && number > max) ||
      (integer && number != number.roundToDouble())) {
    return 'Ingresá un valor válido${max == null ? '' : ' entre $min y $max'}.';
  }
  return null;
}

InputSpec dateInput({DateTime? date, bool today = true}) => InputSpec(
  'date',
  'Fecha (AAAA-MM-DD)',
  initial: date != null
      ? dayKey(date)
      : today
      ? dayKey(DateTime.now())
      : '',
  validate: (value) =>
      parseDay(value) == null ? 'Ingresá una fecha válida (AAAA-MM-DD).' : null,
);

Future<void> showEntryForm(
  BuildContext context, {
  required String title,
  required List<InputSpec> fields,
  required void Function(Map<String, String>) onSave,
  String? description,
  Widget? descriptionAction,
  String? checkLabel,
  String submit = 'Guardar registro',
}) => showDialog<void>(
  context: context,
  builder: (context) => _EntryForm(
    title: title,
    description: description,
    descriptionAction: descriptionAction,
    fields: fields,
    onSave: onSave,
    checkLabel: checkLabel,
    submit: submit,
  ),
);

class _EntryForm extends StatefulWidget {
  const _EntryForm({
    required this.title,
    required this.fields,
    required this.onSave,
    required this.description,
    required this.descriptionAction,
    required this.checkLabel,
    required this.submit,
  });
  final String title, submit;
  final String? description, checkLabel;
  final Widget? descriptionAction;
  final List<InputSpec> fields;
  final void Function(Map<String, String>) onSave;

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _values;
  bool _checked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _values = {
      for (final field in widget.fields)
        field.key: TextEditingController(text: field.initial),
    };
  }

  @override
  void dispose() {
    for (final value in _values.values) {
      value.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    try {
      widget.onSave(
        _values.map((key, controller) => MapEntry(key, controller.text.trim())),
      );
      Navigator.of(context).pop();
    } catch (_) {
      setState(
        () =>
            _error = 'No se pudo guardar el registro. Podés volver a intentar.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.title,
      style: const TextStyle(fontWeight: FontWeight.w800),
    ),
    content: SizedBox(
      width: 450,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.description != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.description!,
                    style: const TextStyle(color: muted),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (widget.descriptionAction case final action?)
                Align(alignment: Alignment.centerLeft, child: action),
              for (final field in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: field.options.isNotEmpty
                      ? DropdownButtonFormField<String>(
                          initialValue: field.initial.isEmpty
                              ? null
                              : field.initial,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: field.label),
                          items: field.options
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              _values[field.key]!.text = value ?? '',
                          validator: (value) => field.required && value == null
                              ? 'Elegí una opción.'
                              : null,
                        )
                      : TextFormField(
                          controller: _values[field.key],
                          readOnly: field.readOnly,
                          maxLines: field.multiline ? 3 : 1,
                          keyboardType: field.numeric
                              ? const TextInputType.numberWithOptions(
                                  decimal: true,
                                )
                              : TextInputType.text,
                          textCapitalization: field.numeric
                              ? TextCapitalization.none
                              : TextCapitalization.sentences,
                          decoration: InputDecoration(labelText: field.label),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) {
                              return field.required
                                  ? 'Completá este campo.'
                                  : null;
                            }
                            return field.validate?.call(text);
                          },
                        ),
                ),
              if (widget.checkLabel != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    widget.checkLabel!,
                    style: const TextStyle(fontSize: 13),
                  ),
                  value: _checked,
                  onChanged: (value) =>
                      setState(() => _checked = value ?? false),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: widget.checkLabel == null || _checked ? _save : null,
        child: Text(widget.submit),
      ),
    ],
  );
}
