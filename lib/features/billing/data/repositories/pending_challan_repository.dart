
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pakland/core/constants/api_constant.dart';
import 'package:pakland/features/billing/data/models/pending_challan_model.dart';

class PendingChallanRepository {
  Future<List<PendingChallan>> getPendingChallans({
    required String regNo,
    required String brnCode,
  }) async {
    final uri = Uri.parse(
      ApiConstants.getPendingChallans,
    ).replace(
      queryParameters: {
        'brn_code': brnCode,
        'registration_no': regNo,
      },
    );

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ).timeout(
      const Duration(seconds: 30),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load pending challans '
            '(code: ${response.statusCode})',
      );
    }

    final decoded =
    jsonDecode(response.body) as Map<String, dynamic>;

    final result = PendingChallanResponse.fromJson(decoded);

    if (result.error) {
      throw Exception(
        result.message.isNotEmpty
            ? result.message
            : 'Unable to load pending challans',
      );
    }

    return result.challans;
  }
}

