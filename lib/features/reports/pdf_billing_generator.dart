import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';

class PdfBillingGenerator {
  static Future<Uint8List> generateBillingReportPdf({
    required List<CustomerOrder> orders,
    required String exportedBy,
    required double totalSales,
    required double pendingAmount,
    required int totalOrders,
    required int completedCount,
    required int pendingCount,
    required int cancelledCount,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Title & Branding
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'Davao Golden Eggs',
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFFF07D14),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Billings Report',
                    style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Exported by: $exportedBy',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
                  ),
                  pw.Text(
                    'Exported on: ${Formatters.dateTime(DateTime.now())} (Asia/Manila (PHT))',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Stat Summary Cards Grid
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildStatBox('Total Orders', '$totalOrders', PdfColors.grey800),
                _buildStatBox('Completed', '$completedCount', const PdfColor.fromInt(0xFF059669)),
                _buildStatBox('Pending', '$pendingCount', const PdfColor.fromInt(0xFFD97706)),
                _buildStatBox('Cancelled', '$cancelledCount', const PdfColor.fromInt(0xFFDC2626)),
              ],
            ),
            pw.SizedBox(height: 12),

            // Revenue Summary Banner
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFF059669),
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text('Total Sales (Completed)', style: const pw.TextStyle(color: PdfColors.white, fontSize: 11)),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          Formatters.currency(totalSales),
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF59E0B),
                      borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text('Pending Amount', style: const pw.TextStyle(color: PdfColors.white, fontSize: 11)),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          Formatters.currency(pendingAmount),
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 20),

            // Detailed Itemized Orders Table
            pw.Text('Detailed Transactions', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF07D14)),
                  children: [
                    _buildHeaderCell('Order #'),
                    _buildHeaderCell('Status'),
                    _buildHeaderCell('Product'),
                    _buildHeaderCell('Size'),
                    _buildHeaderCell('Tray Qty'),
                    _buildHeaderCell('Price/Tray'),
                    _buildHeaderCell('Subtotal'),
                    _buildHeaderCell('Placed On'),
                  ],
                ),
                ...orders.expand((order) {
                  return order.items.map((item) {
                    return pw.TableRow(
                      children: [
                        _buildTableCell(order.orderNumber),
                        _buildTableCell(order.status.label),
                        _buildTableCell(item.productName),
                        _buildTableCell(item.eggSize.label),
                        _buildTableCell('${item.quantity}'),
                        _buildTableCell(Formatters.currency(item.unitPrice)),
                        _buildTableCell(Formatters.currency(item.subtotal)),
                        _buildTableCell(Formatters.date(order.date)),
                      ],
                    );
                  });
                }),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildStatBox(String title, String val, PdfColor color) {
    return pw.Container(
      width: 110,
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        children: [
          pw.Text(title, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
          pw.SizedBox(height: 4),
          pw.Text(val, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  static pw.Widget _buildHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _buildTableCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 8.5),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static Future<void> printBillingReport({
    required List<CustomerOrder> orders,
    required String exportedBy,
    required double totalSales,
    required double pendingAmount,
    required int totalOrders,
    required int completedCount,
    required int pendingCount,
    required int cancelledCount,
  }) async {
    final bytes = await generateBillingReportPdf(
      orders: orders,
      exportedBy: exportedBy,
      totalSales: totalSales,
      pendingAmount: pendingAmount,
      totalOrders: totalOrders,
      completedCount: completedCount,
      pendingCount: pendingCount,
      cancelledCount: cancelledCount,
    );
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: 'Billings_Report_${DateTime.now().millisecondsSinceEpoch}',
    );
  }
}
