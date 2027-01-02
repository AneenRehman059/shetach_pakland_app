import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/core/utils/safe_nav.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';

import 'package:pakland/features/billing/data/models/get_statement_model.dart';
import 'package:pakland/features/billing/data/models/save_challan_model.dart';
import 'package:pakland/features/billing/presentation/controllers/pay_online_statement_controller.dart';
import 'package:pakland/features/billing/presentation/controllers/save_challan_controller.dart';

class ConsumerNumberScreen extends StatefulWidget {
  final String registrationNo;
  final String brnCode;
  /// Same value as "Outstanding Amount" on Payment Options.
  final double totalOutstanding;

  const ConsumerNumberScreen({
    super.key,
    required this.registrationNo,
    required this.brnCode,
    required this.totalOutstanding,
  });

  @override
  State<ConsumerNumberScreen> createState() =>
      _ConsumerNumberScreenState();
}

class _ConsumerNumberScreenState extends State<ConsumerNumberScreen> {
  final _totalController = TextEditingController();

  /// One "To Pay" controller per installment.
  final Map<String, TextEditingController> _payControllers = {};
  bool _autoAdjust = false;
  final SaveChallanController _challanController =
      Get.put(SaveChallanController());

  @override
  void dispose() {
    _totalController.dispose();
    for (final c in _payControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _rowKey(Statement s) =>
      '${s.paymentType}_${s.installmentNo}_${s.dates.toIso8601String()}';

  TextEditingController _payController(Statement s) =>
      _payControllers.putIfAbsent(_rowKey(s), TextEditingController.new);

  // Money is compared in paisa to avoid floating point errors.
  int _paisa(double v) => (v * 100).round();

  int _entered(TextEditingController c) => _paisa(double.tryParse(c.text) ?? 0);

  String _plain(int paisa) =>
      (paisa / 100).toStringAsFixed(paisa % 100 == 0 ? 0 : 2);

  String _money(int paisa) =>
      'Rs. ${NumberFormat('#,##0.##').format(paisa / 100)}';

  String _formatDate(DateTime date) =>
      date.year <= 1 ? '-' : DateFormat('dd/MM/yyyy').format(date);

  /// Fills "To Pay" fields, oldest date first.
  void _allocate(List<Statement> rows, int maxPaisa) {
    var remaining = _entered(_totalController).clamp(0, maxPaisa).toInt();
    for (final s in rows) {
      final os = _paisa(s.osAmt);
      final pay = remaining < os ? remaining : os;
      _payController(s).text = pay > 0 ? _plain(pay) : '';
      remaining -= pay;
    }
  }

  Future<void> _createConsumerNumber(List<Statement> rows) async {
    FocusScope.of(context).unfocus();

    // Only installments that have a "To Pay" amount are sent.
    final lines = [
      for (final s in rows)
        if (_entered(_payController(s)) > 0)
          ChallanLine(
            paymentType: s.paymentType,
            installmentNo: s.installmentNo,
            installmentDate: s.dates.year <= 1
                ? null
                : DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(s.dates),
            originalDueAmt: s.dueAmt,
            amountReceived: s.amtReceived,
            amountOutstanding: s.osAmt,
            challanAmount: _entered(_payController(s)) / 100,
          ),
    ];

    final result = await _challanController.createChallan(
      brnCode: widget.brnCode,
      registrationNo: widget.registrationNo,
      totalAmount: _entered(_totalController) / 100,
      lines: lines,
    );
    if (!mounted || result == null) return;

    if (result.success) {
      // Clear the form so the same challan is not created twice.
      setState(() {
        _totalController.clear();
        for (final c in _payControllers.values) {
          c.clear();
        }
        _autoAdjust = false;
      });
    }
    _showResult(result);
  }

  Widget _resultRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _text(12, FontWeight.w500, _muted)),
            Text(value, style: _text(13, FontWeight.w700)),
          ],
        ),
      );

  void _showResult(SaveChallanResponse result) {
    final number = result.consumerNumber;
    var copied = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          icon: Icon(
            result.success ? Icons.check_circle : Icons.error,
            color: result.success ? _green : _red,
            size: 48,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(result.message, textAlign: TextAlign.center),
              if (result.challanNo.isNotEmpty) ...[
                const SizedBox(height: 16),
                _resultRow('Challan No', result.challanNo),
                _resultRow('Batch No', result.batchNo),
                if (result.taxAmount != null)
                  _resultRow('Tax', _money(_paisa(result.taxAmount!))),
                if (result.netAmount != null)
                  _resultRow('Net Amount', _money(_paisa(result.netAmount!))),
              ],
              if (number.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Consumer Number',
                    style: _text(12, FontWeight.w500, _muted)),
                const SizedBox(height: 4),
                SelectableText(number, style: _text(18, FontWeight.w800)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: number));
                    if (dialogContext.mounted) {
                      setDialogState(() => copied = true);
                    }
                  },
                  icon: Icon(copied ? Icons.check : Icons.copy, size: 18),
                  label: Text(copied ? 'Copied' : 'Copy'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PayOnlineStatementController>();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppHeaderBar(
        backgroundColor: AppColors.appColor,
        title: const Text(
          'Create Consumer Number',
          style: TextStyle(
              color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => SafeNav.back(),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading(widget.registrationNo)) {
          return const Center(child: AppLoader(size: 100));
        }

        final allRows = controller.statementFor(widget.registrationNo);

        // Oldest first; rows without a date go last.
        final rows = allRows.where((s) => s.osAmt > 0).toList()
          ..sort((a, b) {
            if ((a.dates.year <= 1) != (b.dates.year <= 1)) {
              return a.dates.year <= 1 ? 1 : -1;
            }
            final byDate = a.dates.compareTo(b.dates);
            return byDate != 0
                ? byDate
                : a.installmentNo.compareTo(b.installmentNo);
          });

        if (rows.isEmpty) {
          return const Center(
              child: Text('No outstanding installments available.',
                  style: TextStyle(color: AppColors.textInk)));
        }

        final outstanding = _paisa(widget.totalOutstanding);
        final maxPaisa = outstanding < 0 ? 0 : outstanding;

        final total = _entered(_totalController);
        var selected = 0;
        var rowExceeds = false;
        for (final s in rows) {
          final pay = _entered(_payController(s));
          selected += pay;
          if (pay > _paisa(s.osAmt)) rowExceeds = true;
        }

        String? error;
        if (total > maxPaisa || selected > maxPaisa) {
          error = 'Amount cannot exceed ${_money(maxPaisa)}.';
        } else if (rowExceeds) {
          error = 'To Pay cannot exceed the installment outstanding.';
        } else if (total != selected) {
          error = total > selected
              ? '${_money(total - selected)} is still to be adjusted.'
              : 'Selected amount is ${_money(selected - total)} more than Total Amount.';
        }
        final canCreate = error == null && total > 0;

        return Column(
          children: [
            Expanded(
              child: ListView(
                // Keep every field built so typing and focus are not lost.
                cacheExtent: 100000,
                padding: const EdgeInsets.only(bottom: 14),
                children: [
                  _buildTotalCard(rows, maxPaisa),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                    child: Text('Outstanding Installments (${rows.length})',
                        style: _text(15, FontWeight.w800)),
                  ),
                  ...rows.map(_buildInstallment),
                ],
              ),
            ),
            _buildBottomSection(rows, selected, error, canCreate),
          ],
        );
      }),
    );
  }

  // Colors from the app theme; only the progress bar keeps its gold.
  static const _bg = AppColors.pageBg;
  static const _ink = AppColors.textInk;
  static const _muted = AppColors.textMuted;
  static const _line = AppColors.borderSoft;
  static const _green = AppColors.creditGreen;
  static const _red = AppColors.debitRed;
  static const _gold = Color(0xFFF2C66D);

  TextStyle _text(double size,
      [FontWeight weight = FontWeight.w500, Color color = _ink]) =>
      TextStyle(fontSize: size, fontWeight: weight, color: color);

  BoxDecoration get _panel => BoxDecoration(
    color: AppColors.whiteBg,
    borderRadius: BorderRadius.circular(14),
  );

  Widget _buildTotalCard(List<Statement> rows, int maxPaisa) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.appColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Maximum payable',
                    style: _text(13, FontWeight.w500, Colors.white70)),
                const SizedBox(height: 4),
                Text(_money(maxPaisa),
                    style: _text(32, FontWeight.w800, Colors.white)),
                const SizedBox(height: 4),
                Text('Reg. No ${widget.registrationNo}',
                    style: _text(12, FontWeight.w500, Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _panel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Total Amount',
                    style: _text(13, FontWeight.w600, _muted)),
                const SizedBox(height: 10),
                _amountField(
                  _totalController,
                  fontSize: 28,
                  color: AppColors.appColor,
                  onChanged: (_) => setState(() {
                    if (_autoAdjust) _allocate(rows, maxPaisa);
                  }),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  value: _autoAdjust,
                  contentPadding: EdgeInsets.zero,
                  activeColor: Colors.white,
                  activeTrackColor: AppColors.appColor,
                  title: Text('Auto Adjustment',
                      style: _text(13, FontWeight.w700)),
                  subtitle: Text('Oldest due date is paid first',
                      style: _text(11, FontWeight.w400, _muted)),
                  onChanged: (value) => setState(() {
                    _autoAdjust = value;
                    if (_autoAdjust) _allocate(rows, maxPaisa);
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstallment(Statement s) {
    final field = _payController(s);
    final pay = _entered(field);
    final os = _paisa(s.osAmt);
    final invalid = pay > os;

    return Container(
      key: ValueKey(_rowKey(s)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: _panel,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.appColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.calendar_month_rounded,
                    size: 22, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${s.paymentType} #${s.installmentNo}',
                        style: _text(13, FontWeight.w700)),
                    Text(_formatDate(s.dates),
                        style: _text(11, FontWeight.w400, _muted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_money(os), style: _text(14, FontWeight.w800)),
                  Text('Received: ${_money(_paisa(s.amtReceived))}',
                      style: _text(11, FontWeight.w600, _green)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _badge(
                    pay == 0
                        ? 'Not selected'
                        : invalid
                        ? 'Exceeds balance'
                        : pay == os
                        ? 'Full payment'
                        : 'Partial',
                    pay == 0
                        ? _muted
                        : invalid
                        ? _red
                        : pay == os
                        ? _green
                        : AppColors.appColor,
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: _amountField(
                  field,
                  label: 'To Pay',
                  // A manual edit switches auto adjustment off.
                  onChanged: (_) => setState(() => _autoAdjust = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: os > 0 ? (pay / os).clamp(0.0, 1.0).toDouble() : 0,
              minHeight: 4,
              backgroundColor: _line,
              color: invalid ? _red : _gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: _text(10, FontWeight.w700, color)),
    );
  }

  Widget _amountField(
      TextEditingController controller, {
        required ValueChanged<String> onChanged,
        String? label,
        double fontSize = 14,
        Color color = _ink,
      }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textAlign: TextAlign.end,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      style: _text(fontSize, FontWeight.w700, color),
      cursorColor: AppColors.appColor,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: _text(13, FontWeight.w600, _muted),
        hintText: '0',
        hintStyle: _text(fontSize, FontWeight.w500, _muted),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Text('Rs.', style: _text(12, FontWeight.w500, _muted)),
        ),
        prefixIconConstraints: const BoxConstraints(),
        isDense: true,
        filled: true,
        fillColor: _bg,
        enabledBorder: border(_line),
        focusedBorder: border(AppColors.appColor, 1.5),
      ),
    );
  }

  Widget _buildBottomSection(
      List<Statement> rows, int selected, String? error, bool canCreate) {
    Widget figure(String label, int paisa, CrossAxisAlignment align) => Column(
      crossAxisAlignment: align,
      children: [
        Text(label, style: _text(11, FontWeight.w500, _muted)),
        Text(_money(paisa), style: _text(18, FontWeight.w800)),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: _panel.copyWith(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                figure('Total Amount', _entered(_totalController),
                    CrossAxisAlignment.start),
                figure('Total Selected Amount', selected,
                    CrossAxisAlignment.end),
              ],
            ),
            if (error != null || canCreate) ...[
              const SizedBox(height: 8),
              Text(error ?? 'Amounts match',
                  textAlign: TextAlign.center,
                  style: _text(12, FontWeight.w600,
                      error == null ? _green : _red)),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
              canCreate && !_challanController.isLoading.value
                  ? () => _createConsumerNumber(rows)
                  : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _line,
                disabledForegroundColor: _muted,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                  _challanController.isLoading.value
                      ? 'Please wait...'
                      : 'Create Consumer Number',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}