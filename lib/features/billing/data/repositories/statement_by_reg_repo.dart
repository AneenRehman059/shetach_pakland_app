import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pakland/core/constants/api_constant.dart';
import 'package:pakland/features/billing/data/models/get_statement_model.dart';

class StatementByRegRepository {
  /// GET /api/ReportExecl/GetStamentByReg_no?reg_no=..&brn_code=..
  Future<List<Statement>> getStatement({
    required String regNo,
    required String brnCode,
  }) async {
    final uri = Uri.parse(ApiConstants.getStatementByRegNoUrl).replace(
      queryParameters: {'reg_no': regNo, 'brn_code': brnCode},
    );

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Failed to load statement (code: ${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final result = ContractResponse.fromJson(decoded);

    if (decoded['error'] == true) {
      throw Exception(result.message);
    }
    return result.obj.statementList;
  }
}
