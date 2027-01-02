

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/core/utils/safe_nav.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';

import 'package:pakland/features/billing/data/models/get_statement_model.dart';
import 'package:pakland/features/billing/presentation/controllers/pay_online_statement_controller.dart';

class ConsumerNumberScreen extends StatefulWidget {
  final String registrationNo;
  final String brnCode;
  final double pendingChallanAmount;

  const ConsumerNumberScreen({
    super.key,
    required this.registrationNo,
    required this.brnCode,
    required this.pendingChallanAmount,
  });

  @override
  State<ConsumerNumberScreen> createState() =>
      _ConsumerNumberScreenState();
}

class _ConsumerNumberScreenState extends State<ConsumerNumberScreen> {

  /// Stores the amount entered against each installment.
  final Map<int, double> _selectedAmounts = {};

  String _formatCurrency(double amount) {
    final amountStr = amount.toStringAsFixed(0);
    final buffer = StringBuffer();

    for (int i = 0; i < amountStr.length; i++) {
      if (i > 0 && (amountStr.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(amountStr[i]);
    }

    return 'Rs. ${buffer.toString()}';
  }

  String _formatDate(DateTime date) {
    return date.year <= 1
        ? '-'
        : DateFormat('dd/MM/yyyy').format(date);
  }

  double get _selectedTotal {
    return _selectedAmounts.values.fold<double>(
      0,
          (sum, amount) => sum + amount,
    );
  }

  double _getNetOutstanding(double totalOutstanding) {
    return (totalOutstanding - widget.pendingChallanAmount)
        .clamp(0.0, double.infinity);
  }

  bool _hasInvalidAmounts(List<Statement> rows) {
    for (int i = 0; i < rows.length; i++) {
      final selectedAmount = _selectedAmounts[i] ?? 0;

      if (selectedAmount < 0 || selectedAmount > rows[i].osAmt) {
        return true;
      }
    }

    return false;
  }

  void _onAmountChanged(int index, String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _selectedAmounts.remove(index);
      } else {
        _selectedAmounts[index] =
            double.tryParse(value) ?? 0;
      }
    });
  }

  void _createConsumerNumber(double amount) {

    // Bank API integration will be added here later.
    // Send registrationNo, brnCode and selected installment
    // amounts to the bank API.

    Get.snackbar(
      'Consumer Number',
      'Consumer number will be generated for ${_formatCurrency(amount)}',
      backgroundColor: AppColors.appColor,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PayOnlineStatementController>();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),

      appBar: AppHeaderBar(
        backgroundColor: AppColors.appColor,
        title: const Text(
          'Create Consumer Number',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.white,
          ),
          onPressed: () => SafeNav.back(),
        ),
      ),

      body: Obx(() {

        if (controller.isLoading(widget.registrationNo)) {
          return const Center(
            child: AppLoader(size: 100),
          );
        }

        final allRows =
        controller.statementFor(widget.registrationNo);

        // Only installments having outstanding amounts.
        final rows = allRows
            .where((s) => s.osAmt > 0)
            .toList();

        if (rows.isEmpty) {
          return const Center(
            child: Text(
              'No outstanding installments available.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        final totalOutstanding = allRows.fold<double>(
          0,
              (sum, row) => sum + row.osAmt,
        );

        final netOutstanding =
        _getNetOutstanding(totalOutstanding);

        final invalidAmounts = _hasInvalidAmounts(rows);

        final exceedsAvailable =
            _selectedTotal > netOutstanding;

        final canCreate =
            _selectedTotal > 0 &&
                !invalidAmounts &&
                !exceedsAvailable;

        return Column(
          children: [

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  14, 16, 14, 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ACCOUNT SUMMARY
                    _buildAccountSummary(
                      totalOutstanding,
                      netOutstanding,
                    ),

                    const SizedBox(height: 22),

                    // TABLE HEADING
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          color: AppColors.appColor,
                          size: 22,
                        ),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'Outstanding Installments',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF252A32),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 7),

                    Text(
                      'Enter the amount you want to pay against each installment.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    const SizedBox(height: 15),

                    // INSTALLMENT TABLE
                    _buildTable(rows),

                    const SizedBox(height: 16),

                    // AVAILABLE BALANCE INFORMATION
                    _buildAvailableBalance(netOutstanding),

                    const SizedBox(height: 15),

                    // VALIDATION MESSAGE
                    if (exceedsAvailable || invalidAmounts)
                      _buildValidationMessage(
                        exceedsAvailable
                            ? 'Selected amount cannot exceed the net outstanding amount.'
                            : 'An installment payment cannot exceed its outstanding amount.',
                      ),
                  ],
                ),
              ),
            ),

            // BOTTOM PAYMENT SECTION
            _buildBottomSection(
              canCreate: canCreate,
              selectedTotal: _selectedTotal,
              onCreate: () {
                _createConsumerNumber(_selectedTotal);
              },
            ),
          ],
        );
      }),
    );
  }

  // --------------------------------------------------
  // ACCOUNT SUMMARY
  // --------------------------------------------------

  Widget _buildAccountSummary(
      double totalOutstanding,
      double netOutstanding,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.appColor,
            Color.lerp(
              AppColors.appColor,
              Colors.black,
              0.25,
            )!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.appColor.withOpacity(0.20),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 23,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Outstanding Summary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 7),

          Text(
            'Registration No: ${widget.registrationNo}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 20),

          _buildSummaryRow(
            'Total Outstanding',
            totalOutstanding,
          ),

          const SizedBox(height: 12),

          _buildSummaryRow(
            'Pending Challans',
            widget.pendingChallanAmount,
            deduction: true,
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              color: Colors.white30,
              height: 1,
            ),
          ),

          _buildSummaryRow(
            'Net Available Outstanding',
            netOutstanding,
            highlight: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
      String title,
      double amount, {
        bool deduction = false,
        bool highlight = false,
      }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(
                highlight ? 1 : 0.75,
              ),
              fontSize: highlight ? 13 : 12,
              fontWeight: highlight
                  ? FontWeight.w800
                  : FontWeight.w600,
            ),
          ),
        ),

        const SizedBox(width: 8),

        Flexible(
          child: Text(
            '${deduction ? '- ' : ''}${_formatCurrency(amount)}',
            textAlign: TextAlign.end,
            style: TextStyle(
              color: Colors.white,
              fontSize: highlight ? 15 : 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // OUTSTANDING INSTALLMENT TABLE
  // --------------------------------------------------


  Widget _buildTable(List<Statement> rows) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Table(
          defaultVerticalAlignment:
          TableCellVerticalAlignment.middle,

          // Automatically adapt columns to screen width.
          columnWidths: const {
            0: FlexColumnWidth(0.65),
            1: FlexColumnWidth(1.15),
            2: FlexColumnWidth(1.15),
            3: FlexColumnWidth(1.25),
            4: FlexColumnWidth(1.35),
          },

          border: TableBorder.all(
            color: Colors.grey.shade300,
            width: 0.7,
          ),

          children: [
            TableRow(
              decoration: BoxDecoration(
                color: AppColors.appColor,
              ),
              children: [
                _headerCell('Inst #'),
                _headerCell('Date'),
                _headerCell('Type'),
                _headerCell('Outstanding'),
                _headerCell('To Pay'),
              ],
            ),

            ...rows.asMap().entries.map((entry) {
              final index = entry.key;
              final s = entry.value;

              final selected =
                  _selectedAmounts[index] ?? 0;

              final invalid = selected > s.osAmt;

              return TableRow(
                decoration: BoxDecoration(
                  color: index.isEven
                      ? Colors.grey.shade50
                      : Colors.white,
                ),
                children: [
                  _dataCell(
                    s.installmentNo.toString(),
                    alignment: Alignment.center,
                  ),

                  _dataCell(
                    _formatDate(s.dates),
                    alignment: Alignment.center,
                  ),

                  _dataCell(
                    s.paymentType,
                    alignment: Alignment.center,
                    wrap: true,
                  ),

                  _dataCell(
                    _formatCurrency(s.osAmt),
                    alignment: Alignment.center,
                    bold: true,
                  ),

                  _buildAmountInput(
                    index: index,
                    maxAmount: s.osAmt,
                    invalid: invalid,
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }


  Widget _headerCell(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
        horizontal: 6,
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _dataCell(
      String text, {
        Alignment alignment = Alignment.centerLeft,
        bool bold = false,
        bool wrap = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 12,
        horizontal: 6,
      ),
      child: wrap
          ? Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          color: Colors.black87,
          fontWeight: bold
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      )
          : FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            color: Colors.black87,
            fontWeight: bold
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // TO PAY INPUT
  // --------------------------------------------------

  Widget _buildAmountInput({
    required int index,
    required double maxAmount,
    required bool invalid,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
        vertical: 6,
      ),
      child: TextFormField(
        key: ValueKey('installment_amount_$index'),
        initialValue: _selectedAmounts[index]?.toStringAsFixed(0) ?? '',

        keyboardType: TextInputType.number,

        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],

        onChanged: (value) {
          _onAmountChanged(index, value);
        },

        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: invalid
              ? Colors.red.shade700
              : AppColors.appColor,
        ),

        decoration: InputDecoration(
          hintText: '0',
          prefixText: 'Rs. ',
          prefixStyle: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
          hintStyle: TextStyle(
            color: Colors.grey.shade400,
            fontSize: 11,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 3,
            vertical: 10,
          ),
          filled: true,
          fillColor: invalid
              ? Colors.red.shade50
              : const Color(0xFFF0F5F5),
          isDense: true,
          errorText: invalid ? 'Exceeds balance' : null,
          errorStyle: const TextStyle(fontSize: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: Colors.grey.shade300,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: invalid
                  ? Colors.red.shade300
                  : Colors.grey.shade300,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: AppColors.appColor,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // AVAILABLE BALANCE
  // --------------------------------------------------

  Widget _buildAvailableBalance(double netOutstanding) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.appColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: AppColors.appColor.withOpacity(0.15),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppColors.appColor,
            size: 21,
          ),

          const SizedBox(width: 10),

          const Expanded(
            child: Text(
              'Maximum amount available for payment',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF454B52),
              ),
            ),
          ),

          Text(
            _formatCurrency(netOutstanding),
            style: TextStyle(
              color: AppColors.appColor,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValidationMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.red.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: Colors.red.shade700,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BOTTOM SELECTED AMOUNT AND BUTTON
  // --------------------------------------------------

  Widget _buildBottomSection({
    required bool canCreate,
    required double selectedTotal,
    required VoidCallback onCreate,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        16, 16, 16, 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Selected Amount',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF252A32),
                  ),
                ),

                Text(
                  _formatCurrency(selectedTotal),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: AppColors.appColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              height: 53,
              child: ElevatedButton(
                onPressed: canCreate ? onCreate : null,

                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  disabledBackgroundColor:
                  Colors.grey.shade300,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),

                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      size: 21,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Create Consumer Number',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
