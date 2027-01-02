import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:pakland/core/constants/api_constant.dart';
import 'package:pakland/features/auth/data/models/communication_policy_model.dart';
import 'package:pakland/features/auth/domain/repositories/communication_policy_repository.dart';

class CommunicationPolicyRepository implements ICommunicationPolicyRepository {
  @override
  Future<CommunicationPolicyModel?> getCommunicationPolicy() async {
    final uri = Uri.parse(ApiConstants.getCommunicationPolicyUrl);

    final response = await http.get(
      uri,
      headers: {"Content-Type": "application/json"},
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      // obj null: server par koi communication policy set nahi hai
      if (data["obj"] == null) return null;

      if (data["error"] == false) {
        return CommunicationPolicyModel.fromJson(data["obj"]);
      } else {
        throw Exception(data["Message"] ?? "Failed to load communication policy");
      }
    } else {
      throw Exception(
          "Failed (code: ${response.statusCode}) - ${response.body}");
    }
  }
}
