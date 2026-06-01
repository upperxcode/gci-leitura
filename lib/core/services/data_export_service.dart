import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxwidgets/screens/snackbar_message.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Serviço de exportação de dados do grid para CSV e PDF.
class DataExportService {
  /// Exporta os dados visíveis do grid como arquivo CSV.
  static Future<void> exportToCsv({
    required List<Map<String, dynamic>> data,
    required List<String> columnNames,
    required List<String> columnFields,
    String fileName = 'export',
  }) async {
    if (data.isEmpty) {
      SnackMessage.error('Nenhum dado para exportar.');
      return;
    }

    try {
      // Build CSV rows
      final List<List<dynamic>> rows = [];

      // Header
      rows.add(columnNames);

      // Data rows
      for (final row in data) {
        final csvRow = columnFields.map((field) {
          final value = row[field];
          return value?.toString() ?? '';
        }).toList();
        rows.add(csvRow);
      }

      final csv = const ListToCsvConverter().convert(rows);
      final bytes = Uint8List.fromList(csv.codeUnits);

      final timestamp = DateTime.now()
          .toIso8601String()
          .substring(0, 19)
          .replaceAll(':', '-');
      final fullName = '${fileName}_$timestamp';

      await FileSaver.instance.saveFile(
        name: '$fullName.csv',
        bytes: bytes,
        mimeType: MimeType.csv,
      );

      SnackMessage.success(
        'CSV exportado: $fullName.csv (${data.length} registros)',
        seconds: 5,
      );
      JxLog.info('📄 CSV exportado: $fullName.csv');
    } catch (e) {
      JxLog.error('❌ Erro ao exportar CSV: $e');
      SnackMessage.error('Erro ao exportar CSV: $e');
    }
  }

  /// Exporta os dados visíveis do grid como PDF (abre diálogo de impressão).
  static Future<void> exportToPdf({
    required BuildContext context,
    required List<Map<String, dynamic>> data,
    required List<String> columnNames,
    required List<String> columnFields,
    String title = 'Relatório',
  }) async {
    if (data.isEmpty) {
      SnackMessage.error('Nenhum dado para exportar.');
      return;
    }

    try {
      final pdf = pw.Document();

      // Calculate column widths
      final colCount = columnNames.length;
      final colWidths = <int, pw.TableColumnWidth>{};
      for (int i = 0; i < colCount; i++) {
        colWidths[i] = const pw.FlexColumnWidth();
      }

      // Split data into chunks for pages (~30 rows per page)
      const rowsPerPage = 30;
      for (
        int pageStart = 0;
        pageStart < data.length;
        pageStart += rowsPerPage
      ) {
        final pageEnd = (pageStart + rowsPerPage).clamp(0, data.length);
        final pageData = data.sublist(pageStart, pageEnd);

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4.landscape,
            margin: const pw.EdgeInsets.all(20),
            build: (pw.Context ctx) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Title
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Exportado em: ${DateTime.now().toString().substring(0, 19)} • '
                    'Registros: ${data.length}',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey600,
                    ),
                  ),
                  pw.SizedBox(height: 10),

                  // Table
                  pw.TableHelper.fromTextArray(
                    headers: columnNames,
                    data: pageData.map((row) {
                      return columnFields.map((field) {
                        final value = row[field];
                        return value?.toString() ?? '';
                      }).toList();
                    }).toList(),
                    headerStyle: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 8,
                    ),
                    cellStyle: const pw.TextStyle(fontSize: 7),
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColors.grey300,
                    ),
                    cellHeight: 18,
                    columnWidths: colWidths,
                    border: pw.TableBorder.all(color: PdfColors.grey400),
                  ),
                ],
              );
            },
          ),
        );
      }

      // Show print/save dialog
      if (!kIsWeb && Platform.isLinux) {
        // Linux: save directly
        final bytes = await pdf.save();
        final timestamp = DateTime.now()
            .toIso8601String()
            .substring(0, 19)
            .replaceAll(':', '-');
        final fullName = '${title.replaceAll(' ', '_')}_$timestamp';

        await FileSaver.instance.saveFile(
          name: '$fullName.pdf',
          bytes: Uint8List.fromList(bytes),
          mimeType: MimeType.pdf,
        );

        SnackMessage.success('PDF exportado: $fullName.pdf', seconds: 5);
      } else {
        // Mobile/Web: use Printing layout
        await Printing.layoutPdf(onLayout: (format) => pdf.save(), name: title);
      }

      JxLog.info('📋 PDF gerado: $title');
    } catch (e) {
      JxLog.error('❌ Erro ao exportar PDF: $e');
      SnackMessage.error('Erro ao exportar PDF: $e');
    }
  }

  /// Mostra um popup para o usuário escolher o formato de exportação.
  static Future<void> showExportDialog({
    required BuildContext context,
    required List<Map<String, dynamic>> data,
    required List<String> columnNames,
    required List<String> columnFields,
    String title = 'Exportar',
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.file_download, size: 20),
            const SizedBox(width: 8),
            Text('Exportar $title'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${data.length} registros serão exportados.'),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.table_chart, color: Colors.green),
              title: const Text('CSV (Excel)'),
              subtitle: const Text('Tabela editável'),
              onTap: () => Navigator.pop(ctx, 'csv'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: const Text('PDF'),
              subtitle: const Text('Relatório formatado'),
              onTap: () => Navigator.pop(ctx, 'pdf'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    switch (result) {
      case 'csv':
        await exportToCsv(
          data: data,
          columnNames: columnNames,
          columnFields: columnFields,
          fileName: title.replaceAll(' ', '_'),
        );
        break;
      case 'pdf':
        if (!context.mounted) return;
        await exportToPdf(
          context: context,
          data: data,
          columnNames: columnNames,
          columnFields: columnFields,
          title: title,
        );
        break;
    }
  }
}
