import 'package:flutter/material.dart';
import 'package:gci/core/controllers/generic_controller.dart';

import 'package:gci/core/utils/funcs.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:gci/modules/leitura/data/leitura_view_model.dart';
import 'package:gci/modules/leitura/services/leitura_agua_bill_service.dart';
import 'package:gci/modules/leitura/ui/pages/relatorio_leitura_page.dart';
import 'package:gci/modules/leitura/ui/dialogs/edit_leitura_dialog.dart';
import 'package:get_it/get_it.dart';

import 'package:jxwidgets/jxwidgets.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:gci/core/ui/pages/base_page.dart';

class ConLeitura extends StatefulWidget {
  const ConLeitura({super.key});

  @override
  State<ConLeitura> createState() => _ConLeituraState();
}

class _ConLeituraState extends State<ConLeitura> {
  final _controller = GenericController<LeituraViewModel>(
    LeituraViewModel(),
    (f) => LeituraViewModel(),
    writeTableName: 'leituras',
  );

  final _gridController = JxTableGridController();
  final _profile = GetIt.instance.get<ProfileService>();

  late int selectedYear;
  late int selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    selectedYear = now.year;
    selectedMonth = now.month;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchData();
    });
  }

  Future<void> _fetchData() async {
    final condominioId = _profile.condominioId;
    if (condominioId == null) return;

    _controller.setSqlFilter([
      FilterExpress(
        fieldName: 'condominio_id',
        operator: FilterOperator.equal,
        value: condominioId,
      ),
      FilterExpress(
        fieldName: 'ano',
        operator: FilterOperator.equal,
        value: selectedYear,
      ),
      FilterExpress(
        fieldName: 'mes',
        operator: FilterOperator.equal,
        value: selectedMonth,
      ),
    ]);

    await _controller.fetchData();
  }

  void _openEditDialog(Map<String, dynamic> leitura) {
    showDialog(
      context: context,
      builder: (context) => EditLeituraDialog(
        leitura: leitura,
        onSave: (newValue) async {
          final id = leitura['id'];
          await _controller.saveData(id.toString(), {
            'atual': newValue,
            'editado': true,
          });
          await _controller.refresh();
        },
      ),
    );
  }

  Future<void> _generateReport() async {
    final selectedId = await _gridController.getValue("id");
    List<LeituraViewModel> leiturasToPrint = [];

    if (selectedId != null) {
      final record = _controller.data.firstWhere(
        (e) => e['id'].toString() == selectedId.toString(),
        orElse: () => {},
      );
      if (record.isNotEmpty) {
        final json = Map<String, dynamic>.from(record);
        leiturasToPrint.add(_mapToViewModel(json));
      }
    } else {
      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Imprimir em Lote?"),
          content: Text(
            "Deseja gerar boletos para TODAS as ${_controller.data.length} leituras listadas?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancelar"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Gerar"),
            ),
          ],
        ),
      );

      if (confirm == true) {
        leiturasToPrint = _controller.data
            .map((l) => _mapToViewModel(l))
            .toList();
      } else {
        return;
      }
    }

    if (leiturasToPrint.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Nenhuma leitura para gerar.")),
        );
      }
      return;
    }

    if (mounted) {
      await LeituraAguaBillService().generateAndPrintBill(
        leituras: leiturasToPrint,
        condominioNome: _profile.condominioNome ?? "Condomínio",
        condominioLogradouro: _profile.condominioEndereco,
      );
    }
  }

  LeituraViewModel _mapToViewModel(Map<String, dynamic> json) {
    final model = LeituraViewModel();
    model.id = int.tryParse(json['id'].toString());
    model.loteId = int.tryParse(json['lote_id'].toString());
    model.mes = int.tryParse(json['mes'].toString());
    model.ano = int.tryParse(json['ano'].toString());
    model.atual = double.tryParse(json['atual'].toString());
    model.anterior = double.tryParse(json['anterior'].toString());
    model.excesso = double.tryParse(json['excesso'].toString());
    if (json['numero_hidrometro'] != null) {
      model.numeroHidrometro = json['numero_hidrometro'].toString();
    }
    if (json['nome_responsavel'] != null) {
      model.nomeResponsavel = json['nome_responsavel'].toString();
    }
    model.excesso = double.tryParse(json['excesso'].toString());
    model.valorAPagar = double.tryParse(json['valor_a_pagar'].toString());
    if (json['endereco_resumo'] != null) {
      model.enderecoResumo = json['endereco_resumo'].toString();
    }
    return model;
  }

  Future<void> _viewReportHtml() async {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RelatorioLeituraPage(
          mes: selectedMonth,
          ano: selectedYear,
          condominioId: _profile.condominioId,
          nomeCondominio: _profile.condominioNome,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Consulta de Leituras',
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                const Icon(Icons.filter_list, color: Colors.grey),
                const SizedBox(width: 12),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedYear,
                    items: List.generate(5, (i) => DateTime.now().year - i)
                        .map(
                          (y) => DropdownMenuItem(
                            value: y,
                            child: Text(
                              "$y",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => selectedYear = v);
                        _fetchData();
                      }
                    },
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  "/",
                  style: TextStyle(color: Colors.grey, fontSize: 20),
                ),
                const SizedBox(width: 8),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedMonth,
                    items: List.generate(12, (i) => i + 1)
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              _monthName(m),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => selectedMonth = v);
                        _fetchData();
                      }
                    },
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _fetchData,
                  tooltip: 'Atualizar',
                ),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, child) {
                // Sincronizar campos
                for (var row in _controller.data) {
                  for (var field in _controller.fields ?? []) {
                    if (!row.containsKey(field.name)) {
                      row[field.name] = null;
                    }
                  }
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          const Text(
                            'Leituras e Consumos',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            icon: const Icon(JxIcon.file_invoice),
                            label: const Text('Boleto'),
                            onPressed: _generateReport,
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.print),
                            label: const Text('Relatório'),
                            onPressed: _viewReportHtml,
                          ),
                          IconButton(
                            tooltip: 'Editar',
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () async {
                              final selectedId = await _gridController.getValue("id");
                              if (selectedId == null) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Selecione um item"),
                                    ),
                                  );
                                }
                                return;
                              }

                              final record = _controller.data.firstWhere(
                                (e) => e['id'].toString() == selectedId.toString(),
                                orElse: () => {},
                              );

                              if (record.isNotEmpty && context.mounted) {
                                _openEditDialog(record);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: JxTableGrid(
                        autoFit: false,
                        columns: _fieldsToColumns(_controller.fields ?? []),
                        data: _controller.data,
                        controller: _gridController,
                        sensitiveActive: _profile.lgpdActive,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  double _larguraFinal(JxField f) {
    final String tituloColuna = f.displayName ?? f.name;
    return (f.size == 0)
        ? calcularLarguraAproximada(tituloColuna)
        : f.size.toDouble();
  }

  List<JxColumn> _fieldsToColumns(List<JxField> fields) {
    return fields
        .where((field) => _isFieldVisible(field))
        .map((f) {
          final colType = _mapColumnType(f.type);
          return JxColumn(
            title: f.displayName ?? f.name,
            field: f.name,
            type: colType,
            sensitive: f.sensitive,
            width: _larguraFinal(f),
            alignment: colType == JxColumnType.currency
                ? TextAlign.right
                : f.align,
          );
        })
        .toList();
  }

  bool _isFieldVisible(JxField field) {
    return (field.dbName.toLowerCase() == "id" ||
        (field.visible && field.gridVisible));
  }

  JxColumnType _mapColumnType(FieldType type) {
    switch (type) {
      case FtPeso():
      case FtAltura():
      case FtIof():
        return JxColumnType.number;
      case FtKM():
        return JxColumnType.number;
      case FtInteger():
        return JxColumnType.number;
      case FtTemperatura():
        return JxColumnType.number;
      case FtDouble():
        return JxColumnType.number;
      case FtMoney():
        return JxColumnType.currency;
      case FtDateTime():
        return JxColumnType.dateTime;
      case FtDate():
      case FtValidadeCartao():
        return JxColumnType.date;
      case FtTelefone():
        return JxColumnType.phone;
      case FtCpf():
        return JxColumnType.cpf;
      case FtCnpj():
        return JxColumnType.cnpj;
      case FtCpfCnpj():
        return JxColumnType.cpfCnpj;
      case FtBool():
        return JxColumnType.boolean;
      case FtList():
        return JxColumnType.text;
      case FtUf():
        return JxColumnType.upperCase;
      default:
        return JxColumnType.text;
    }
  }

  String _monthName(int m) {
    const list = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    return list[m - 1];
  }
}
