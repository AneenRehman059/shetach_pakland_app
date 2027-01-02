
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/utils/safe_nav.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/features/billing/presentation/controllers/pending_challan_controller.dart';

class PendingChallanDetailsScreen extends StatelessWidget {
  final String registrationNo;
  final String brnCode;
  const PendingChallanDetailsScreen({
    super.key,
    required this.registrationNo,
    required this.brnCode,
  });

  String _currency(double amount) {
    return 'Rs. ${NumberFormat('#,##0.00').format(amount)}';
  }

  String _date(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PendingChallanController>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppHeaderBar(
        backgroundColor: AppColors.appColor,
        title: const Text(
          'Pending Challans',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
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
        if (controller.isLoading(registrationNo)) {
          return const Center(child: AppLoader(size: 100));
        }

        final rows = controller.challansFor(registrationNo);

        if (controller.errorFor(registrationNo) != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 45,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load pending challans',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      controller.fetchPendingChallans(
                        regNo: registrationNo,
                        brnCode: brnCode,
                        forceRefresh: true,
                      );
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (rows.isEmpty) {
          return const Center(
            child: Text(
              'No pending challans available',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Registration No: $registrationNo',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF252A32),
              ),
            ),

            const SizedBox(height: 16),

            ...rows.map((challan) {
              return Card(
                margin: const EdgeInsets.only(bottom: 13),
                elevation: 1.5,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: AppColors.appColor.withValues(alpha: 0.15),
                  ),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(
                      15,
                      0,
                      15,
                      16,
                    ),
                    iconColor: AppColors.appColor,
                    collapsedIconColor: AppColors.appColor,
                    title: Text(
                      'Challan #${challan.paymentNo}',
                      style: TextStyle(
                        color: AppColors.appColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        _currency(challan.dueAmount),
                        style: const TextStyle(
                          color: Color(0xFF252A32),
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    children: [
                      _detailRow(
                        'Challan ID',
                        challan.challanId,
                      ),
                      _detailRow(
                        'Registration No',
                        challan.registrationNo,
                      ),
                      _detailRow(
                        'ID No',
                        challan.idNo,
                      ),
                      _detailRow(
                        'Due Date',
                        _date(challan.dueDate),
                      ),
                      _detailRow(
                        'Expiry Date',
                        _date(challan.expiryDate),
                      ),

                      const Divider(height: 24),

                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Challan Details',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF252A32),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      ...challan.details.map((detail) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 9),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.appColor.withValues(alpha: 0.055),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              _detailRow(
                                'Installment No',
                                detail.installmentNo.toString(),
                              ),
                              _detailRow(
                                'Payment No',
                                detail.paymentNo.toString(),
                              ),
                              _detailRow(
                                'Payment Type',
                                detail.paymentType,
                              ),
                              _detailRow(
                                'Challan Type',
                                detail.challanType,
                              ),
                              _detailRow(
                                'Registration No',
                                detail.registrationNo,
                              ),
                              _detailRow(
                                'ID No',
                                detail.idNo,
                              ),
                              _detailRow(
                                'Due Amount',
                                _currency(detail.dueAmount),
                                valueColor: AppColors.appColor,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: AppColors.appColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL PENDING',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      _currency(
                        controller.totalPendingAmount(registrationNo),
                      ),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _detailRow(
      String title,
      String value, {
        Color? valueColor,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                color: valueColor ?? const Color(0xFF252A32),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

