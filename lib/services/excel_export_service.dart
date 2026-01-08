import 'dart:io';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class ExcelExportService {
  static Future<String?> exportDashboardData({
    required Map<String, dynamic> dashboardData,
    required String period, // '7days' or '1month'
    required BuildContext context,
    double paymentThreshold = 0.0, // เกณฑ์ชำระเงิน (0 = ไม่ใช้)
    String? reportType, // 'daily' or 'weekly' หรือ null สำหรับทั่วไป
  }) async {
    try {
      // สร้าง Excel workbook
      final excel = Excel.createExcel();

      // ใช้ Sheet1 เป็น "สรุปยอด" เลย
      await _createSalesSummarySheet(excel, dashboardData, period, 'Sheet1');

      // สร้าง sheet ตาม reportType
      if (reportType == 'daily') {
        // สำหรับรายวัน ให้เน้นข้อมูลรายวัน
        await _createDailySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createTopProductsSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createPaymentCompleteSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
      } else if (reportType == 'weekly') {
        // สำหรับรายสัปดาห์ ให้เน้นข้อมูลรายสัปดาห์
        await _createWeeklySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createDailySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createTopProductsSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createPaymentCompleteSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
      } else {
        // สำหรับทั่วไป ให้สร้างทุก sheet
        await _createDailySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createWeeklySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createMonthlySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createYearlySalesSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createTopProductsSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
        await _createPaymentCompleteSheet(
          excel,
          dashboardData,
          period,
          paymentThreshold,
        );
      }

      // บันทึกไฟล์เดียว
      String fileName =
          'dashboard_export_${period}_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      if (reportType != null) {
        fileName =
            '${reportType}_export_${period}_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      }
      final file = await _saveExcelFile(excel, fileName);

      if (file != null) {
        return file.path;
      }

      return null;
    } catch (e) {
      print('Error exporting Excel: $e');
      rethrow; // ให้ dashboard_screen จัดการ error
    }
  }

  static Future<void> _createSalesSummarySheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period, [
    String sheetName = 'สรุปยอดขาย',
  ]) async {
    final sheet = excel[sheetName];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'สรุปยอดขาย - $period',
    );
    sheet.cell(CellIndex.indexByString('A2')).value = TextCellValue(
      'วันที่ Export: ${DateTime.now().toString().substring(0, 19)}',
    );

    // ข้อมูลสรุป
    final salesSummary =
        dashboardData['salesSummary'] as Map<String, dynamic>? ?? {};

    final summaryData = [
      ['รายการ', 'จำนวน/ยอด'],
      ['ออเดอร์ทั้งหมด', (salesSummary['total_orders'] ?? 0).toString()],
      [
        'ยอดขายรวม',
        '฿${(salesSummary['total_revenue'] ?? 0).toStringAsFixed(0)}',
      ],
      ['ออเดอร์สำเร็จ', (salesSummary['completed_orders'] ?? 0).toString()],
      ['ร้านค้าที่ใช้งาน', (salesSummary['active_stores'] ?? 0).toString()],
    ];

    for (int i = 0; i < summaryData.length; i++) {
      sheet.cell(CellIndex.indexByString('A${i + 4}')).value = TextCellValue(
        summaryData[i][0].toString(),
      );
      sheet.cell(CellIndex.indexByString('B${i + 4}')).value = TextCellValue(
        summaryData[i][1].toString(),
      );
    }
  }

  static Future<void> _createDailySalesSheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period,
    double paymentThreshold,
  ) async {
    final sheet = excel['ยอดขายรายวัน'];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'ยอดขายรายวัน - $period',
    );

    // Column headers - แสดงทุกคอลัมน์จาก daily_sales_report view
    final headers = ['no.'];

    // เพิ่มคอลัมน์ครบชำระถ้ามีเกณฑ์ชำระเงิน (หน้าสุด)
    if (paymentThreshold > 0) {
      headers.add('payment_complete');
    }

    // เพิ่มคอลัมน์อื่นๆ ตาม database
    headers.addAll([
      'store_id',
      'store_name',
      'sale_date',
      'daily_orders',
      'daily_revenue',
      'avg_order_value',
      'completed_orders',
      'cancelled_orders',
      'cash_revenue',
      'transfer_revenue',
      'cash_orders',
      'transfer_orders',
      'unique_customers',
      'unique_riders',
    ]);
    for (int i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByString('${String.fromCharCode(65 + i)}2'))
          .value = TextCellValue(
        headers[i],
      );
    }

    // ข้อมูล - แสดงทุกร้านค้า เรียงตามวันที่ล่าสุดก่อน แล้วตามยอดขายจากมากไปน้อย
    final dailySales = dashboardData['dailySales'] as List<dynamic>? ?? [];

    // กรองข้อมูลให้แสดงเฉพาะ 7 วันล่าสุดที่มีข้อมูลจริง
    final filteredDailySales = _filterLast7DaysWithData(dailySales);

    filteredDailySales.sort((a, b) {
      // เรียงตามวันที่ก่อน (วันที่ใหม่ที่สุดก่อน)
      final dateA =
          DateTime.tryParse(a['sale_date']?.toString() ?? '') ?? DateTime(1900);
      final dateB =
          DateTime.tryParse(b['sale_date']?.toString() ?? '') ?? DateTime(1900);
      final dateComparison = dateB.compareTo(dateA); // วันที่ใหม่ก่อน

      if (dateComparison != 0) {
        return dateComparison;
      }

      // ถ้าวันที่เท่ากัน ให้เรียงตามยอดขายจากมากไปน้อย
      final revenueA = (a['daily_revenue'] ?? 0) as num;
      final revenueB = (b['daily_revenue'] ?? 0) as num;
      return revenueB.compareTo(revenueA);
    });
    print(
      'Daily Sales Count for Excel (filtered): ${filteredDailySales.length}',
    );

    for (int i = 0; i < filteredDailySales.length; i++) {
      final item = filteredDailySales[i];
      final row = i + 3;
      int colIndex = 0;

      // no.
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (i + 1).toString(),
      );
      colIndex++;

      // ครบชำระ (หน้าสุด)
      if (paymentThreshold > 0) {
        final revenue = (item['daily_revenue'] ?? 0) as num;
        final isComplete = revenue >= paymentThreshold;
        sheet
            .cell(
              CellIndex.indexByString(
                '${String.fromCharCode(65 + colIndex)}$row',
              ),
            )
            .value = TextCellValue(
          isComplete ? '✓' : '✗',
        );
        colIndex++;
      }

      // ข้อมูลอื่นๆ
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        item['store_id']?.toString() ?? '',
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        item['store_name']?.toString() ?? '',
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        item['sale_date']?.toString() ?? '',
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['daily_orders'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['daily_revenue'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['avg_order_value'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['completed_orders'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['cancelled_orders'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['cash_revenue'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['transfer_revenue'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['cash_orders'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['transfer_orders'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['unique_customers'] ?? 0).toString(),
      );
      colIndex++;
      sheet
          .cell(
            CellIndex.indexByString(
              '${String.fromCharCode(65 + colIndex)}$row',
            ),
          )
          .value = TextCellValue(
        (item['unique_riders'] ?? 0).toString(),
      );
    }
  }

  static Future<void> _createWeeklySalesSheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period,
    double paymentThreshold,
  ) async {
    final sheet = excel['ยอดขายรายสัปดาห์'];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'ยอดขายรายสัปดาห์ - $period',
    );

    // Column headers - แสดงทุกคอลัมน์จาก weekly_sales_report view
    final headers = [
      'no.',
      'store_id',
      'store_name',
      'week_start',
      'week_end',
      'year',
      'week_number',
      'weekly_orders',
      'weekly_revenue',
      'avg_order_value',
      'completed_orders',
      'cancelled_orders',
      'cash_revenue',
      'transfer_revenue',
      'cash_orders',
      'transfer_orders',
      'unique_customers',
      'unique_riders',
    ];
    for (int i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByString('${String.fromCharCode(65 + i)}2'))
          .value = TextCellValue(
        headers[i],
      );
    }

    // ข้อมูล - กรองตามช่วงวันที่ที่เลือก
    final weeklySales = dashboardData['weeklySales'] as List<dynamic>? ?? [];
    final filteredWeeklySales = _filterWeeklySalesByDateRange(
      weeklySales,
      period,
    );

    filteredWeeklySales.sort((a, b) {
      // เรียงตามสัปดาห์ก่อน (สัปดาห์ใหม่ที่สุดก่อน)
      final weekA =
          DateTime.tryParse(a['week_start']?.toString() ?? '') ??
          DateTime(1900);
      final weekB =
          DateTime.tryParse(b['week_start']?.toString() ?? '') ??
          DateTime(1900);
      final weekComparison = weekB.compareTo(weekA); // สัปดาห์ใหม่ก่อน

      if (weekComparison != 0) {
        return weekComparison;
      }

      // ถ้าสัปดาห์เท่ากัน ให้เรียงตามยอดขายจากมากไปน้อย
      final revenueA = (a['weekly_revenue'] ?? 0) as num;
      final revenueB = (b['weekly_revenue'] ?? 0) as num;
      return revenueB.compareTo(revenueA);
    });
    print(
      'Weekly Sales Count for Excel (filtered): ${filteredWeeklySales.length}',
    );

    for (int i = 0; i < filteredWeeklySales.length; i++) {
      final item = filteredWeeklySales[i];
      final row = i + 3;

      sheet.cell(CellIndex.indexByString('A$row')).value = TextCellValue(
        (i + 1).toString(),
      );
      sheet.cell(CellIndex.indexByString('B$row')).value = TextCellValue(
        item['store_id']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('C$row')).value = TextCellValue(
        item['store_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('D$row')).value = TextCellValue(
        item['week_start']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('E$row')).value = TextCellValue(
        item['week_end']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('F$row')).value = TextCellValue(
        item['year']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('G$row')).value = TextCellValue(
        item['week_number']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('H$row')).value = TextCellValue(
        (item['weekly_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('I$row')).value = TextCellValue(
        (item['weekly_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('J$row')).value = TextCellValue(
        (item['avg_order_value'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('K$row')).value = TextCellValue(
        (item['completed_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('L$row')).value = TextCellValue(
        (item['cancelled_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('M$row')).value = TextCellValue(
        (item['cash_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('N$row')).value = TextCellValue(
        (item['transfer_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('O$row')).value = TextCellValue(
        (item['cash_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('P$row')).value = TextCellValue(
        (item['transfer_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('Q$row')).value = TextCellValue(
        (item['unique_customers'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('R$row')).value = TextCellValue(
        (item['unique_riders'] ?? 0).toString(),
      );
    }
  }

  static Future<void> _createMonthlySalesSheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period,
    double paymentThreshold,
  ) async {
    final sheet = excel['ยอดขายรายเดือน'];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'ยอดขายรายเดือน - $period',
    );

    // Column headers - แสดงทุกคอลัมน์จาก monthly_sales_report view
    final headers = [
      'no.',
      'store_id',
      'store_name',
      'month_start',
      'month_end',
      'year',
      'month_number',
      'month_name',
      'monthly_orders',
      'monthly_revenue',
      'avg_order_value',
      'completed_orders',
      'cancelled_orders',
      'cash_revenue',
      'transfer_revenue',
      'cash_orders',
      'transfer_orders',
      'unique_customers',
      'unique_riders',
    ];
    for (int i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByString('${String.fromCharCode(65 + i)}2'))
          .value = TextCellValue(
        headers[i],
      );
    }

    // ข้อมูล - กรองตามช่วงวันที่ที่เลือก
    final monthlySales = dashboardData['monthlySales'] as List<dynamic>? ?? [];
    final filteredMonthlySales = _filterMonthlySalesByDateRange(
      monthlySales,
      period,
    );

    filteredMonthlySales.sort((a, b) {
      // เรียงตามเดือนก่อน (เดือนใหม่ที่สุดก่อน)
      final monthA =
          DateTime.tryParse(a['month_start']?.toString() ?? '') ??
          DateTime(1900);
      final monthB =
          DateTime.tryParse(b['month_start']?.toString() ?? '') ??
          DateTime(1900);
      final monthComparison = monthB.compareTo(monthA); // เดือนใหม่ก่อน

      if (monthComparison != 0) {
        return monthComparison;
      }

      // ถ้าเดือนเท่ากัน ให้เรียงตามยอดขายจากมากไปน้อย
      final revenueA = (a['monthly_revenue'] ?? 0) as num;
      final revenueB = (b['monthly_revenue'] ?? 0) as num;
      return revenueB.compareTo(revenueA);
    });
    print(
      'Monthly Sales Count for Excel (filtered): ${filteredMonthlySales.length}',
    );

    for (int i = 0; i < filteredMonthlySales.length; i++) {
      final item = filteredMonthlySales[i];
      final row = i + 3;

      sheet.cell(CellIndex.indexByString('A$row')).value = TextCellValue(
        (i + 1).toString(),
      );
      sheet.cell(CellIndex.indexByString('B$row')).value = TextCellValue(
        item['store_id']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('C$row')).value = TextCellValue(
        item['store_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('D$row')).value = TextCellValue(
        item['month_start']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('E$row')).value = TextCellValue(
        item['month_end']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('F$row')).value = TextCellValue(
        item['year']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('G$row')).value = TextCellValue(
        item['month_number']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('H$row')).value = TextCellValue(
        item['month_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('I$row')).value = TextCellValue(
        (item['monthly_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('J$row')).value = TextCellValue(
        (item['monthly_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('K$row')).value = TextCellValue(
        (item['avg_order_value'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('L$row')).value = TextCellValue(
        (item['completed_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('M$row')).value = TextCellValue(
        (item['cancelled_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('N$row')).value = TextCellValue(
        (item['cash_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('O$row')).value = TextCellValue(
        (item['transfer_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('P$row')).value = TextCellValue(
        (item['cash_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('Q$row')).value = TextCellValue(
        (item['transfer_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('R$row')).value = TextCellValue(
        (item['unique_customers'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('S$row')).value = TextCellValue(
        (item['unique_riders'] ?? 0).toString(),
      );
    }
  }

  static Future<void> _createYearlySalesSheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period,
    double paymentThreshold,
  ) async {
    final sheet = excel['ยอดขายรายปี'];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'ยอดขายรายปี - $period',
    );

    // Column headers - แสดงทุกคอลัมน์จาก yearly_sales_report view
    final headers = [
      'no.',
      'store_id',
      'store_name',
      'year',
      'yearly_orders',
      'yearly_revenue',
      'avg_order_value',
      'completed_orders',
      'cancelled_orders',
      'cash_revenue',
      'transfer_revenue',
      'cash_orders',
      'transfer_orders',
      'unique_customers',
      'unique_riders',
    ];
    for (int i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByString('${String.fromCharCode(65 + i)}2'))
          .value = TextCellValue(
        headers[i],
      );
    }

    // ข้อมูล - กรองตามช่วงวันที่ที่เลือก
    final yearlySales = dashboardData['yearlySales'] as List<dynamic>? ?? [];
    final filteredYearlySales = _filterYearlySalesByDateRange(
      yearlySales,
      period,
    );

    filteredYearlySales.sort((a, b) {
      // เรียงตามปีก่อน (ปีใหม่ที่สุดก่อน)
      final yearA = (a['year'] ?? 1900) as int;
      final yearB = (b['year'] ?? 1900) as int;
      final yearComparison = yearB.compareTo(yearA); // ปีใหม่ก่อน

      if (yearComparison != 0) {
        return yearComparison;
      }

      // ถ้าปีเท่ากัน ให้เรียงตามยอดขายจากมากไปน้อย
      final revenueA = (a['yearly_revenue'] ?? 0) as num;
      final revenueB = (b['yearly_revenue'] ?? 0) as num;
      return revenueB.compareTo(revenueA);
    });
    print(
      'Yearly Sales Count for Excel (filtered): ${filteredYearlySales.length}',
    );

    for (int i = 0; i < filteredYearlySales.length; i++) {
      final item = filteredYearlySales[i];
      final row = i + 3;

      sheet.cell(CellIndex.indexByString('A$row')).value = TextCellValue(
        (i + 1).toString(),
      );

      sheet.cell(CellIndex.indexByString('B$row')).value = TextCellValue(
        item['store_id']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('C$row')).value = TextCellValue(
        item['store_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('D$row')).value = TextCellValue(
        item['year']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('E$row')).value = TextCellValue(
        (item['yearly_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('F$row')).value = TextCellValue(
        (item['yearly_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('G$row')).value = TextCellValue(
        (item['avg_order_value'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('H$row')).value = TextCellValue(
        (item['completed_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('I$row')).value = TextCellValue(
        (item['cancelled_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('J$row')).value = TextCellValue(
        (item['cash_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('K$row')).value = TextCellValue(
        (item['transfer_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('L$row')).value = TextCellValue(
        (item['cash_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('M$row')).value = TextCellValue(
        (item['transfer_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('N$row')).value = TextCellValue(
        (item['unique_customers'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('O$row')).value = TextCellValue(
        (item['unique_riders'] ?? 0).toString(),
      );
    }
  }

  static Future<void> _createTopProductsSheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period,
    double paymentThreshold,
  ) async {
    final sheet = excel['สินค้าขายดี'];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'สินค้าขายดี - $period',
    );

    // Column headers - แสดงทุกคอลัมน์จาก top_products_report view
    final headers = [
      'no.',
      'store_id',
      'store_name',
      'product_id',
      'product_name',
      'category',
      'sale_date',
      'week_start',
      'month_start',
      'year',
      'total_quantity_sold',
      'total_revenue',
      'order_count',
      'avg_quantity_per_order',
    ];
    for (int i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByString('${String.fromCharCode(65 + i)}2'))
          .value = TextCellValue(
        headers[i],
      );
    }

    // ข้อมูล - แสดงทุกร้านค้า (กรองตาม 7 วันล่าสุดที่มีข้อมูล)
    final topProducts = dashboardData['topProducts'] as List<dynamic>? ?? [];
    final filteredTopProducts = _filterTopProductsByLast7Days(topProducts);
    print(
      'Top Products Count for Excel (filtered): ${filteredTopProducts.length}',
    );

    for (int i = 0; i < filteredTopProducts.length; i++) {
      final item = filteredTopProducts[i];
      final row = i + 3;

      sheet.cell(CellIndex.indexByString('A$row')).value = TextCellValue(
        (i + 1).toString(),
      );

      sheet.cell(CellIndex.indexByString('B$row')).value = TextCellValue(
        item['store_id']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('C$row')).value = TextCellValue(
        item['store_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('D$row')).value = TextCellValue(
        item['product_id']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('E$row')).value = TextCellValue(
        item['product_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('F$row')).value = TextCellValue(
        item['category']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('G$row')).value = TextCellValue(
        item['sale_date']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('H$row')).value = TextCellValue(
        item['week_start']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('I$row')).value = TextCellValue(
        item['month_start']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('J$row')).value = TextCellValue(
        item['year']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('K$row')).value = TextCellValue(
        (item['total_quantity_sold'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('L$row')).value = TextCellValue(
        (item['total_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('M$row')).value = TextCellValue(
        (item['order_count'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('N$row')).value = TextCellValue(
        (item['avg_quantity_per_order'] ?? 0).toString(),
      );
    }
  }

  static Future<void> _createPaymentCompleteSheet(
    Excel excel,
    Map<String, dynamic> dashboardData,
    String period,
    double paymentThreshold,
  ) async {
    // สร้างตารางเฉพาะเมื่อมี paymentThreshold
    if (paymentThreshold <= 0) return;

    final sheet = excel['ร้านครบชำระ'];

    // Header
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue(
      'ร้านที่ครบชำระ (เกณฑ์: ฿${paymentThreshold.toStringAsFixed(0)}) - $period',
    );

    // Column headers
    final headers = [
      'no.',
      'store_id',
      'store_name',
      'sale_date',
      'daily_revenue',
      'daily_orders',
      'avg_order_value',
      'completed_orders',
      'cancelled_orders',
      'cash_revenue',
      'transfer_revenue',
      'unique_customers',
      'unique_riders',
    ];

    for (int i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByString('${String.fromCharCode(65 + i)}2'))
          .value = TextCellValue(
        headers[i],
      );
    }

    // ข้อมูล - แสดงเฉพาะร้านที่ครบชำระ paymentThreshold
    final dailySales = dashboardData['dailySales'] as List<dynamic>? ?? [];

    // กรองข้อมูลให้แสดงเฉพาะ 7 วันล่าสุดที่มีข้อมูลจริง
    final filteredDailySales = _filterLast7DaysWithData(dailySales);

    final completeSales = filteredDailySales.where((item) {
      final revenue = (item['daily_revenue'] ?? 0) as num;
      return revenue >= paymentThreshold;
    }).toList();

    // เรียงตามวันที่ล่าสุดก่อน แล้วตามยอดขายจากมากไปน้อย
    completeSales.sort((a, b) {
      final dateA =
          DateTime.tryParse(a['sale_date']?.toString() ?? '') ?? DateTime(1900);
      final dateB =
          DateTime.tryParse(b['sale_date']?.toString() ?? '') ?? DateTime(1900);
      final dateComparison = dateB.compareTo(dateA);

      if (dateComparison != 0) {
        return dateComparison;
      }

      final revenueA = (a['daily_revenue'] ?? 0) as num;
      final revenueB = (b['daily_revenue'] ?? 0) as num;
      return revenueB.compareTo(revenueA);
    });

    print('Payment Complete Sales Count for Excel: ${completeSales.length}');

    for (int i = 0; i < completeSales.length; i++) {
      final item = completeSales[i];
      final row = i + 3;

      sheet.cell(CellIndex.indexByString('A$row')).value = TextCellValue(
        (i + 1).toString(),
      );
      sheet.cell(CellIndex.indexByString('B$row')).value = TextCellValue(
        item['store_id']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('C$row')).value = TextCellValue(
        item['store_name']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('D$row')).value = TextCellValue(
        item['sale_date']?.toString() ?? '',
      );
      sheet.cell(CellIndex.indexByString('E$row')).value = TextCellValue(
        (item['daily_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('F$row')).value = TextCellValue(
        (item['daily_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('G$row')).value = TextCellValue(
        (item['avg_order_value'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('H$row')).value = TextCellValue(
        (item['completed_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('I$row')).value = TextCellValue(
        (item['cancelled_orders'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('J$row')).value = TextCellValue(
        (item['cash_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('K$row')).value = TextCellValue(
        (item['transfer_revenue'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('L$row')).value = TextCellValue(
        (item['unique_customers'] ?? 0).toString(),
      );
      sheet.cell(CellIndex.indexByString('M$row')).value = TextCellValue(
        (item['unique_riders'] ?? 0).toString(),
      );
    }
  }

  static Future<File?> _saveExcelFile(Excel excel, String fileName) async {
    try {
      // บันทึกไฟล์ - ใช้ชื่อไฟล์ที่กำหนด
      // ใช้ encode() แทน save() เพื่อหลีกเลี่ยงการสร้างไฟล์ FlutterExcel
      final bytes = excel.encode();
      if (bytes == null) return null;

      if (kIsWeb) {
        // สำหรับ web platform ให้ใช้ browser download
        return await _saveFileForWeb(Uint8List.fromList(bytes), fileName);
      } else {
        // สำหรับ mobile/desktop platform
        return await _saveFileForMobile(Uint8List.fromList(bytes), fileName);
      }
    } catch (e) {
      print('Error saving Excel file: $e');
      return null;
    }
  }

  static Future<File?> _saveFileForWeb(Uint8List bytes, String fileName) async {
    try {
      // สร้าง blob และ download ไฟล์
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);

      // สร้าง anchor element สำหรับ download
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', fileName)
        ..style.display = 'none';

      // เพิ่ม anchor ลงใน DOM และ click
      html.document.body?.append(anchor);
      anchor.click();

      // ลบ anchor และ revoke URL
      anchor.remove();
      html.Url.revokeObjectUrl(url);

      // สร้าง fake file object สำหรับ return
      return File(fileName);
    } catch (e) {
      print('Error saving file for web: $e');
      return null;
    }
  }

  static Future<File?> _saveFileForMobile(
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      // สำหรับ mobile/desktop platform
      Directory? directory;
      try {
        directory = await getDownloadsDirectory();
        if (directory == null) {
          directory = await getApplicationDocumentsDirectory();
        }
      } catch (e) {
        print('Error getting directory: $e');
        directory = await getTemporaryDirectory();
      }

      // สร้างไฟล์ด้วยชื่อที่กำหนด
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes);

      print('Excel file saved: ${file.path}');
      return file;
    } catch (e) {
      print('Error saving file for mobile: $e');
      return null;
    }
  }

  // กรองข้อมูลให้แสดงเฉพาะ 7 วันล่าสุดที่มีข้อมูลจริง
  static List<dynamic> _filterLast7DaysWithData(List<dynamic> dailySales) {
    if (dailySales.isEmpty) return [];

    // หาวันที่ที่มีข้อมูลทั้งหมด
    final datesWithData = <DateTime>{};
    for (final item in dailySales) {
      final saleDate = DateTime.tryParse(item['sale_date']?.toString() ?? '');
      if (saleDate != null) {
        datesWithData.add(saleDate);
      }
    }

    if (datesWithData.isEmpty) return [];

    // เรียงวันที่จากใหม่ไปเก่า
    final sortedDates = datesWithData.toList()..sort((a, b) => b.compareTo(a));

    // หา 7 วันล่าสุดที่มีข้อมูล
    final last7Days = sortedDates.take(7).toList();

    // กรองข้อมูลให้แสดงเฉพาะ 7 วันล่าสุด
    final filteredData = dailySales.where((item) {
      final saleDate = DateTime.tryParse(item['sale_date']?.toString() ?? '');
      return saleDate != null && last7Days.contains(saleDate);
    }).toList();

    print(
      'Filtered to last 7 days with data: ${last7Days.map((d) => d.toString().split(' ')[0]).join(', ')}',
    );
    return filteredData;
  }

  // กรองข้อมูลสินค้าขายดีให้แสดงเฉพาะ 7 วันล่าสุดที่มีข้อมูลจริง
  static List<dynamic> _filterTopProductsByLast7Days(
    List<dynamic> topProducts,
  ) {
    if (topProducts.isEmpty) return [];

    // หาวันที่ที่มีข้อมูลทั้งหมด
    final datesWithData = <DateTime>{};
    for (final item in topProducts) {
      final saleDate = DateTime.tryParse(item['sale_date']?.toString() ?? '');
      if (saleDate != null) {
        datesWithData.add(saleDate);
      }
    }

    if (datesWithData.isEmpty) return [];

    // เรียงวันที่จากใหม่ไปเก่า
    final sortedDates = datesWithData.toList()..sort((a, b) => b.compareTo(a));

    // หา 7 วันล่าสุดที่มีข้อมูล
    final last7Days = sortedDates.take(7).toList();

    // กรองข้อมูลให้แสดงเฉพาะ 7 วันล่าสุด
    final filteredData = topProducts.where((item) {
      final saleDate = DateTime.tryParse(item['sale_date']?.toString() ?? '');
      return saleDate != null && last7Days.contains(saleDate);
    }).toList();

    print(
      'Filtered top products to last 7 days with data: ${last7Days.map((d) => d.toString().split(' ')[0]).join(', ')}',
    );
    return filteredData;
  }

  // กรองข้อมูลรายสัปดาห์ตามช่วงวันที่ที่เลือก
  static List<dynamic> _filterWeeklySalesByDateRange(
    List<dynamic> weeklySales,
    String period,
  ) {
    // ข้อมูลถูกกรองแล้วจาก supabase_service ตามช่วงวันที่ที่เลือก
    // ดังนั้นเราสามารถส่งคืนข้อมูลทั้งหมดได้เลย
    print(
      'Weekly sales already filtered by database for period $period: ${weeklySales.length} records',
    );
    return weeklySales;
  }

  // กรองข้อมูลรายเดือนตามช่วงวันที่ที่เลือก
  static List<dynamic> _filterMonthlySalesByDateRange(
    List<dynamic> monthlySales,
    String period,
  ) {
    // ข้อมูลถูกกรองแล้วจาก supabase_service ตามช่วงวันที่ที่เลือก
    // ดังนั้นเราสามารถส่งคืนข้อมูลทั้งหมดได้เลย
    print(
      'Monthly sales already filtered by database for period $period: ${monthlySales.length} records',
    );
    return monthlySales;
  }

  // กรองข้อมูลรายปีตามช่วงวันที่ที่เลือก
  static List<dynamic> _filterYearlySalesByDateRange(
    List<dynamic> yearlySales,
    String period,
  ) {
    // ข้อมูลถูกกรองแล้วจาก supabase_service ตามช่วงวันที่ที่เลือก
    // ดังนั้นเราสามารถส่งคืนข้อมูลทั้งหมดได้เลย
    print(
      'Yearly sales already filtered by database for period $period: ${yearlySales.length} records',
    );
    return yearlySales;
  }
}
