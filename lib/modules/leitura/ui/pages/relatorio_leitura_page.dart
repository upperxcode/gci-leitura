import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gci/modules/leitura/reports/leitura_agua_report.dart';
import 'package:jxlog/log.dart';
import 'package:gci/core/ui/web_ui_shim.dart';
import 'package:gci/core/ui/pages/base_page.dart';

class RelatorioLeituraPage extends StatefulWidget {
  final int mes;
  final int ano;
  final int? condominioId;
  final String? nomeCondominio;

  const RelatorioLeituraPage({
    super.key,
    required this.mes,
    required this.ano,
    this.condominioId,
    this.nomeCondominio,
  });

  @override
  State<RelatorioLeituraPage> createState() => _RelatorioLeituraPageState();
}

class _RelatorioLeituraPageState extends State<RelatorioLeituraPage> {
  late LeituraAguaReportController _controller;
  String? _htmlContent;
  bool _loading = true;
  final String _viewId = 'report-html-${DateTime.now().millisecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    _controller = LeituraAguaReportController();
    _loadReport();
  }

  Future<void> _loadReport() async {
    try {
      final reportHtml = await _controller.generateHtml(
        widget.mes,
        widget.ano,
        condominioId: widget.condominioId,
        nomeCondominio: widget.nomeCondominio,
      );

      setState(() {
        _htmlContent = reportHtml;
        _loading = false;
      });

      if (kIsWeb && _htmlContent != null && _htmlContent!.isNotEmpty) {
        registerWebHtmlView(_viewId, _htmlContent!);
      }
    } catch (e) {
      JxLog.error('Erro ao carregar relatório: $e');
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Relatório ${widget.mes}/${widget.ano}',
      body: Column(
        children: [
          // Actions Toolbar
          Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    "Exportar:",
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Exportar CSV',
                    icon: const Icon(Icons.table_chart),
                    onPressed: () async {
                      await _controller.exportarRelatorioMensal(
                        widget.mes,
                        widget.ano,
                        condominioId: widget.condominioId,
                        nomeCondominio: widget.nomeCondominio ?? 'Condominio',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'CSV exportado! Verifique downloads.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'Exportar Excel',
                    icon: const Icon(Icons.grid_on),
                    onPressed: () async {
                      await _controller.exportarExcelMensal(
                        widget.mes,
                        widget.ano,
                        condominioId: widget.condominioId,
                        nomeCondominio: widget.nomeCondominio ?? 'Condominio',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Excel exportado! Verifique downloads.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'Exportar PDF / Imprimir',
                    icon: const Icon(Icons.print),
                    onPressed: () {
                      _controller.visualizarRelatorioHtml(
                        widget.mes,
                        widget.ano,
                        condominioId: widget.condominioId,
                        nomeCondominio: widget.nomeCondominio,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Content
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _htmlContent == null || _htmlContent!.isEmpty
                ? const Center(child: Text('Nenhum dado encontrado'))
                : kIsWeb
                ? HtmlElementView(viewType: _viewId)
                : const Center(
                    child: Text('Visualização disponível apenas na Web'),
                  ),
          ),
        ],
      ),
    );
  }
}
