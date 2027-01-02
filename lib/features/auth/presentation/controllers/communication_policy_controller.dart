import 'package:get/get.dart';

import 'package:pakland/features/auth/data/repositories/communication_policy_repo.dart';
import 'package:pakland/features/auth/domain/usecases/communication_policy_usecase.dart';

/// The 3 OTP methods the SignUp / Forgot Password screens can show.
enum OtpMethodOption { sms, email, whatsapp }

/// Value sent to the API (`otp_via`) and label shown on screen.
extension OtpMethodOptionX on OtpMethodOption {
  String get value {
    if (this == OtpMethodOption.whatsapp) return 'whatsapp';
    if (this == OtpMethodOption.email) return 'email';
    return 'sms';
  }

  String get label {
    if (this == OtpMethodOption.whatsapp) return 'WHATSAPP';
    if (this == OtpMethodOption.email) return 'EMAIL';
    return 'SMS';
  }
}

class CommunicationPolicyController extends GetxController {
  final CommunicationPolicyUseCase _communicationPolicyUseCase =
  CommunicationPolicyUseCase(CommunicationPolicyRepository());

  static const String unavailableTitle = 'Service Unavailable';
  static const String unavailableMessage =
      'OTP verification is currently unavailable. '
      'Please try again later or contact our support team.';

  var isLoading = false.obs;

  /// true only when the API returns `obj: null`.
  var isUnavailable = false.obs;

  Future<void>? _pendingFetch;

  /// Which single OTP method should be shown/selected on the screen.
  /// `null` until the API returns a policy (and if it returns none or fails).
  final otpMethod = Rxn<OtpMethodOption>();

  @override
  void onInit() {
    super.onInit();
    fetchCommunicationPolicy();
  }

  /// Agar request pehle se chal rahi hai to usi ka wait hota hai.
  Future<void> fetchCommunicationPolicy() =>
      _pendingFetch ??= _fetch().whenComplete(() => _pendingFetch = null);

  Future<void> _fetch() async {
    try {
      isLoading.value = true;
      otpMethod.value = null;
      isUnavailable.value = false;
      final policy = await _communicationPolicyUseCase();

      if (policy == null) {
        isUnavailable.value = true;
        return;
      }

      final keyCode = policy.keyCode.trim().toLowerCase();

      if (keyCode == 'via_waba' || keyCode == 'whatsapp') {
        otpMethod.value = OtpMethodOption.whatsapp;
      } else if (keyCode == 'itel' || keyCode == 'telenor') {
        otpMethod.value = OtpMethodOption.sms;
      } else if (keyCode == 'email') {
        otpMethod.value = OtpMethodOption.email;
      } else {
        // Unknown key_code (e.g. via_ladder) - fall back to SMS.
        otpMethod.value = OtpMethodOption.sms;
      }
    } catch (e) {
      // No policy: keep null so the OTP method section stays hidden.
      print("Failed to fetch communication policy: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
