import 'package:get/get.dart';
import 'package:pakland/features/billing/data/models/get_statement_model.dart';
import 'package:pakland/features/billing/data/repositories/statement_by_reg_repo.dart';

/// Holds the installment statement (GetStamentByReg_no) per registration no.
class PayOnlineStatementController extends GetxController {
  final StatementByRegRepository _repo = StatementByRegRepository();

  final RxMap<String, List<Statement>> statements = <String, List<Statement>>{}.obs;
  final RxSet<String> loadingRegs = <String>{}.obs;
  final RxMap<String, String> errors = <String, String>{}.obs;

  bool isLoading(String regNo) => loadingRegs.contains(regNo);
  List<Statement> statementFor(String regNo) => statements[regNo] ?? const [];

  Future<void> fetchStatement({
    required String regNo,
    required String brnCode,
  }) async {
    if (regNo.isEmpty || loadingRegs.contains(regNo)) return;
    loadingRegs.add(regNo);
    errors.remove(regNo);
    try {
      statements[regNo] = await _repo.getStatement(regNo: regNo, brnCode: brnCode);
    } catch (e) {
      errors[regNo] = e.toString();
    } finally {
      loadingRegs.remove(regNo);
    }
  }
}
