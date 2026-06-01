import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_saver/file_saver.dart'; // [NEW] Para Web/Desktop Download
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:jxlog/log.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:universal_html/html.dart' as html;

class LeituraAguaReportController {
  Future<List<dynamic>> fetchData(int mes, int ano, int? condominioId) async {
    var query = Supabase.instance.client
        .from('relatorio_agua_view')
        .select()
        .eq('mes', mes)
        .eq('ano', ano);

    if (condominioId != null) {
      query = query.eq('condominio_id', condominioId);
    }

    return await query
        .order('quadra', ascending: true)
        .order('numero_lote', ascending: true);
  }

  // [NEW] Gerar String HTML (Sem abrir)
  Future<String> generateHtml(
    int mes,
    int ano, {
    int? condominioId,
    String? nomeCondominio,
  }) async {
    final List<dynamic> data = await fetchData(mes, ano, condominioId);
    if (data.isEmpty) return '';

    // Totais
    int totalLigacoes = data.length;
    int totalConsumo = 0;
    double totalFaturamento = 0.0;

    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    StringBuffer rowsHtml = StringBuffer();

    for (var row in data) {
      final consumo = (row['consumo'] as num?)?.toInt() ?? 0;
      final valor = (row['valor_a_pagar'] as num?)?.toDouble() ?? 0.0;

      totalConsumo += consumo;
      totalFaturamento += valor;

      rowsHtml.write('''
           <tr>
             <td>${row['quadra'] ?? ''}</td>
             <td>${row['numero_lote'] ?? ''}</td>
             <td>${row['nome_responsavel'] ?? ''}</td>
             <td class="num">${row['leitura_anterior'] ?? ''}</td>
             <td class="num">${row['leitura_atual'] ?? ''}</td>
             <td class="num">$consumo</td>
             <td class="num">${row['excesso_m3'] ?? 0}</td>
             <td class="num text-bold">${currency.format(valor)}</td>
           </tr>
         ''');
    }

    final titulo = nomeCondominio != null
        ? 'Relatório de Consumo - $nomeCondominio <br> <span style="font-size:16px">$mes/$ano</span>'
        : 'Relatório de Consumo de Água - $mes/$ano';

    return '''
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <title>Relatório $mes/$ano</title>
  <style>
    body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; font-size: 14px; }
    h1 { text-align: center; margin-bottom: 25px; color: #333; }
    table { width: 100%; border-collapse: collapse; box-shadow: 0 2px 5px rgba(0,0,0,0.1); }
    th, td { border: 1px solid #ddd; padding: 10px 12px; text-align: left; }
    th { background-color: #4a90e2; color: white; text-align: center; font-weight: 600; }
    tr:nth-child(even) { background-color: #f9f9f9; }
    tr:hover { background-color: #f1f1f1; }
    tr:nth-child(odd) { background-color: #e6e6e6; }
    .num { text-align: right; }
    .text-bold { font-weight: bold; }
    .footer { 
       margin-top: 30px; 
       background-color: #4a90e2; 
       color: white; 
       padding: 15px; 
       display: flex; 
       justify-content: space-between;
       font-weight: bold;
       font-size: 16px;
       border-radius: 4px;
    }
    .footer-item { border-right: 1px solid rgba(255,255,255,0.3); padding: 0 20px; }
    .footer-item:last-child { border-right: none; }
    @media print {
      body { font-size: 12px; }
      .footer { page-break-inside: avoid; }
    }
  </style>
</head>
<body>

  <h1>$titulo</h1>

  <table>
    <thead>
      <tr>
        <th>Quadra</th>
        <th>Lote</th>
        <th>Nome</th>
        <th>Leitura Ant.</th>
        <th>Leitura Atual</th>
        <th>Consumo</th>
        <th>Excesso</th>
        <th>Valor</th>
      </tr>
    </thead>
    <tbody>
      ${rowsHtml.toString()}
    </tbody>
  </table>
  
  <div class="footer">
     <div class="footer-item">LIGAÇÕES: $totalLigacoes</div>
     <div class="footer-item">CONSUMO: $totalConsumo m³</div>
     <div class="footer-item">TOTAL: ${currency.format(totalFaturamento)}</div>
  </div>

</body>
</html>
      ''';
  }

  Future<void> exportarRelatorioMensal(
    int mes,
    int ano, {
    int? condominioId,
    String? nomeCondominio,
  }) async {
    try {
      // 1. Buscar dados
      final List<dynamic> data = await fetchData(mes, ano, condominioId);

      if (data.isEmpty) {
        JxLog.info('Nenhum dado encontrado para exportação.');
        return;
      }

      // 2. Montar CSV
      List<List<dynamic>> rows = [];
      rows.add([
        "Quadra",
        "Lote",
        "Nome",
        "Leitura Ant.",
        "Leitura Atual",
        "Consumo",
        "Excesso",
        "Valor",
      ]);

      final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

      for (var row in data) {
        rows.add([
          row['quadra'],
          row['numero_lote'],
          row['nome_responsavel'],
          row['leitura_anterior'],
          row['leitura_atual'],
          row['consumo'],
          row['excesso_m3'],
          currency.format(row['valor_a_pagar'] ?? 0),
        ]);
      }

      String csvData = const ListToCsvConverter(
        fieldDelimiter: ';',
      ).convert(rows);

      // Adicionar BOM para Excel reconhecer acentos UTF-8
      final List<int> bites = [0xEF, 0xBB, 0xBF, ...utf8.encode(csvData)];

      // 3. Salvar (WEB: Inicia o download; Mobile: Salva em Downloads)
      final fileName =
          "Relatorio_Agua_${nomeCondominio?.replaceAll(' ', '_') ?? ''}_${mes}_$ano";

      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: Uint8List.fromList(bites),
        mimeType: MimeType.csv,
      );

      JxLog.info("Download iniciado: $fileName.csv");
    } catch (e) {
      JxLog.error('Erro na exportação: $e');
    }
  }

  // [NEW] Visualizar em HTML
  Future<void> visualizarRelatorioHtml(
    int mes,
    int ano, {
    int? condominioId,
    String? nomeCondominio,
  }) async {
    try {
      String htmlContent = await generateHtml(
        mes,
        ano,
        condominioId: condominioId,
        nomeCondominio: nomeCondominio,
      );
      if (htmlContent.isEmpty) {
        JxLog.info('Nenhum dado para visualizar.');
        return;
      }

      // Launch HTML using Blob (Web Friendly)
      final blob = html.Blob([htmlContent], 'text/html');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.window.open(url, '_blank');
    } catch (e) {
      JxLog.error('Erro ao gerar HTML: $e');
    }
  }

  Future<void> exportarExcelMensal(
    int mes,
    int ano, {
    int? condominioId,
    String? nomeCondominio,
  }) async {
    try {
      // 1. Buscar dados
      final List<dynamic> data = await fetchData(mes, ano, condominioId);

      if (data.isEmpty) {
        JxLog.info('Nenhum dado para exportar.');
        return;
      }

      // 2. Criar o Objeto Excel
      var excel = Excel.createExcel();

      // Renomeia a aba padrão
      String sheetName = 'Consumo $mes-$ano';
      excel.rename('Sheet1', sheetName);
      Sheet sheet = excel[sheetName];

      // Definição de Estilos
      CellStyle titleStyle = CellStyle(
        bold: true,
        fontSize: 14,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        fontColorHex: ExcelColor.fromHexString("#FFFFFF"),
        backgroundColorHex: ExcelColor.fromHexString("#2c3e50"), // Azul Escuro
      );

      CellStyle headerStyle = CellStyle(
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
        fontColorHex: ExcelColor.fromHexString("#FFFFFF"),
        backgroundColorHex: ExcelColor.fromHexString("#4a90e2"), // Azul Claro
      );

      CellStyle dataStyle = CellStyle(
        horizontalAlign: HorizontalAlign.Left,
        verticalAlign: VerticalAlign.Center,
      );

      CellStyle numberStyle = CellStyle(
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );

      CellStyle currencyStyle = CellStyle(
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
      );

      CellStyle footerStyle = CellStyle(
        bold: true,
        horizontalAlign: HorizontalAlign.Right,
        verticalAlign: VerticalAlign.Center,
        fontColorHex: ExcelColor.fromHexString("#FFFFFF"),
        backgroundColorHex: ExcelColor.fromHexString("#4a90e2"), // Azul Claro
      );

      // --- TÍTULO ---
      // Mescla as primeiras colunas para o título
      sheet.merge(CellIndex.indexByString("A1"), CellIndex.indexByString("H1"));

      var titleCell = sheet.cell(CellIndex.indexByString("A1"));
      titleCell.value = TextCellValue(
        'RELATÓRIO DE CONSUMO - ${nomeCondominio?.toUpperCase() ?? 'CONDOMÍNIO'} - $mes/$ano',
      );
      titleCell.cellStyle = titleStyle;

      // --- CABEÇALHO ---
      List<String> headerStrings = [
        "Quadra",
        "Lote",
        "Responsável",
        "Leitura Ant.",
        "Leitura Atual",
        "Consumo (m³)",
        "Excesso (m³)",
        "Valor (R\$)",
      ];

      // Inserir Cabeçalho na Linha 2 (índice 1)
      for (int i = 0; i < headerStrings.length; i++) {
        var cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 1),
        );
        cell.value = TextCellValue(headerStrings[i]);
        cell.cellStyle = headerStyle;
      }

      // --- DADOS ---
      int currentRow = 2; // Começa na linha 3 (índice 2)

      int totalLigacoes = 0;
      int totalConsumo = 0;
      int totalExcesso = 0;
      double totalFaturamento = 0.0;

      for (var row in data) {
        int consumo = (row['consumo'] as num?)?.toInt() ?? 0;
        int excesso = (row['excesso_m3'] as num?)?.toInt() ?? 0;
        double valor = (row['valor_a_pagar'] as num?)?.toDouble() ?? 0.0;

        totalLigacoes++;
        totalConsumo += consumo;
        totalExcesso += excesso;
        totalFaturamento += valor;

        // Quadra
        var c1 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow),
        );
        c1.value = IntCellValue(row['quadra'] ?? 0);
        c1.cellStyle =
            numberStyle; // Quadra usually numeric-ish but aligned right looks weird if short based. Keeping right for consistency or left? Let's use DataStyle (Left) for IDs usually unless purely numeric. Code had IntCellValue so let's stick to Right/Number or Center. Examples showed Center/Right. Let's use Center for short numbers? Or Right.
        c1.cellStyle = CellStyle(
          horizontalAlign: HorizontalAlign.Center,
          verticalAlign: VerticalAlign.Center,
        );

        // Lote
        var c2 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: currentRow),
        );
        c2.value = IntCellValue(row['numero_lote'] ?? 0);
        c2.cellStyle = CellStyle(
          horizontalAlign: HorizontalAlign.Center,
          verticalAlign: VerticalAlign.Center,
        );

        // Nome
        var c3 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: currentRow),
        );
        c3.value = TextCellValue(row['nome_responsavel'] ?? '');
        c3.cellStyle = dataStyle;

        // Leitura Ant
        var c4 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: currentRow),
        );
        if (row['leitura_anterior'] != null) {
          c4.value = IntCellValue(row['leitura_anterior']);
        }
        c4.cellStyle = numberStyle;

        // Leitura Atual
        var c5 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: currentRow),
        );
        if (row['leitura_atual'] != null) {
          c5.value = IntCellValue(row['leitura_atual']);
        }
        c5.cellStyle = numberStyle;

        // Consumo
        var c6 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: currentRow),
        );
        c6.value = IntCellValue(consumo);
        c6.cellStyle = numberStyle;

        // Excesso
        var c7 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: currentRow),
        );
        c7.value = IntCellValue(excesso);
        c7.cellStyle = numberStyle;

        // Valor
        var c8 = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: currentRow),
        );
        c8.value = DoubleCellValue(valor);
        c8.cellStyle = currencyStyle;

        currentRow++;
      }

      // --- RODAPÉ (TOTAIS) ---
      // Linha de Totais

      // Label "Totais"
      sheet.merge(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow),
        CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: currentRow),
      );
      var footerLabel = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: currentRow),
      );
      footerLabel.value = TextCellValue("TOTAIS ($totalLigacoes ligações)");
      footerLabel.cellStyle =
          footerStyle; // Will apply to first cell. Merged cells properties can be tricky in some libs, but usually style of top-left applies.

      // Apply style to merged cells? Usually need to apply to all or just top-left.
      // Let's ensure the row background is consistent if possible, but for now simple merge.

      // Consumo Total
      var footerConsumo = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: currentRow),
      );
      footerConsumo.value = IntCellValue(totalConsumo);
      footerConsumo.cellStyle = footerStyle;

      // Excesso Total
      var footerExcesso = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: currentRow),
      );
      footerExcesso.value = IntCellValue(totalExcesso);
      footerExcesso.cellStyle = footerStyle;

      // Valor Total
      var footerValor = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: currentRow),
      );
      footerValor.value = DoubleCellValue(totalFaturamento);
      footerValor.cellStyle = footerStyle;

      // Ajuste de Largura das Colunas (Aproximado)
      sheet.setColumnWidth(0, 10); // Quadra
      sheet.setColumnWidth(1, 10); // Lote
      sheet.setColumnWidth(2, 40); // Nome
      sheet.setColumnWidth(3, 12); // Lei Ant
      sheet.setColumnWidth(4, 12); // Lei Atu
      sheet.setColumnWidth(5, 12); // Consumo
      sheet.setColumnWidth(6, 12); // Excesso
      sheet.setColumnWidth(7, 15); // Valor

      // 7. Salvar (Web Download)
      var fileBytes = excel.save();
      if (fileBytes == null) return;

      final fileName =
          "Relatorio_Agua_${nomeCondominio?.replaceAll(' ', '_') ?? ''}_${mes}_$ano";

      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: Uint8List.fromList(fileBytes),
        mimeType: MimeType.microsoftExcel,
      );

      JxLog.info("Download Excel iniciado: $fileName.xlsx");
    } catch (e) {
      JxLog.error('Erro ao gerar Excel: $e');
    }
  }
}
