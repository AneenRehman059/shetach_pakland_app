class PendingChallanResponse {
  final bool error;
  final String statusCode;
  final String message;
  final List<PendingChallan> challans;

  PendingChallanResponse({
    required this.error,
    required this.statusCode,
    required this.message,
    required this.challans,
  });

  factory PendingChallanResponse.fromJson(
      Map<String, dynamic> json,
      ) {
    return PendingChallanResponse(
      error: json['error'] == true,
      statusCode: json['StatusCode']?.toString() ?? '',
      message: json['Message']?.toString() ?? '',
      challans: (json['obj'] as List? ?? [])
          .map(
            (e) => PendingChallan.fromJson(
          Map<String, dynamic>.from(e),
        ),
      )
          .toList(),
    );
  }
}

class PendingChallan {
  final int paymentNo;
  final double dueAmount;
  final DateTime? dueDate;
  final DateTime? expiryDate;
  final String challanId;
  final String registrationNo;
  final String idNo;
  final List<PendingChallanDetail> details;

  PendingChallan({
    required this.paymentNo,
    required this.dueAmount,
    required this.dueDate,
    required this.expiryDate,
    required this.challanId,
    required this.registrationNo,
    required this.idNo,
    required this.details,
  });

  factory PendingChallan.fromJson(
      Map<String, dynamic> json,
      ) {
    return PendingChallan(
      paymentNo: PendingChallan._toInt(json['payment_no']),

      dueAmount: _toDouble(json['due_amount']),

      dueDate: DateTime.tryParse(
        json['due_date']?.toString() ?? '',
      ),

      expiryDate: DateTime.tryParse(
        json['expiry_date']?.toString() ?? '',
      ),

      challanId: json['challan_id']?.toString() ?? '',
      registrationNo:
      json['registration_no']?.toString() ?? '',
      idNo: json['id_no']?.toString() ?? '',

      details: (json['details'] as List? ?? [])
          .map(
            (e) => PendingChallanDetail.fromJson(
          Map<String, dynamic>.from(e),
        ),
      )
          .toList(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return num.tryParse(value?.toString() ?? '')?.toInt() ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class PendingChallanDetail {
  final int paymentNo;
  final int installmentNo;
  final String registrationNo;
  final String paymentType;
  final double dueAmount;
  final String idNo;
  final String challanType;

  PendingChallanDetail({
    required this.paymentNo,
    required this.installmentNo,
    required this.registrationNo,
    required this.paymentType,
    required this.dueAmount,
    required this.idNo,
    required this.challanType,
  });

  factory PendingChallanDetail.fromJson(
      Map<String, dynamic> json,
      ) {
    return PendingChallanDetail(
      paymentNo: PendingChallan._toInt(json['payment_no']),

      installmentNo: PendingChallan._toInt(json['installment_no']),

      registrationNo:
      json['registration_no']?.toString() ?? '',

      paymentType: json['payment_type']?.toString() ?? '',

      dueAmount: PendingChallan._toDouble(
        json['due_amount'],
      ),

      idNo: json['id_no']?.toString() ?? '',

      challanType: json['challan_type']?.toString() ?? '',
    );
  }
}