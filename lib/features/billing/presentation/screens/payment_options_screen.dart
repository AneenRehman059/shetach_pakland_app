
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';
import 'package:pakland/core/widgets/bottom_app_bar.dart';
import 'package:pakland/features/billing/presentation/controllers/pending_challan_controller.dart';
import 'package:pakland/features/billing/presentation/screens/create_consumer_number_screen.dart';
import 'package:pakland/features/billing/presentation/screens/pay_now_screen.dart';
import 'package:pakland/features/billing/presentation/screens/pending_challan_details_screen.dart';

class PaymentOptionsScreen extends StatelessWidget {
  final String registrationNo;
  final String paymentCode;
  final String brnCode;
  final String brnName;
  final String memberName;
  final String clientId;
  final String blockNo;
  final String unitNo;

  final double totalOutstanding;
  final double totalOverdue;

   PaymentOptionsScreen({
    super.key,
    required this.registrationNo,
    required this.paymentCode,
    required this.brnCode,
    required this.brnName,
    required this.memberName,
    required this.clientId,
    required this.blockNo,
    required this.unitNo,
    required this.totalOutstanding,
    required this.totalOverdue,

  });
  final PendingChallanController pendingController =
  Get.isRegistered<PendingChallanController>()
      ? Get.find<PendingChallanController>()
      : Get.put(PendingChallanController());

  // Amounts received from backend without frontend calculations.

  double get pendingChallanAmount =>
      pendingController.totalPendingAmount(registrationNo);

  double get netOutstanding => totalOutstanding;

  double get netOverdue => totalOverdue;

  String _formatAmount(double amount) {
    final value = amount.round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < value.length; i++) {
      if (i > 0 && (value.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(value[i]);
    }

    return buffer.toString();
  }

  void _payThroughBank() {
    Get.to(() => PaymentScreen(
      registrationNo: registrationNo,
      paymentCode: paymentCode,
      brnCode: brnCode,
      brnName: brnName,
      memberName: memberName,
      overDueAmount: netOverdue,
      totalOutstanding: netOutstanding,
      formattedTotalOutstanding: _formatAmount(netOutstanding),
      formattedTotalOverDue: _formatAmount(netOverdue),
      clientId: clientId,
      blockNo: blockNo,
      unitNo: unitNo,
    ));
  }

  void _createConsumerNumber() {
    Get.to(
          () => ConsumerNumberScreen(
        registrationNo: registrationNo,
        brnCode: brnCode,
        pendingChallanAmount: pendingChallanAmount,
      ),
    );
  }

  void _seeChallanDetails() {
    Get.to(
          () => PendingChallanDetailsScreen(
        registrationNo: registrationNo,
        brnCode: brnCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    pendingController.fetchPendingChallans(
      regNo: registrationNo,
      brnCode: brnCode,
    );
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppHeaderBar(
        title: const Text(
          'Payment Options',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            onPressed: () {
              Get.offAll(() => MainWrapper(initialIndex: 0));
            },
          ),
        ],
      ),

      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// OUTSTANDING AND OVERDUE SUMMARY
              _buildBalanceCard(),

              const SizedBox(height: 24),

              /// PENDING CHALLANS
              _buildPendingChallanCard(),

              const SizedBox(height: 24),

              /// NET PAYABLE SUMMARY
              _buildNetSummaryCard(),

              const SizedBox(height: 28),

              /// PAYMENT METHODS HEADING
              const Text(
                'Choose Payment Method',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF22262E),
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Select how you would like to proceed with your payment.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 18),

              /// PAY THROUGH BANK
              _buildPaymentButton(
                title: 'Pay Through Bank',
                icon: Icons.account_balance_rounded,
                onTap: _payThroughBank,
              ),

              const SizedBox(height: 14),

              // CREATE CONSUMER NUMBER
              _buildPaymentButton(
                title: 'Create Consumer Number',
                icon: Icons.receipt_long_rounded,
                onTap: _createConsumerNumber,
              ),

              const SizedBox(height: 18),

              /// SECURITY NOTE
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Your payment information is secure',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // OUTSTANDING / OVERDUE CARD
  // --------------------------------------------------

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.appColor,
            Color.lerp(AppColors.appColor, Colors.black, 0.28)!,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.appColor.withAlpha(1),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account Balance',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reg # $registrationNo',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.verified_rounded,
                color: Colors.white70,
                size: 22,
              ),
            ],
          ),

          const SizedBox(height: 22),

          Row(
            children: [
              Expanded(
                child: _buildBalanceTile(
                  title: 'Outstanding Amount',
                  amount: totalOutstanding,
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildBalanceTile(
                  title: 'Overdue Amount',
                  amount: totalOverdue,
                  icon: Icons.schedule_rounded,
                  warning: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceTile({
    required String title,
    required double amount,
    required IconData icon,
    bool warning = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: warning
            ? const Color(0xFFFF7777).withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Colors.white70,
            size: 19,
          ),

          const SizedBox(height: 9),

          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 7),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Rs. ${_formatAmount(amount)}/-',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PENDING CHALLAN CARD
  // --------------------------------------------------


  Widget _buildPendingChallanCard() {
    return Obx(() {
      final isLoading =
      pendingController.isLoading(registrationNo);

      final error =
      pendingController.errorFor(registrationNo);

      final challans =
      pendingController.challansFor(registrationNo);

      final amount =
      pendingController.totalPendingAmount(registrationNo);

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.appColor.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.appColor,
                    size: 23,
                  ),
                ),

                const SizedBox(width: 12),

                const Expanded(
                  child: Text(
                    'Pending Challans',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF252A32),
                    ),
                  ),
                ),

                if (!isLoading && error == null && challans.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1E8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${challans.length} PENDING',
                      style: const TextStyle(
                        color: Color(0xFFE58A39),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7F8),
                borderRadius: BorderRadius.circular(15),
              ),
              child: isLoading
                  ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
                  : error != null
                  ? Column(
                children: [
                  const Text(
                    'Unable to load pending challans',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      pendingController.fetchPendingChallans(
                        regNo: registrationNo,
                        brnCode: brnCode,
                        forceRefresh: true,
                      );
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              )
                  : challans.isEmpty
                  ? const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No Pending Challans',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Pending Challan Amount',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 7),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Rs. ${_formatAmount(amount)}/-',
                      style: TextStyle(
                        color: AppColors.appColor,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (!isLoading && error == null && challans.isNotEmpty) ...[
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: _seeChallanDetails,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.appColor,
                    side: BorderSide(
                      color: AppColors.appColor.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'See Details',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }


  // --------------------------------------------------
  // NET PAYABLE SUMMARY
  // --------------------------------------------------



  Widget _buildNetSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.appColor.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.appColor,
                size: 23,
              ),
              const SizedBox(width: 10),
              const Text(
                'Net Payable Summary',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF252A32),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          _buildNetRow(
            'Net Overdue Amount',
            netOverdue,
            highlight: true,
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),

          _buildNetRow(
            'Net Outstanding Amount',
            netOutstanding,
            highlight: true,
          ),
        ],
      ),
    );
  }


  Widget _buildNetRow(
      String title,
      double amount, {
        bool highlight = false,
      }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: highlight
                  ? AppColors.appColor
                  : Colors.grey.shade600,
            ),
          ),
        ),

        const SizedBox(width: 8),

        Flexible(
          child: Text(
            'Rs. ${_formatAmount(amount)}/-',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.appColor,
            ),
          ),
        ),
      ],
    );
  }


  // Widget _buildNetRow(
  //     String title,
  //     double amount, {
  //       bool deduction = false,
  //       bool highlight = false,
  //     }) {
  //   return Row(
  //     children: [
  //       Expanded(
  //         child: Text(
  //           title,
  //           style: TextStyle(
  //             fontSize: highlight ? 13 : 12,
  //             fontWeight: highlight
  //                 ? FontWeight.w800
  //                 : FontWeight.w600,
  //             color: highlight
  //                 ? AppColors.appColor
  //                 : Colors.grey.shade600,
  //           ),
  //         ),
  //       ),
  //
  //       const SizedBox(width: 8),
  //
  //       Flexible(
  //         child: Text(
  //           '${deduction ? '- ' : ''}Rs. ${_formatAmount(amount)}/-',
  //           textAlign: TextAlign.end,
  //           style: TextStyle(
  //             fontSize: highlight ? 14 : 13,
  //             fontWeight: FontWeight.w800,
  //             color: highlight
  //                 ? AppColors.appColor
  //                 : deduction
  //                 ? const Color(0xFFE58A39)
  //                 : const Color(0xFF252A32),
  //           ),
  //         ),
  //       ),
  //     ],
  //   );
  // }

  // --------------------------------------------------
  // PAYMENT BUTTONS
  // --------------------------------------------------


  Widget _buildPaymentButton({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  })
  {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: AppColors.appColor,
        borderRadius: BorderRadius.circular(17),
        elevation: 3,
        shadowColor: AppColors.appColor.withValues(alpha: 0.25),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 25,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),

                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

