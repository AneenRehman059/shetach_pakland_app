
import 'package:get/get.dart';

import 'package:pakland/features/billing/data/models/pending_challan_model.dart';
import 'package:pakland/features/billing/data/repositories/pending_challan_repository.dart';

class PendingChallanController extends GetxController {
  final PendingChallanRepository _repo =
  PendingChallanRepository();

  final RxMap<String, List<PendingChallan>> challans =
      <String, List<PendingChallan>>{}.obs;

  final RxSet<String> loadingRegs = <String>{}.obs;

  final RxMap<String, String> errors =
      <String, String>{}.obs;

  bool isLoading(String regNo) =>
      loadingRegs.contains(regNo);

  List<PendingChallan> challansFor(String regNo) =>
      challans[regNo] ?? const [];

  String? errorFor(String regNo) => errors[regNo];

  bool hasPendingChallans(String regNo) =>
      challansFor(regNo).isNotEmpty;

  double totalPendingAmount(String regNo) {
    return challansFor(regNo).fold<double>(
      0,
          (sum, challan) => sum + challan.dueAmount,
    );
  }

  Future<void> fetchPendingChallans({
    required String regNo,
    required String brnCode,
    bool forceRefresh = false,
  }) async {
    if (regNo.isEmpty || brnCode.isEmpty) return;

    if (loadingRegs.contains(regNo)) return;

    if (!forceRefresh && challans.containsKey(regNo)) {
      return;
    }

    loadingRegs.add(regNo);
    errors.remove(regNo);

    try {
      final result = await _repo.getPendingChallans(
        regNo: regNo,
        brnCode: brnCode,
      );

      challans[regNo] = result;
    } catch (e) {
      errors[regNo] = e.toString();
    } finally {
      loadingRegs.remove(regNo);
    }
  }
}

