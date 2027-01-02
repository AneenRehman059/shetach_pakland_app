import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pakland/core/constants/api_constant.dart';
import 'package:pakland/features/billing/data/models/save_challan_model.dart';

class SaveChallanRepository {
  /// POST /api/MobileAPi/SavePartialChallans
  Future<SaveChallanResponse> savePartialChallan(
      SaveChallanRequest request) async {
    final response = await http
        .post(
          Uri.parse(ApiConstants.savePartialChallansUrl),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(request.toJson()),
        )
        .timeout(const Duration(seconds: 60));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return SaveChallanResponse.fromJson(decoded);
  }
}
