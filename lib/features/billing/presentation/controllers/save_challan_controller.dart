import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pakland/features/billing/data/models/save_challan_model.dart';
import 'package:pakland/features/billing/data/repositories/save_challan_repository.dart';

class SaveChallanController extends GetxController {
  final SaveChallanRepository _repo = SaveChallanRepository();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  final RxBool isLoading = false.obs;

  /// Returns null if a request is already running.
  Future<SaveChallanResponse?> createChallan({
    required String brnCode,
    required String registrationNo,
    required double totalAmount,
    required List<ChallanLine> lines,
  }) async {
    if (isLoading.value) return null;
    isLoading.value = true;

    try {
      final userId = await _storage.read(key: 'user_id') ?? '';
      if (userId.isEmpty) {
        return SaveChallanResponse(
            success: false, message: 'Please log in again.');
      }

      return await _repo.savePartialChallan(SaveChallanRequest(
        brnCode: brnCode,
        registrationNo: registrationNo,
        challanDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        totalChallanAmount: totalAmount,
        lines: lines,
        postBy: userId,
      ));
    } catch (e) {
      debugPrint('SavePartialChallans error: $e');
      // The server may still have saved it, so warn before a retry.
      return SaveChallanResponse(
        success: false,
        message: 'No confirmation received. Please check your pending '
            'challans before trying again.',
      );
    } finally {
      isLoading.value = false;
    }
  }
}
