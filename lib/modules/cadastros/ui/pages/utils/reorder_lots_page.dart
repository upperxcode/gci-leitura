import 'package:flutter/material.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci_common/models/lote_model.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxwidgets/widgets/buttons/jx_button_type.dart';
import 'package:jxwidgets/widgets/buttons/jx_elevated_button.dart';
import 'package:jxwidgets/widgets/core/filter_express.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:gci/core/ui/pages/base_page.dart';

class ReorderLotsPage extends StatefulWidget {
  const ReorderLotsPage({super.key});

  @override
  State<ReorderLotsPage> createState() => _ReorderLotsPageState();
}

class _ReorderLotsPageState extends State<ReorderLotsPage> {
  final _controller = getController<LoteModel>();

  bool _allCondo = true;
  String? _quadra;
  bool _isProcessing = false;
  double _progress = 0;
  String _statusMessage = 'Aguardando início...';

  Future<void> _startReordering() async {
    setState(() {
      _isProcessing = true;
      _progress = 0;
      _statusMessage = 'Buscando lotes...';
    });

    try {
      // 1. Fetch Lots
      final List<FilterExpress> filters = [];
      if (!_allCondo && _quadra != null && _quadra!.isNotEmpty) {
        filters.add(
          FilterExpress(
            fieldName: 'quadra',
            operator: FilterOperator.equal,
            value: int.tryParse(_quadra!) ?? _quadra!,
          ),
        );
      }

      final lots = await _controller.getRecords(
        filters.isEmpty ? null : filters.first,
      );
      // Note: getRecords currently only takes one filter in SupabaseController.
      // But we can use setSqlFilter + fetchData if we need more,
      // or just trust that condominio_id is auto-injected.

      if (lots.isEmpty) {
        setState(() {
          _statusMessage =
              'Nenhum lote encontrado para os critérios selecionados.';
          _isProcessing = false;
        });
        return;
      }

      // 2. Sort Lots
      // Quadra (descen) then Numero (asc) is common, but user asked "baseada na quadra e número".
      // Assuming ASC for both as default.
      lots.sort((a, b) {
        final qA = a['quadra'] ?? 0;
        final qB = b['quadra'] ?? 0;
        if (qA != qB) return qA.compareTo(qB);

        final nA = a['numero_lote'] ?? 0;
        final nB = b['numero_lote'] ?? 0;
        return nA.compareTo(nB);
      });

      setState(() {
        _statusMessage = 'Reordenando ${lots.length} lotes...';
      });

      // 3. Update ordem_leitura
      int count = 0;
      for (int i = 0; i < lots.length; i++) {
        final lot = lots[i];
        final currentOrder = lot['ordem_leitura'];
        final newOrder = i + 1;

        if (currentOrder != newOrder) {
          // Update only if changed
          await _controller.saveData(lot['id'].toString(), {
            'ordem_leitura': newOrder,
          });
          count++;
        }

        setState(() {
          _progress = (i + 1) / lots.length;
        });
      }

      setState(() {
        _statusMessage =
            'Sucesso! $count lotes atualizados de ${lots.length} verificados.';
        _isProcessing = false;
      });
    } catch (e) {
      JxLog.error('Erro ao reordenar lotes: $e');
      setState(() {
        _statusMessage = 'Erro: $e';
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Reordenar Leituras',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Esta ferramenta renumera a "Ordem de Leitura" dos lotes seguindo a sequência lógica de Quadra e Número.',
              style: JxTextStyle.get(context, size: 16),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Todo o Condomínio'),
                      subtitle: const Text(
                        'Reordenar todas as unidades deste condomínio',
                      ),
                      value: _allCondo,
                      onChanged: _isProcessing
                          ? null
                          : (val) {
                              setState(() => _allCondo = val);
                            },
                    ),
                    if (!_allCondo) ...[
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'Quadra / Bloco Específico',
                            hintText: 'Ex: 10 ou A',
                          ),
                          onChanged: (val) => _quadra = val,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (_isProcessing) ...[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  '${(_progress * 100).toStringAsFixed(0)}%',
                  style: JxTextStyle.get(context, isBold: true),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Center(
              child: Text(
                _statusMessage,
                textAlign: TextAlign.center,
                style: JxTextStyle.get(context, color: Colors.grey[700]),
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: JxElevatedButton(
                onPressed: _isProcessing ? null : _startReordering,
                buttonType: JxButtonType.primary,
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 32.0,
                    vertical: 12.0,
                  ),
                  child: Text('INICIAR REORDENAMENTO'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
