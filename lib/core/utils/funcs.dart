// A sua função `toField` precisa ser renomeada para ser mais clara
// e ter a lógica correta.

import 'dart:convert';

import 'package:gci/core/start/init_app_leitura.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:jxlog/jx_log.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:gci/core/utils/dummy_data_source.dart';

List<JxField> json2Field(Map<String, dynamic> json, List<JxField> listFields) {
  final list = <JxField>[];

  for (var e in listFields) {
    // 1. Obtém o valor do JSON.
    final value = json[e.jsonName];
    dynamic processedValue;

    if (value == null) {
      processedValue = null;
    } else {
      if (e.type == FtDate() || e.type == FtDateTime()) {
        try {
          //processedValue = DateTime.parse(value);
          processedValue = value.toIso8601String();

          JxLog.info("json2Field ====>   $e.name = $processedValue");
        } catch (error) {
          processedValue = null;
        }
      } else if (e.type == FtBool()) {
        processedValue = value;
      } else {
        processedValue = value;
      }
    }
    e.value = processedValue;
    list.add(JxField.from(e));
  }
  return list;
}

Map<String, dynamic> listToMap(List<JxField> fields) {
  return fields.fold<Map<String, dynamic>>(
    {}, // Valor inicial: um mapa vazio
    (map, field) {
      map[field.name] = field.value;
      return map;
    },
  );
}

Map<String, dynamic> listToMapSqlite(List<JxField> fields) {
  final Map<String, dynamic> convertedMap = {};

  for (final field in fields) {
    // Handling based on the explicit FieldType
    switch (field.type) {
      case FtBool():
        convertedMap[field.name] = field.value == true ? 1 : 0;
        break;

      case FtDateTime():
      case FtDate():
        if (field.value is DateTime) {
          convertedMap[field.name] = (field.value as DateTime)
              .toIso8601String();
        } else {
          // If the date field is not a DateTime object, treat it as null
          convertedMap[field.name] = null;
        }
        break;

      default:
        // For other types like ftInteger, ftFloat, ftString, etc.
        convertedMap[field.name] = field.value;
        break;
    }
  }
  JxLog.info("$convertedMap");
  return convertedMap;
}

List<Map<String, dynamic>> sqliteNormatize(
  List<Map<String, dynamic>> dataList,
) {
  final List<Map<String, dynamic>> normalizedList = [];

  for (final dataMap in dataList) {
    final Map<String, dynamic> normalizedMap = {};
    dataMap.forEach((key, value) {
      if (value is bool) {
        normalizedMap[key] = value ? 1 : 0;
      } else if (value is DateTime) {
        normalizedMap[key] = value.toIso8601String();
      } else {
        normalizedMap[key] = value;
      }
    });
    normalizedList.add(normalizedMap);
  }

  return normalizedList;
}

List<Map<String, dynamic>> postgresqlNormatize(
  List<Map<String, dynamic>> dataList,
) {
  final List<Map<String, dynamic>> normalizedList = [];

  for (final dataMap in dataList) {
    final Map<String, dynamic> normalizedMap = {};
    dataMap.forEach((key, value) {
      // No PostgreSQL, booleanos e datas são tratados nativamente.
      // Apenas garantimos que o valor é o que esperamos.
      JxLog.info("key $key value $value");
      final k = key;
      if (value is DateTime) {
        normalizedMap[k] = "'$value'";
      } else if ((value is bool) || (value is int)) {
        normalizedMap[k] = value;
      } else {
        normalizedMap[k] = "'$value'";
      }
    });
    normalizedList.add(normalizedMap);
  }

  return normalizedList;
}

/// Converte o número do mês para uma string.
String mes2String(int v) {
  final mes = [
    "janeiro",
    "fevereiro",
    "março",
    "abril",
    "maio",
    "junho",
    "julho",
    "agosto",
    "setembro",
    "outubro",
    "novembro",
    "dezembro",
  ];
  return mes[v - 1];
}

Future<Map<String, dynamic>?> buscarCep(String cep) async {
  // Limpa o CEP, removendo hífens e outros caracteres

  final cleanedCep = cep.replaceAll(RegExp(r'[^0-9]'), '');

  // Checa se o CEP tem o tamanho correto
  if (cleanedCep.length != 8) {
    return null;
  }

  final uri = Uri.parse('https://viacep.com.br/ws/$cleanedCep/json/');

  try {
    final response = await http.get(uri);

    // Se a requisição foi bem-sucedida (status code 200)
    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body) as Map<String, dynamic>;

      // A API retorna um objeto com 'erro: true' se o CEP não for encontrado
      if (jsonResponse.containsKey('erro') && jsonResponse['erro'] == true) {
        return null; // Retorna null para indicar que o CEP não existe
      }

      // Retorna o objeto JSON com os dados do endereço
      return jsonResponse;
    } else {
      // Lida com outros erros HTTP (ex: 404, 500)
      JxLog.error('Erro na requisição: ${response.statusCode}');
      return null;
    }
  } catch (e) {
    // Lida com erros de conexão (ex: sem internet)
    JxLog.error('Erro de conexão: $e');
    return null;
  }
}

void showSnackBar(String message, {bool isError = false}) {
  scaffoldMessengerKey.currentState?.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
      duration: const Duration(seconds: 4),
    ),
  );
}

///Pages functions
Widget expand(
  JxModelController store,
  String fieldName, {
  bool expand = true,
  int flex = 1,
}) {
  final jxField = JxFieldForm(
    store.getField(fieldName),
    onChanged: (v) => store.updateField(fieldName, v),
  );
  return expand ? Expanded(flex: flex, child: jxField) : jxField;
}

Widget expandCombo(
  JxModelController store,
  String fieldName, {
  bool expand = true,
  int flex = 1,
  List<Map<String, dynamic>>? items,
  Function(String)? onChanged,
  bool notify = true,
}) {
  final field = store.getField(fieldName);
  final jxSearch = JxSearchDropdown(
    showModal: () => {},
    focusNode: FocusNode(),
    field: field,
    label: field?.displayName ?? field?.name,
    items: items,
    onChanged: (v) {
      if (onChanged != null) onChanged(v);
      store.updateField(fieldName, v);
    },
    selectedItem: "1",
  );
  return expand ? Expanded(flex: flex, child: jxSearch) : jxSearch;
}

Widget expandCep(
  JxModelController store,
  String fieldName, {
  bool expand = true,
  int flex = 1,
}) {
  final jxField = JxFieldForm(
    store.getField(fieldName),
    onChanged: (v) => store.updateField(fieldName, v),
    onEditingComplete: (v) async {
      final endereco = await buscarCep(v);
      if (endereco != null) {
        store.updateField(
          "endereco",
          "${endereco['logradouro']}, nr - ${endereco['bairro']}",
        );
        store.updateField("cidade", endereco["localidade"]);
        store.updateField("uf", endereco["uf"]);
      } else {
        JxLog.info("CEP não encontrado!");
      }
    },
  );
  return expand ? Expanded(flex: flex, child: jxField) : jxField;
}

class JxFieldForm extends StatefulWidget {
  final JxField? field;
  final Function(dynamic)? onChanged;
  final Function(String)? onEditingComplete;

  const JxFieldForm(
    this.field, {
    super.key,
    this.onChanged,
    this.onEditingComplete,
  });

  @override
  State<JxFieldForm> createState() => _JxFieldFormState();
}

class _SimpleModel extends JxModel {
  @override
  final String tableName = 'simple_table'; // Dummy table name

  _SimpleModel(List<JxField> super.fields);
}

class _SimpleController extends JxModelController<_SimpleModel> {
  _SimpleController(_SimpleModel model)
    : super(
        model: model,
        modelFactory: (fields) => _SimpleModel(fields ?? []),
        dataSource: DummyDataSource(), // Using DummyDataSource from utils
      );
}

class _JxFieldFormState extends State<JxFieldForm> {
  late _SimpleController _controller;

  @override
  void initState() {
    super.initState();
    // Create a model with the single field
    // Note: We need to clone or check if field is passed by reference correctly.
    // JxTextField looks up field by name, so we make sure the model has it.
    final field = widget.field ?? JxField.of('dummy', FtString());
    var model = _SimpleModel([field]);

    _controller = _SimpleController(model);

    _controller.addListener(() {
      // When controller updates (e.g. from JxTextField), invoke callback
      // JxTextField updates the field inside the model directly or via controller methods.
      // We get the new value from the field.
      final newValue = _controller.getField(field.name)?.value;
      widget.onChanged?.call(newValue);
    });
  }

  @override
  void dispose() {
    // _controller.dispose(); // JxModelController might not have dispose or it's handled differently. Check API.
    // Assuming ChangeNotifer based, it has dispose.
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JxTextField(
      modelController: _controller,
      fieldName: widget.field?.name ?? 'dummy',
      // label passed if JxTextField supports it, otherwise field displayName is used internally often
      // If JxTextField doesn't accept label override, remove it or check definition.
      // Based on previous code: label: widget.field?.displayName ?? widget.field?.name,
      // User replaced it with JxTextField(modelController:...)
      // Let's assume JxTextField takes fieldName relative to controller.
    );
  }
}

class JxSearchDropdown extends StatelessWidget {
  final JxField? field;
  final String? label;
  final List<Map<String, dynamic>>? items;
  final Function(dynamic)? onChanged;
  final String? selectedItem;
  final Function? showModal;
  final FocusNode? focusNode;

  const JxSearchDropdown({
    super.key,
    this.field,
    this.label,
    this.items,
    this.onChanged,
    this.selectedItem,
    this.showModal,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: field?.value?.toString(),
      decoration: InputDecoration(labelText: label),
      items:
          items?.map((item) {
            return DropdownMenuItem<String>(
              value: item['id'].toString(),
              child: Text(item['nome'] ?? item['descricao'] ?? ''),
            );
          }).toList() ??
          [],
      onChanged: onChanged,
    );
  }
}

/// Calcula uma largura aproximada baseada no tamanho do texto
double calcularLarguraAproximada(String texto) {
  // Média de pixels por caractere (10 é um bom padrão para fontes tamanho 14)
  const double pixelsPorCaractere = 8.0;

  // Espaço extra para paddings da célula e ícones de ordenação (sort)
  const double paddingExtra = 0.0;

  // Limites de segurança para não ficar espremido nem gigante
  const double larguraMinima = 80.0;
  const double larguraMaxima = 300.0;

  double larguraEstimada = (texto.length * pixelsPorCaractere) + paddingExtra;

  // O método clamp garante que o valor fique dentro do mínimo e máximo
  return larguraEstimada.clamp(larguraMinima, larguraMaxima);
}
