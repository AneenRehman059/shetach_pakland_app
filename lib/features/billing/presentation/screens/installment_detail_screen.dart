import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/core/utils/safe_nav.dart';
import 'package:pakland/features/billing/data/models/get_statement_model.dart';
import 'package:pakland/features/billing/presentation/controllers/pay_online_statement_controller.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';

enum InstallmentDetailMode { overdue, outstanding }

class InstallmentDetailScreen extends StatelessWidget {
  final String registrationNo;
  final String brnCode;
  final InstallmentDetailMode mode;

  const InstallmentDetailScreen({
    super.key,
    required this.registrationNo,
    required this.brnCode,
    required this.mode,
  });

  bool get _isOverdue => mode == InstallmentDetailMode.overdue;

  String _fmtDate(DateTime d) =>
      d.year <= 1 ? '-' : DateFormat('dd/MM/yyyy').format(d);

  String _formatCurrency(double? amount) {
    if (amount == null) return 'Rs. 0';
    final amountStr = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < amountStr.length; i++) {
      if (i > 0 && (amountStr.length - i) % 3 == 0) buffer.write(',');
      buffer.write(amountStr[i]);
    }
    return 'Rs. ${buffer.toString()}';
  }

  double _rowAmount(Statement s) => _isOverdue ? s.dueAmt : s.osAmt;

  /// Date guzar chuki hai aur raqam abhi baqi hai.
  bool _isPastDue(Statement s) {
    final today = DateUtils.dateOnly(DateTime.now());
    return s.dates.year > 1 && s.dates.isBefore(today) && s.osAmt > 0;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PayOnlineStatementController>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppHeaderBar(
        backgroundColor: AppColors.appColor,
        title: Text(
          _isOverdue ? "Overdue Details" : "Outstanding Details",
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => SafeNav.back(),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading(registrationNo)) {
          return const Center(child: AppLoader(size: 100));
        }

        final rows = controller.statementFor(registrationNo);
        if (rows.isEmpty) return const Center(child: Text("No records available"));

        final totalAmount = rows.fold<double>(0, (sum, r) => sum + _rowAmount(r));

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const Text("Registration No: ",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                  Text(registrationNo,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.appColor)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: _buildTable(rows),
              ),
            ),
            _buildTotalSection(
              totalAmount,
              rows.fold<double>(0, (sum, r) => sum + r.amtReceived),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildTable(List<Statement> rows) {
    return Table(
      // Flex widths: table hamesha screen ki width mein fit rehta hai.
      columnWidths: const {
        0: FlexColumnWidth(1.2), // Inst #
        1: FlexColumnWidth(2.2), // Date
        2: FlexColumnWidth(2.6), // Payment Type
        3: FlexColumnWidth(2.4), // Received
        4: FlexColumnWidth(2.4), // Amount
      },
      border: TableBorder.all(color: Colors.grey.shade300, width: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: AppColors.appColor),
          children: [
            _headerCell('Inst #'),
            _headerCell('Date'),
            _headerCell('Payment Type'),
            _headerCell('Received'),
            _headerCell('Amount'),
          ],
        ),
        ...rows.asMap().entries.map((entry) {
          final s = entry.value;
          final pastDue = _isPastDue(s);
          final color = pastDue ? Colors.red.shade800 : Colors.black87;
          return TableRow(
            decoration: BoxDecoration(
              color: pastDue
                  ? Colors.red.shade50
                  : (entry.key.isEven ? Colors.grey[50] : Colors.white),
            ),
            children: [
              _dataCell(s.installmentNo.toString(), color: color, alignment: Alignment.center),
              _dataCell(_fmtDate(s.dates), color: color, alignment: Alignment.center),
              _dataCell(s.paymentType, color: color, wrap: true),
              _dataCell(_formatCurrency(s.amtReceived),
                  color: color, alignment: Alignment.centerRight),
              _dataCell(_formatCurrency(_rowAmount(s)),
                  color: color, alignment: Alignment.centerRight, bold: true),
            ],
          );
        }),
      ],
    );
  }

  Widget _headerCell(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
    ),
  );

  /// [wrap] wala text agli line par jata hai; baqi text jagah kam ho to chhota hota hai.
  Widget _dataCell(
      String text, {
        required Color color,
        Alignment alignment = Alignment.centerLeft,
        bool bold = false,
        bool wrap = false,
      }) {
    final child = Text(
      text,
      softWrap: wrap,
      style: TextStyle(
        fontSize: 12,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        color: color,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: wrap
          ? child
          : FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child),
    );
  }

  Widget _buildTotalSection(double totalAmount, double totalReceived) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('TOTAL RECEIVED',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text(_formatCurrency(totalReceived),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'GRAND TOTAL',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1.1, color: Colors.black87),
                ),
                Text(
                  _formatCurrency(totalAmount),
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.appColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}