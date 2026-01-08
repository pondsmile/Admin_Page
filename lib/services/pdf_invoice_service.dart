import 'dart:io';
import 'dart:typed_data';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class PdfInvoiceService {
  static pw.Font? _promptRegular;
  static pw.Font? _promptBold;

  static Future<String?> generatePreorderInvoice({
    required Map<String, dynamic> preorder,
  }) async {
    await _loadPromptFonts();

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: _promptRegular,
        bold: _promptBold,
        italic: _promptRegular,
        boldItalic: _promptBold,
      ),
    );
    final items = List<Map<String, dynamic>>.from(
      preorder['items'] as List<dynamic>? ?? <dynamic>[],
    );

    final customer = preorder['customer'] as Map<String, dynamic>? ?? {};
    final deliveryWindow =
        preorder['delivery_window'] as Map<String, dynamic>? ?? {};

    final totalAmount = _toDouble(preorder['total_amount']);
    final subtotal = _toDouble(preorder['subtotal']);
    final deliveryFee = _toDouble(preorder['delivery_fee']);
    final balanceFee = _toDouble(preorder['balance_fee']);
    final requiredDeposit = _toDouble(preorder['required_deposit']);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          _buildHeader(preorder),
          pw.SizedBox(height: 12),
          _buildCustomerSection(customer, preorder, deliveryWindow),
          pw.SizedBox(height: 16),
          _buildItemsTable(items),
          pw.SizedBox(height: 16),
          _buildTotalsTable(
            subtotal: subtotal,
            deliveryFee: deliveryFee,
            balanceFee: balanceFee,
            totalAmount: totalAmount,
            requiredDeposit: requiredDeposit,
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final fileName =
        'preorder_${preorder['preorder_number'] ?? preorder['id']}.pdf';
    return _savePdf(bytes, fileName);
  }

  static Future<void> _loadPromptFonts() async {
    if (_promptRegular == null) {
      final data = await rootBundle.load('assets/fonts/Prompt-Regular.ttf');
      _promptRegular = pw.Font.ttf(data.buffer.asByteData());
    }
    if (_promptBold == null) {
      final data = await rootBundle.load('assets/fonts/Prompt-Bold.ttf');
      _promptBold = pw.Font.ttf(data.buffer.asByteData());
    }
  }

  static pw.Widget _buildHeader(Map<String, dynamic> preorder) {
    final createdAt = preorder['created_at']?.toString();
    final scheduledDelivery = preorder['scheduled_delivery_date']?.toString();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'ขายง่ายๆ',
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'พรีออเดอร์ #${preorder['preorder_number'] ?? preorder['id']}',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        if (scheduledDelivery != null)
          pw.Text('กำหนดจัดส่ง: $scheduledDelivery'),
        if (createdAt != null) pw.Text('สร้างเมื่อ: $createdAt'),
      ],
    );
  }

  static pw.Widget _buildCustomerSection(
    Map<String, dynamic> customer,
    Map<String, dynamic> preorder,
    Map<String, dynamic> deliveryWindow,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'ข้อมูลลูกค้า',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text('ชื่อ: ${customer['full_name'] ?? '-'}'),
                pw.Text('เบอร์โทร: ${customer['phone'] ?? '-'}'),
                pw.Text('อีเมล: ${customer['email'] ?? '-'}'),
              ],
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'รายละเอียดการจัดส่ง',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text('ที่อยู่: ${preorder['delivery_address'] ?? '-'}'),
                pw.Text('รอบจัดส่ง: ${deliveryWindow['name'] ?? '-'}'),
                pw.Text(
                  'สถานะมัดจำ: ${_getDepositStatus(preorder['deposit_status'])}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildItemsTable(List<Map<String, dynamic>> items) {
    final headers = ['#', 'สินค้า', 'ร้านค้า', 'จำนวน', 'ราคา/หน่วย', 'รวม'];

    return pw.Table.fromTextArray(
      headers: headers,
      data: List.generate(items.length, (index) {
        final item = items[index];
        final qty = item['qty'] ?? 0;
        final unit = item['unit'] ?? 'ชิ้น';
        final price = _toDouble(item['custom_price']);
        final subtotal = _toDouble(item['subtotal']);
        final productName = item['product_name_snapshot'] ?? '-';
        final store = (item['store'] as Map<String, dynamic>?) ?? {};
        final storeName =
            store['name'] ?? item['store_name_snapshot'] ?? 'ไม่ระบุร้าน';

        return [
          '${index + 1}',
          productName,
          storeName,
          '$qty $unit',
          _formatCurrency(price),
          _formatCurrency(subtotal),
        ];
      }),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      cellAlignment: pw.Alignment.centerLeft,
      cellAlignments: {
        0: pw.Alignment.center,
        3: pw.Alignment.center,
        4: pw.Alignment.centerRight,
        5: pw.Alignment.centerRight,
      },
      columnWidths: {
        0: const pw.FixedColumnWidth(20),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(1.2),
        4: const pw.FlexColumnWidth(1.3),
        5: const pw.FlexColumnWidth(1.3),
      },
    );
  }

  static pw.Widget _buildTotalsTable({
    required double subtotal,
    required double deliveryFee,
    required double balanceFee,
    required double totalAmount,
    required double requiredDeposit,
  }) {
    final rows = <List<String>>[
      ['ยอดสินค้ารวม', _formatCurrency(subtotal)],
      ['ค่าส่ง', _formatCurrency(deliveryFee)],
      if (balanceFee > 0)
        ['ค่าธรรมเนียมเก็บเงินปลายทาง', _formatCurrency(balanceFee)],
      ['ยอดรวมทั้งสิ้น', _formatCurrency(totalAmount)],
      ['มัดจำที่ต้องชำระ', _formatCurrency(requiredDeposit)],
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Table(
        columnWidths: const {
          0: pw.FlexColumnWidth(3),
          1: pw.FlexColumnWidth(1),
        },
        children: rows
            .map(
              (row) => pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Text(row[0]),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Text(
                      row[1],
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static String _formatCurrency(double value) {
    return '฿${value.toStringAsFixed(2)}';
  }

  static String _getDepositStatus(dynamic status) {
    switch (status) {
      case 'paid':
        return 'ชำระแล้ว';
      case 'forfeited':
        return 'ริบเงินมัดจำ';
      case 'refunded':
        return 'คืนเงินมัดจำ';
      default:
        return 'รอดำเนินการ';
    }
  }

  static Future<String?> _savePdf(Uint8List bytes, String fileName) async {
    if (kIsWeb) {
      final blob = html.Blob([bytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = fileName;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
      return 'download';
    } else {
      final directory =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    }
  }
}
