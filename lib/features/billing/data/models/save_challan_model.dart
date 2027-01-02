class ChallanLine {
  final String paymentType;
  final int installmentNo;
  final String? installmentDate;
  final double originalDueAmt;
  final double amountReceived;
  final double amountOutstanding;
  final double challanAmount;

  ChallanLine({
    required this.paymentType,
    required this.installmentNo,
    required this.installmentDate,
    required this.originalDueAmt,
    required this.amountReceived,
    required this.amountOutstanding,
    required this.challanAmount,
  });

  Map<String, dynamic> toJson() => {
    'sr_no': 0,
    'payment_type':
    paymentType.toLowerCase() == 'installment' ? 'INST' : paymentType,
    'payment_desc': paymentType.toUpperCase(),
    'installment_no': installmentNo,
    'installment_date': installmentDate,
    'original_due_amt': 0, // temporary, was originalDueAmt
    'amount_received': amountReceived,
    'amount_outstanding': amountOutstanding,
    'challan_amount': challanAmount,
    'tax_amt': 0,
    'payment_status': '',
    'tax_flag_yes': true,
    'advance_tax_flag_yes': true,
    'tax_type': '',
    'member_category_resolved': '',
    'applicable_tax_per': 0,
    'applicable_tax_amt': 0,
    'net_payable': 0,
    'tax_error_message': '',
  };
}

class SaveChallanRequest {
  final String brnCode;
  final String registrationNo;
  final String challanDate;
  final double totalChallanAmount;
  final List<ChallanLine> lines;
  final String postBy;

  SaveChallanRequest({
    required this.brnCode,
    required this.registrationNo,
    required this.challanDate,
    required this.totalChallanAmount,
    required this.lines,
    required this.postBy,
  });

  Map<String, dynamic> toJson() => {
    'brn_code': brnCode,
    'registration_no': registrationNo,
    'challan_date': challanDate,
    'challan_expiry_date': challanDate,
    'total_challan_amount': totalChallanAmount,
    'batch_no': 0,
    'challan_no': 0,
    'challan_remarks': 'Mobile App',
    'lines': lines.map((line) => line.toJson()).toList(),
    'auto_finalize': true,
    'post_by': postBy,
  };
}

class SaveChallanResponse {
  final bool success;
  final String message;
  final String consumerNumber;
  final String challanNo;
  final String batchNo;
  final double? taxAmount;
  final double? netAmount;

  SaveChallanResponse({
    required this.success,
    required this.message,
    this.consumerNumber = '',
    this.challanNo = '',
    this.batchNo = '',
    this.taxAmount,
    this.netAmount,
  });

  factory SaveChallanResponse.fromJson(Map<String, dynamic> json) {
    final success = json['StatusCode']?.toString() == '200';
    // Details are read only from a successful response.
    final data = success && json['obj'] is Map ? json['obj'] as Map : const {};

    return SaveChallanResponse(
      success: success,
      message: json['Message']?.toString() ?? 'No message from server.',
      // The API spells this key "consuconsumer_number".
      consumerNumber: data['consuconsumer_number']?.toString() ?? '',
      challanNo: data['ChallanNo']?.toString() ?? '',
      batchNo: data['BatchNo']?.toString() ?? '',
      taxAmount: num.tryParse('${data['TaxAmount']}')?.toDouble(),
      netAmount: num.tryParse('${data['NetAmount']}')?.toDouble(),
    );
  }
}