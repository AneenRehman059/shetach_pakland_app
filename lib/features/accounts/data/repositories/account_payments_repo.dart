import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';

/// Payment / Transfer kamyab hone par server ki taraf se milne wali rasid.
class TxReceipt {
  final String reference;
  final DateTime time;
  const TxReceipt({required this.reference, required this.time});
}

/// Payments aur Transfer ki API calls.
///
/// TODO: Dono methods abhi API se connected nahi hain (endpoint / parameters
/// milne par yahin http call likhni hai). Tab tak screens confirm karne par
/// neeche wali exception ka message dikhati hain.
class AccountPaymentsRepository {
  /// [account] se file / registration number ke against [amount] ki payment.
  Future<TxReceipt> submitPayment({
    required DealerAccount account,
    required String fileNo,
    required double amount,
  }) async {
    throw Exception('Payment API is not connected yet.');
  }

  /// Aik hi branch ke [from] account se [to] account me [amount] ka transfer.
  Future<TxReceipt> submitTransfer({
    required DealerAccount from,
    required DealerAccount to,
    required double amount,
  }) async {
    throw Exception('Transfer API is not connected yet.');
  }
}
