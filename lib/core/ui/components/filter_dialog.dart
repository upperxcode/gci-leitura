import 'package:flutter/material.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:jxwidgets/jxwidgets.dart';

class FilterDialog extends StatefulWidget {
  final String title;
  final List<JxField> fields;
  final List<FilterExpress> initialFilters;

  const FilterDialog({
    super.key,
    this.title = 'Filtros',
    required this.fields,
    this.initialFilters = const [],
  });

  static Future<List<FilterExpress>?> show({
    required BuildContext context,
    required List<JxField> fields,
    String title = 'Filtros',
    List<FilterExpress> initialFilters = const [],
  }) {
    return showDialog<List<FilterExpress>>(
      context: context,
      builder: (ctx) => FilterDialog(
        title: title,
        fields: fields,
        initialFilters: initialFilters,
      ),
    );
  }

  @override
  State<FilterDialog> createState() => _FilterDialogState();
}

class _FilterDialogState extends State<FilterDialog> {
  late Map<String, dynamic> _values;
  late Map<String, FilterOperator> _operators;
  late Map<String, dynamic> _extraValues;

  @override
  void initState() {
    super.initState();
    _values = {};
    _operators = {};
    _extraValues = {};
    for (final f in widget.fields) {
      final existing = widget.initialFilters
          .where((ef) => ef.fieldName == f.name)
          .toList();
      if (existing.isNotEmpty) {
        _values[f.name] = existing.first.value;
        _operators[f.name] = existing.first.operator;
        if (existing.length > 1) {
          _extraValues[f.name] = existing[1].value;
        }
      } else {
        _values[f.name] = null;
        _operators[f.name] = f.type is FtString ? FilterOperator.contains : FilterOperator.equal;
        _extraValues[f.name] = null;
      }
    }
  }

  List<FilterExpress> _buildFilters() {
    final filters = <FilterExpress>[];
    for (final f in widget.fields) {
      final val = _values[f.name];
      if (val == null || (val is String && val.trim().isEmpty)) continue;

      if (f.type is FtDate) {
        filters.add(FilterExpress(
          fieldName: f.dbName.isEmpty ? f.name : f.dbName,
          operator: FilterOperator.greaterThanOrEqual,
          value: val,
        ));
        final extra = _extraValues[f.name];
        if (extra != null) {
          filters.add(FilterExpress(
            fieldName: f.dbName.isEmpty ? f.name : f.dbName,
            operator: FilterOperator.lessThanOrEqual,
            value: extra,
          ));
        }
      } else {
        filters.add(FilterExpress(
          fieldName: f.dbName.isEmpty ? f.name : f.dbName,
          operator: _operators[f.name] ?? FilterOperator.equal,
          value: val,
        ));
      }
    }
    return filters;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.filter_alt, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(widget.title),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: widget.fields
                .map((f) => SizedBox(height: 56, child: _buildField(f)))
                .toList(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context, []);
          },
          child: const Text('Limpar Filtros'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _buildFilters()),
          child: const Text('Aplicar'),
        ),
      ],
    );
  }

  Widget _buildField(JxField field) {
    final theme = Theme.of(context);
    final name = field.displayName ?? field.name;

    if (field.type is FtDate) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildDatePicker(field, _values),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('até'),
            ),
            Expanded(
              child: _buildDatePicker(field, _extraValues),
            ),
          ],
        ),
      );
    }

    if (field.listOptions.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _values[field.name] as String?,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: field.listOptions
                    .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                    .toList(),
                onChanged: (v) => setState(() => _values[field.name] = v),
              ),
            ),
          ],
        ),
      );
    }

    if (field.type is FtBool) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _values[field.name] as String?,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: const [
                  DropdownMenuItem(value: '', child: Text('Todos')),
                  DropdownMenuItem(value: 'true', child: Text('Sim')),
                  DropdownMenuItem(value: 'false', child: Text('Não')),
                ],
                onChanged: (v) =>
                    setState(() => _values[field.name] = v?.isEmpty == true ? null : v),
              ),
            ),
          ],
        ),
      );
    }

    if (field.type is FtMoney || field.type is FtDouble) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: TextEditingController(
                    text: _values[field.name]?.toString() ?? ''),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  hintText: 'Valor mínimo',
                ),
                onChanged: (v) => _values[field.name] =
                    v.isEmpty ? null : double.tryParse(v.replaceAll(',', '.')),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('até'),
            ),
            Expanded(
              child: TextField(
                controller: TextEditingController(
                    text: _extraValues[field.name]?.toString() ?? ''),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  hintText: 'Valor máximo',
                ),
                onChanged: (v) => _extraValues[field.name] =
                    v.isEmpty ? null : double.tryParse(v.replaceAll(',', '.')),
              ),
            ),
          ],
        ),
      );
    }

    // Default: String / Text field
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(name,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: TextEditingController(
                  text: _values[field.name]?.toString() ?? ''),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                hintText: 'Contém...',
              ),
              onChanged: (v) => _values[field.name] =
                  v.isEmpty ? null : v,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker(JxField field, Map<String, dynamic> store) {
    final current = store[field.name];
    DateTime? dateValue;
    
    if (current is DateTime) {
      dateValue = current;
    } else if (current is String && current.isNotEmpty) {
      dateValue = DateTime.tryParse(current);
    }
    
    final dateStr = dateValue != null
        ? '${dateValue.day.toString().padLeft(2, '0')}/'
            '${dateValue.month.toString().padLeft(2, '0')}/${dateValue.year}'
        : '';

    return TextFormField(
      controller: TextEditingController(text: dateStr),
      readOnly: true,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        suffixIcon: Icon(Icons.calendar_today, size: 16),
        hintText: 'Selecionar',
      ),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: dateValue ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => store[field.name] = picked);
          });
        }
      },
    );
  }
}
