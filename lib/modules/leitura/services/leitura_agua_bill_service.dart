import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:gci/modules/leitura/data/leitura_view_model.dart';
import 'package:jxlog/log.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class LeituraAguaBillService {
  // Cache do Logo carregado
  Uint8List? _cachedLogo;

  Future<void> generateAndPrintBill({
    required List<LeituraViewModel> leituras,
    required String condominioNome,
    required String condominioLogradouro,
  }) async {
    // 1. Carregar logo uma vez
    if (_cachedLogo == null) {
      try {
        final logoBytes = await rootBundle.load('assets/icon/icon.png');
        _cachedLogo = logoBytes.buffer.asUint8List();
      } catch (e) {
        JxLog.error("Erro ao carregar logo: $e");
      }
    }

    final pdf = pw.Document();
    final dateFormat = DateFormat('dd/MM/yyyy');
    final now = DateTime.now();
    final imageLogo = _cachedLogo != null ? pw.MemoryImage(_cachedLogo!) : null;

    // Gerar páginas para cada leitura
    for (var leitura in leituras) {
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5.landscape,
          margin: const pw.EdgeInsets.all(10 * PdfPageFormat.mm),
          build: (pw.Context context) {
            return _buildPageLayout(
              leitura,
              condominioNome,
              condominioLogradouro,
              dateFormat,
              now,
              imageLogo,
            );
          },
        ),
      );
    }

    // Navegador/Impressão
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: leituras.length == 1
          ? 'Fatura_${leituras.first.loteId}_${leituras.first.mes}'
          : 'Faturas_Lote_${leituras.first.mes}_${leituras.first.ano}',
    );
  }

  pw.Widget _buildPageLayout(
    LeituraViewModel leitura,
    String condominioNome,
    String condominioLogradouro,
    DateFormat dateFormat,
    DateTime now,
    pw.MemoryImage? imageLogo,
  ) {
    // ESTILOS GERAIS
    final styleBold = pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      fontSize: 10,
    );
    final styleNormal = const pw.TextStyle(fontSize: 10);
    final styleTitle = pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      fontSize: 14,
    );
    final styleTotal = pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      fontSize: 12,
    );

    // Borda padrão
    final border = pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.black, width: 1),
    );

    // DADOS CALCULADOS
    final consumo = (leitura.atual ?? 0) - (leitura.anterior ?? 0);
    final consumoReal = consumo < 0 ? 0 : consumo;

    // VALORES DO BANCO (Previsão de uso de campos calculados na View)
    final valorTotal = leitura.valorAPagar ?? 0.0;
    final valorFormatado = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
    ).format(valorTotal);

    final consumoExcedente =
        leitura.excesso ?? 0; // Excesso já calculado na view

    // Endereço Resumido (Quadra/Lote)
    final enderecoUnidade = leitura.enderecoResumo ?? "---";

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        // --- CABEÇALHO ---
        pw.Container(
          decoration: border,
          padding: const pw.EdgeInsets.all(5),
          margin: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Row(
            children: [
              // Logo
              pw.Container(
                width: 70,
                height: 70,
                alignment: pw.Alignment.center,
                decoration: const pw.BoxDecoration(
                  border: pw.Border(right: pw.BorderSide()),
                ),
                child: imageLogo != null
                    ? pw.Image(imageLogo, width: 60, height: 60)
                    : pw.Text("LOGO"),
              ),
              // Texto Central
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 5),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(right: pw.BorderSide()),
                  ),
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text(
                        "Condomínio Fazenda Real I/ II Residence",
                        style: styleBold,
                        textAlign: pw.TextAlign.center,
                      ),
                      pw.Text("Macaíba/ Rn", style: styleNormal),
                      pw.Text("CNPJ: 12.124.162/0001-10", style: styleNormal),
                      pw.Text("adm.fazenda1c2@gmail.com", style: styleNormal),
                    ],
                  ),
                ),
              ),
              // Data Direita
              pw.Container(
                width: 120,
                padding: const pw.EdgeInsets.only(left: 5),
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Text("Fatura de Água", style: styleBold),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      "Emitida em:",
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.Text(dateFormat.format(now), style: styleBold),
                  ],
                ),
              ),
            ],
          ),
        ),

        // --- GRID DO CONSUMIDOR ---
        pw.Container(
          decoration: border,
          margin: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Column(
            children: [
              // Linha 1
              pw.Row(
                children: [
                  _cell(
                    flex: 3,
                    label: "Nome do Consumidor:",
                    value: leitura.nomeResponsavel ?? "NÃO IDENTIFICADO",
                    borderRight: true,
                  ),
                  _cell(
                    flex: 1,
                    label: "CPF/CNPJ:",
                    value: "---",
                    borderRight: true,
                    alignCenter: true,
                  ),
                  _cell(
                    flex: 1,
                    label: "Mês/Ref:",
                    value: "${leitura.mes}/${leitura.ano}",
                    alignCenter: true,
                  ),
                ],
              ),
              // Divisor
              pw.Divider(height: 1, thickness: 1),
              // Linha 2
              pw.Row(
                children: [
                  _cell(
                    flex: 3,
                    label: "Logradouro:",
                    value: condominioLogradouro,
                    borderRight: true,
                  ),
                  _cell(
                    flex: 1,
                    label: "Rota:",
                    value: (leitura.loteId ?? 0).toString().padLeft(3, '0'),
                    borderRight: true,
                    alignCenter: true,
                  ),
                  _cell(
                    flex: 1,
                    label: "Nº Ligação:",
                    value: "${leitura.id}",
                    alignCenter: true,
                  ),
                ],
              ),
              // Divisor
              pw.Divider(height: 1, thickness: 1),
              // Linha 3
              pw.Row(
                children: [
                  _cell(
                    flex: 3,
                    label: "Cidade:",
                    value: "Macaíba - RN",
                    borderRight: true,
                  ),
                  _cell(
                    flex: 1,
                    label: "Q/L:",
                    value: enderecoUnidade,
                    borderRight: true,
                    alignCenter: true,
                  ),
                  _cell(flex: 1, label: "", value: "", alignCenter: true),
                ],
              ),
            ],
          ),
        ),

        // --- ECO / HIDRO ---
        pw.Container(
          decoration: border,
          margin: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Row(
            children: [
              // Eco Box
              pw.Expanded(
                flex: 3,
                child: pw.Container(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(right: pw.BorderSide()),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                    children: [
                      _miniBox("Res", "1"),
                      _createVerticalLine(),
                      _miniBox("Com", "0"),
                      _createVerticalLine(),
                      _miniBox("Total", "1"),
                    ],
                  ),
                ),
              ),
              // Hidro Box
              pw.Expanded(
                flex: 1,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(5),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        "Nº Hidrômetro",
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.Text(
                        leitura.numeroHidrometro ?? "---",
                        style: styleBold,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // --- CORPO (Regras + Itens) ---
        pw.Expanded(
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Lado Esquerdo: Regras / Histórico
              pw.Expanded(
                flex: 5,
                child: pw.Container(
                  decoration: border,
                  margin: const pw.EdgeInsets.only(right: 5),
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Center(
                        child: pw.Text(
                          "Regimento Interno",
                          style: pw.TextStyle(
                            decoration: pw.TextDecoration.underline,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        "Art. 208: O consumo mensal normal (cota básica) é calculado:",
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.Text(
                        "I. Lote até 1.000 m² = 20 m³",
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.Text(
                        "O consumo excedente segue tabela tarifária da CAERN.",
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.SizedBox(height: 20),
                      // Poderia adicionar gráfico aqui usando pw.Chart se necessário
                    ],
                  ),
                ),
              ),
              // Lado Direito: Tabela de Itens
              pw.Expanded(
                flex: 6,
                child: pw.Container(
                  decoration: border,
                  child: pw.Column(
                    children: [
                      pw.Container(
                        color: PdfColors.grey200,
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Row(
                          children: [
                            pw.Expanded(
                              child: pw.Text("Descrição", style: styleBold),
                            ),
                            pw.Text("Valor (R\$)", style: styleBold),
                          ],
                        ),
                      ),
                      pw.Divider(height: 1, thickness: 1),
                      // ITEM 1
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Row(
                          children: [
                            pw.Expanded(
                              child: pw.Text(
                                "Consumo Água (Leitura: $consumoReal m³ | Excesso: $consumoExcedente m³)",
                                style: const pw.TextStyle(fontSize: 8),
                              ),
                            ),
                            pw.Text(valorFormatado),
                          ],
                        ),
                      ),
                      pw.Spacer(),
                      pw.Divider(height: 1, thickness: 1),
                      pw.Container(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text("TOTAL FATURA:", style: styleTitle),
                            pw.Text(valorFormatado, style: styleTitle),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        pw.SizedBox(height: 5),

        // --- RODAPÉ (Leituras) ---
        pw.Container(
          decoration: border,
          padding: const pw.EdgeInsets.all(5),
          height: 60,
          child: pw.Row(
            children: [
              // Vencimento
              pw.Expanded(
                flex: 4,
                child: pw.Container(
                  alignment: pw.Alignment.centerLeft,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(right: pw.BorderSide()),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text(
                        "Vencimento:",
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                      pw.Text(
                        dateFormat.format(now.add(const Duration(days: 10))),
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Leituras
              pw.Expanded(
                flex: 6,
                child: pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 10),
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            "Leitura Anterior: ${leitura.anterior ?? 0}",
                            style: styleTotal,
                          ),
                          pw.Text(
                            "Data: ${dateFormat.format(now)}",
                            style: styleNormal,
                          ),
                        ],
                      ),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            "Leitura Atual: ${leitura.atual ?? 0}",
                            style: styleTotal,
                          ),
                          pw.Text(
                            "Consumo Lido: $consumoReal m³",
                            style: styleBold,
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 2),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.end,
                        children: [
                          pw.Text(
                            "Consumo cobrado: $consumoExcedente m³",
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _cell({
    required int flex,
    required String label,
    required String value,
    bool borderRight = false,
    bool alignCenter = false,
  }) {
    return pw.Expanded(
      flex: flex,
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: borderRight
            ? const pw.BoxDecoration(border: pw.Border(right: pw.BorderSide()))
            : null,
        child: pw.Column(
          crossAxisAlignment: alignCenter
              ? pw.CrossAxisAlignment.center
              : pw.CrossAxisAlignment.start,
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            if (label.isNotEmpty)
              pw.Text(
                label,
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            pw.Text(
              value,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _miniBox(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
        pw.Text(
          value,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
      ],
    );
  }

  pw.Widget _createVerticalLine() {
    return pw.Container(width: 1, height: 20, color: PdfColors.black);
  }
}
