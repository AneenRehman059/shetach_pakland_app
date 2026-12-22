import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/features/billing/data/models/get_statement_model.dart';
import 'package:pakland/features/billing/presentation/controllers/pay_online_statement_controller.dart';

/// Tot Overdue  -> due_amt column
/// Tot Outstanding -> os_amt column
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

  /// BOOKING / DEVELOPMENT CHARGES ke sath installment_no show nahi hota.
  static bool _hideInstallmentNo(String paymentType) {
    final t = paymentType.trim().toUpperCase();
    return t == 'BOOKING' || t == 'DEVELOPMENT CHARGES' || t == 'POSSESSION';
  }

  /// Dono modes mein Statementlist ki saari rows (sab payment_type) show hoti hain.
  List<Statement> _rows(List<Statement> all) => all.toList();

  String _fmtDate(DateTime d) =>
      d.year <= 1 ? '-' : DateFormat('dd/MM/yyyy').format(d);

  String _fmtAmount(double v) => v.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
  );

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PayOnlineStatementController>();
    final title = _isOverdue ? 'Overdue Details' : 'Outstanding Details';
    final amountLabel = _isOverdue ? 'Due Amount' : 'Outstanding';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        backgroundColor: AppColors.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: Obx(() {
        if (controller.isLoading(registrationNo)) {
          return const Center(child: AppLoader(size: 100));
        }

        final error = controller.errors[registrationNo];
        if (error != null) {
          return _message(
            'Unable to load details.',
            action: TextButton(
              onPressed: () => controller.fetchStatement(
                  regNo: registrationNo, brnCode: brnCode),
              child: const Text('Retry'),
            ),
          );
        }

        final rows = _rows(controller.statementFor(registrationNo));
        if (rows.isEmpty) return _message('No records found.');

        final total = rows.fold<double>(
            0, (sum, s) => sum + (_isOverdue ? s.dueAmt : s.osAmt));

        return Column(
          children: [
            _headerRow(amountLabel),
            Expanded(
              child: ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, __) =>
                const Divider(height: 1, color: Color(0xFFE4E7EC)),
                itemBuilder: (_, i) => _dataRow(rows[i], i),
              ),
            ),
            _totalRow(total),
          ],
        );
      }),
    );
  }

  Widget _headerRow(String amountLabel) {
    const style =
    TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12);
    return Container(
      color: AppColors.appColor.withOpacity(0.9),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const Expanded(flex: 4, child: Text('Payment Type', style: style)),
          const Expanded(
              flex: 2, child: Text('Inst #', style: style, textAlign: TextAlign.center)),
          const Expanded(
              flex: 3, child: Text('Date', style: style, textAlign: TextAlign.center)),
          Expanded(
              flex: 3,
              child: Text(amountLabel, style: style, textAlign: TextAlign.right)),
        ],
      ),
    );
  }

  Widget _dataRow(Statement s, int index) {
    final amount = _isOverdue ? s.dueAmt : s.osAmt;
    final showInst = !_hideInstallmentNo(s.paymentType);
    const style = TextStyle(fontSize: 13, color: Color(0xFF1F2430));

    return Container(
      color: index.isEven ? Colors.white : const Color(0xFFFAFBFC),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Expanded(
              flex: 4,
              child: Text(s.paymentType,
                  style: style.copyWith(fontWeight: FontWeight.w600))),
          Expanded(
              flex: 2,
              child: Text(showInst ? '${s.installmentNo}' : '-',
                  style: style, textAlign: TextAlign.center)),
          Expanded(
              flex: 3,
              child: Text(_fmtDate(s.dates),
                  style: style, textAlign: TextAlign.center)),
          Expanded(
              flex: 3,
              child: Text(_fmtAmount(amount),
                  style: style.copyWith(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.right)),
        ],
      ),
    );
  }

  Widget _totalRow(double total) {
    return SafeArea(
      top: false,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            const Expanded(
                child: Text('Total',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
            Text('Rs. ${_fmtAmount(total)}/-',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.appColor)),
          ],
        ),
      ),
    );
  }

  Widget _message(String text, {Widget? action}) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: const TextStyle(color: Colors.black54)),
        if (action != null) action,
      ],
    ),
  );
}