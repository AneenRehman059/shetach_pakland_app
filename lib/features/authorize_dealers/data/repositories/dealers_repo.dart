import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pakland/core/constants/api_constant.dart';
import 'package:pakland/core/network/http_message_mapper.dart';

class DealersRepository {
  /// GetDealers ko batata hai ke sirf authorized dealers chahiye.
  static const String analysisType = 'AUTHOR';

  /// Server ki raw list (cache karne ke liye).
  Future<List<Map<String, dynamic>>> fetchDealersRaw() async {
    final response = await http.get(
      Uri.parse(ApiConstants.getDealersUrl)
          .replace(queryParameters: {'analysis_type': analysisType}),
      headers: {
        'Content-Type': 'application/json',
        'X-API-KEY': ApiConstants.apiKey,
      },
    );

    if (response.statusCode != 200) {
      throw Exception(HttpMessageMapper.getMessage(response.statusCode));
    }

    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic>) {
      throw Exception(HttpMessageMapper.getMessage(500));
    }

    final hasError = body['error'] == true;
    final status = body['StatusCode']?.toString();
    if (hasError || (status != null && status != '200')) {
      throw Exception(body['Message']?.toString() ??
          HttpMessageMapper.getMessage(500));
    }

    final obj = body['obj'];
    if (obj is! List) return [];

    return obj.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
}
