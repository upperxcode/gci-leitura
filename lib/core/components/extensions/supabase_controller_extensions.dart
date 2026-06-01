import 'package:brasil_fields/brasil_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:gci/core/components/link_combobx.dart';
import 'package:gci/core/components/local_combobox.dart';
import 'package:gci/core/controllers/supabase_controller.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci_common/models/lookup.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:intl/intl.dart';
import 'package:jxwidgets/jxwidgets.dart';

// ... (existing imports)

// Extension sobre a base 'SupabaseController' para ser genérico e reutilizável
extension SupabaseControllerUiExtension on SupabaseController {
  // ... (previous methods unchanged)

  // ---------------------------------------------------------------------------
  // 3. DATE FIELD (Vinculado)
  // ---------------------------------------------------------------------------

  /// Cria um campo de data com seletor automático GlassStyle.
  Widget dateField(
    String fieldKey, {
    String? label,
    IconData prefixIconData = Icons.calendar_today,
    bool? enabled,
    bool readOnly = false, // Permite digitação por padrão
    DateTime? firstDate,
    DateTime? lastDate,
    Function(DateTime?)? onChanged,
  }) {
    // 1. Monitora o campo para atualizações reativas
    return watchField(fieldKey, (dynamic value) {
      // 2. Formatação de Exibição
      String textDisplay = "";
      DateTime? initialDate;

      if (value is DateTime) {
        initialDate = value;
        textDisplay = DateFormat('dd/MM/yyyy').format(value);
      } else if (value is String && value.isNotEmpty) {
        try {
          initialDate = DateTime.tryParse(value);
          if (initialDate != null) {
            textDisplay = DateFormat('dd/MM/yyyy').format(initialDate);
          }
        } catch (_) {}
      }

      // Define limites de data seguros
      final effectiveFirstDate = firstDate ?? DateTime(1900);
      final effectiveLastDate = lastDate ?? DateTime(2200);

      // Validação de initialDate para evitar erro de assert do Flutter
      if (initialDate != null) {
        if (initialDate.isBefore(effectiveFirstDate)) {
          initialDate = effectiveFirstDate;
        }
        if (initialDate.isAfter(effectiveLastDate)) {
          initialDate = effectiveLastDate;
        }
      }

      // 3. Widget Visual (TextFormField com suporte a edição manual e picker)
      return Builder(
        builder: (context) {
          final effectiveEnabled =
              enabled ?? !(getField(fieldKey)?.readOnly ?? false);

          // Ação de abrir o Picker Visual usando o contexto local
          Future<void> openGlassPicker() async {
            if (!effectiveEnabled) return;

            final picked = await showDialog<DateTime>(
              context: context,
              barrierColor: Colors.black45,
              builder: (context) =>
                  JxDatePicker(initialDate: initialDate ?? DateTime.now()),
            );

            if (picked != null) {
              updateField(fieldKey, picked);
              if (onChanged != null) onChanged(picked);
            }
          }

          // Controlador de Texto
          final controller = TextEditingController.fromValue(
            TextEditingValue(
              text: textDisplay,
              selection: TextSelection.collapsed(offset: textDisplay.length),
            ),
          );

          return TextFormField(
            controller: controller,
            readOnly: readOnly,
            enabled: effectiveEnabled,
            onTap: readOnly
                ? openGlassPicker
                : null, // Se readOnly, clique abre picker. Se não, edita.
            onChanged: (val) {
              // Tenta parsear manual dd/MM/yyyy
              if (val.length == 10) {
                try {
                  final date = DateFormat('dd/MM/yyyy').parse(val);
                  // Valida range
                  if (date.isAfter(effectiveFirstDate) &&
                      date.isBefore(effectiveLastDate)) {
                    updateField(fieldKey, date);
                    if (onChanged != null) onChanged(date);
                  }
                } catch (_) {}
              } else if (val.isEmpty) {
                updateField(fieldKey, null);
                if (onChanged != null) onChanged(null);
              }
            },
            decoration: InputDecoration(
              labelText: label ?? getField(fieldKey)?.displayName ?? fieldKey,
              // Ícone clicável para abrir o Picker
              prefixIcon: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
                iconSize: 20,
                visualDensity: VisualDensity.compact,
                icon: Icon(prefixIconData),
                onPressed: effectiveEnabled ? openGlassPicker : null,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
                maxHeight: 32,
              ),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
                maxHeight: 32,
              ),
              border: const OutlineInputBorder(),
              errorText: getField(fieldKey)?.errorText,
              hintText: 'dd/mm/aaaa',
            ),
            keyboardType: TextInputType.datetime,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              DataInputFormatter(),
            ],
          );
        },
      );
    });
  }
  // ---------------------------------------------------------------------------
  // 1. DROPDOWN LINKADO (DB)
  // ---------------------------------------------------------------------------

  /// Cria um Combo Box Linkado automaticamente lendo o MapLookup do Model.
  /// Se [onAddPressed] for fornecido, exibe um botão de adicionar ao lado.
  Widget dropdownField(
    String fieldKey, {
    String? displayKey,
    String? label,
    SupabaseController? customRelationController,
    bool isClearable = true,
    bool? enabled,
    Widget? prefixIcon,
    VoidCallback? onAddPressed, // Callback para o botão de adicionar
    Function(Map<String, dynamic>?)? onChanged,
  }) {
    // 1. Validação do Campo
    final field = getField(fieldKey);
    final effectiveEnabled = enabled ?? !(field?.readOnly ?? false);

    // 2. Validação do Lookup
    if (field?.lookupTable == null || field?.lookupTable is! MapLookup) {
      return _errorWidget('Campo $fieldKey não tem MapLookup configurado');
    }

    // 3. Extração do Model Relacionado
    final lookup = field?.lookupTable as MapLookup;
    final relationModel = lookup.model;

    // 4. Instanciação do Controller da Relação
    final controllerToUse =
        customRelationController ??
        GenericController(relationModel, (_) => relationModel);

    // 5. Definição da Chave de Exibição
    final finalDisplayKey = displayKey ?? guessDisplayKey(relationModel);

    // 6. Construção do Dropdown Base
    Widget dropdownWidget = JxLinkedComboBox(
      this, // Controller Pai
      controllerToUse, // Controller Filho
      label ?? field?.displayName ?? fieldKey,
      fieldKey, // Campo ID
      finalDisplayKey, // Campo Texto
      isClearable: isClearable,
      prefixIcon: prefixIcon,
      enabled: effectiveEnabled,
      onChanged: onChanged,
    );

    // 7. Se tiver ação de adicionar, envelopa em uma Row
    if (onAddPressed != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: dropdownWidget),
          const SizedBox(width: 8),
          Builder(
            builder: (context) => IconButton(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add, size: 20),
              tooltip: "Adicionar Novo",
              style: IconButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                side: BorderSide(
                  color: Theme.of(
                    context,
                  ).colorScheme.outline.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              constraints: const BoxConstraints(minHeight: 40, minWidth: 40),
            ),
          ),
        ],
      );
    }

    return dropdownWidget;
  }

  // ---------------------------------------------------------------------------
  // 2. TEXT FIELD (Vinculado)
  // ---------------------------------------------------------------------------

  /// Cria um JxTextField vinculado automaticamente a este controller.
  Widget textField(
    String fieldKey, {
    String? label,
    String? hint,
    IconData? prefixIconData, // Atalho
    Widget? prefixIcon, // Widget completo
    IconData? suffixIconData, // Atalho
    Widget? suffixIcon, // Widget completo
    bool? obscureText,
    int? maxLines,
    bool? enabled,
    ValueChanged<String>? onChanged,
    FormFieldValidator<String>? validator,
  }) {
    // Resolução de Ícones (Prioriza o Widget, senão usa o Data)
    final Widget? resolvedPrefix =
        prefixIcon ?? (prefixIconData != null ? Icon(prefixIconData) : null);

    final Widget? resolvedSuffix =
        suffixIcon ?? (suffixIconData != null ? Icon(suffixIconData) : null);

    return JxTextField(
      modelController: this, // Passa a si mesmo
      fieldName: fieldKey,
      label: label,
      hint: hint,
      prefixIcon: resolvedPrefix,
      suffixIcon: resolvedSuffix,
      obscureText: obscureText ?? false,
      maxLines: maxLines ?? 1,
      enabled: enabled ?? !(getField(fieldKey)?.readOnly ?? false),
      onChanged: onChanged,
      validator: validator,
    );
  }

  // ---------------------------------------------------------------------------
  // 5. CHECKBOX FIELD (Vinculado)
  // ---------------------------------------------------------------------------

  /// Cria um checkbox vinculado a um campo JxField bool.
  Widget checkboxField(
    String fieldKey, {
    String? label,
    bool? enabled,
    ValueChanged<bool?>? onChanged,
  }) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, child) {
        final field = getField(fieldKey);
        final bool? val = this[fieldKey] is bool ? this[fieldKey] : false;
        final bool effectiveEnabled = enabled ?? !(field?.readOnly ?? false);

        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            label ?? field?.displayName ?? fieldKey,
            style: JxTextStyle.get(context),
          ),
          value: val ?? false,
          enabled: effectiveEnabled,
          onChanged: (newVal) {
            updateField(fieldKey, newVal);
            if (onChanged != null) onChanged(newVal);
          },
          controlAffinity: ListTileControlAffinity.leading,
        );
      },
    );
  }

  /// Cria um switch (mais moderno) vinculado a um campo JxField bool.
  Widget switchField(
    String fieldKey, {
    String? label,
    bool? enabled,
    ValueChanged<bool?>? onChanged,
  }) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, child) {
        final field = getField(fieldKey);
        final bool? val = this[fieldKey] is bool ? this[fieldKey] : false;
        final bool effectiveEnabled = enabled ?? !(field?.readOnly ?? false);

        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            label ?? field?.displayName ?? fieldKey,
            style: JxTextStyle.get(context),
          ),
          value: val ?? false,
          onChanged: effectiveEnabled
              ? (newVal) {
                  updateField(fieldKey, newVal);
                  if (onChanged != null) onChanged(newVal);
                }
              : null,
          controlAffinity: ListTileControlAffinity.leading,
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 4. DROPDOWN LOCAL (Estático / Enums)
  // ---------------------------------------------------------------------------

  /// Cria um Combo Box Local (Estático)
  ///
  /// - Se [items] for fornecido, usa essa lista de Mapas.
  /// - Se [items] for nulo, tenta usar a lista do Model (listOptions ou mapOptions).
  Widget dropdownLocal(
    String fieldKey, {
    List<Map<String, dynamic>>? items, // Lista opcional
    String? displayKey, // Chave do texto (ex: nome)
    String? valueKey, // Chave do valor (ex: id)
    String? label,
    bool isClearable = true,
    Widget? prefixIcon,
    ValueChanged<dynamic>? onChanged,
    bool enabled = true,
  }) {
    // 1. Busca definição do campo
    final field = getField(fieldKey);

    // 2. Resolve a Lista de Itens
    List<Map<String, dynamic>> finalItems = [];
    String finalDisplayKey = displayKey ?? 'nome';
    String finalValueKey = valueKey ?? 'id';

    if (items != null) {
      // CASO A: Usuário passou a lista manualmente
      finalItems = items;
    } else {
      // CASO B: Usa listas do Model (MapOptions ou ListOptions)
      if (field?.mapOptions.isNotEmpty ?? false) {
        // Assumindo que mapOptions já é List<Map<String, dynamic>>
        try {
          finalItems = List<Map<String, dynamic>>.from(field!.mapOptions);
          finalDisplayKey = displayKey ?? 'nome';
          finalValueKey = valueKey ?? 'id';
        } catch (_) {
          // Fallback se for primitivo (improvável dada a tipagem forte, mas seguro)
          finalItems = field!.mapOptions.map((e) => {'val': e}).toList();
          finalDisplayKey = 'val';
          finalValueKey = 'val';
        }
      } else if (field?.listOptions.isNotEmpty ?? false) {
        // Converte ['Solteiro', 'Casado'] -> [{'val': 'Solteiro'}, {'val': 'Casado'}]
        finalItems =
            field?.listOptions
                .map<Map<String, dynamic>>((e) => {'val': e})
                .toList() ??
            [];

        finalDisplayKey = 'val';
        finalValueKey = 'val';
      }
    }

    if (finalItems.isEmpty) {
      // Fallback gracioso ou erro? Melhor mostrar erro visual
      return _errorWidget('Nenhuma lista de itens para $fieldKey');
    }

    // 3. Resolve o Label
    final finalLabel = label ?? field?.displayName ?? fieldKey;

    // 4. Retorna o Widget (Usando o JxLocalComboBox refatorado)
    return JxLocalComboBox(
      controller: this,
      items: finalItems,
      label: finalLabel,
      fieldKey: fieldKey,
      displayKey: finalDisplayKey,
      valueKey: finalValueKey,
      isClearable: isClearable,
      prefixIcon: prefixIcon,
      onChanged: onChanged,
      enabled: enabled,
    );
  }

  // --- Helpers ---

  Widget _errorWidget(String msg) {
    return Builder(
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(8),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline, size: 16, color: Colors.red),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  msg,
                  style: JxTextStyle.get(context, isError: true, size: 12),
                  overflow: TextOverflow.visible,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 1. O Substituto do 'Observer' do MobX.
  /// Reconstrói o widget filho toda vez que o controller chamar notifyListeners().
  Widget observe(Widget Function(BuildContext context) builder) {
    return ListenableBuilder(
      listenable: this, // O próprio controller é o Listenable
      builder: (context, child) {
        return builder(context);
      },
    );
  }

  /// 2. Observa um campo específico e entrega o valor para você construir o que quiser.
  /// Útil para Cards, Cores condicionais, Ícones, etc.
  Widget watch<T>(String fieldKey, Widget Function(T? value) builder) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, child) {
        // Pega o valor atualizado usando seu operador []
        final value = this[fieldKey] as T?;
        return builder(value);
      },
    );
  }

  /// 3. O atalho "Text" que você pediu.
  /// Exibe o valor do campo como texto simples.
  Widget text(
    String fieldKey, {
    TextStyle? style,
    TextAlign? textAlign,
    String placeholder = '', // O que mostrar se for null
  }) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, child) {
        final val = this[fieldKey];
        return Text(
          val?.toString() ?? placeholder,
          style: style ?? JxTextStyle.get(context),
          textAlign: textAlign,
        );
      },
    );
  }

  /// 4. O mais poderoso: Observa um campo e reconstrói o widget quando ele muda.
  Widget watchField<T>(String fieldKey, Widget Function(T? value) builder) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, child) {
        final val = this[fieldKey] as T?;
        return builder(val);
      },
    );
  }
}
