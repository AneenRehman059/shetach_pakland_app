import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';
import 'package:pakland/features/accounts/data/repositories/dealer_accounts_repo.dart';

/// Dashboard par dikhne wale accounts ki list (user ke tamam accounts).
class DealerAccountsController extends GetxController {
  final DealerAccountsRepository _repo = DealerAccountsRepository();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  final accounts = <DealerAccount>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final userName = ''.obs;
  final balanceVisible = true.obs;

  /// Dashboard par konsa card select hai + uski recent entries.
  final selected = 0.obs;
  final recent = <AccountTransaction>[].obs;
  final recentLoading = false.obs;
  final recentError = ''.obs;
  int _recentRequestId = 0;
  final Map<String, List<AccountTransaction>> _recentCache = {};

  /// Dashboard par kitni recent entries dikhani hain.
  static const int recentCount = 10;

  /// API date range maangti hai, is liye recent ke liye itne din peeche tak dekhte hain.
  static const int recentLookbackDays = 365;

  String _key(DealerAccount a) => '${a.brnCode}_${a.id}';

  double get totalBalance => accounts.fold(0.0, (s, a) => s + a.balance);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> select(int index) async {
    selected.value = index;
    await loadRecent();
  }

  Future<void> loadRecent() async {
    if (accounts.isEmpty) {
      recent.clear();
      return;
    }
    final requestId = ++_recentRequestId;
    final index = selected.value.clamp(0, accounts.length - 1).toInt();
    final account = accounts[index];
    recentError.value = '';
    final cached = _recentCache[_key(account)];
    if (cached != null) {
      recent.value = cached;
    } else {
      recent.clear();
      recentLoading.value = true;
    }
    try {
      final today = DateTime.now();
      final tx = await _repo.fetchTransactions(
        account.id,
        brnCode: account.brnCode,
        start: today.subtract(const Duration(days: recentLookbackDays)),
        end: today,
      );
      final top = tx.take(recentCount).toList();
      _recentCache[_key(account)] = top;
      // Is dauran user kisi aur card par swipe kar gaya ho to purana result na dikhao.
      if (requestId == _recentRequestId) recent.value = top;
    } catch (e) {
      debugPrint('Recent activity failed (${account.id}): $e');
      if (requestId == _recentRequestId && cached == null) {
        recentError.value = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (requestId == _recentRequestId) recentLoading.value = false;
    }
  }

  Future<void> load() async {
    try {
      if (accounts.isEmpty) isLoading.value = true;
      errorMessage.value = '';

      final userId = await _storage.read(key: 'user_id') ?? '';
      userName.value = await _storage.read(key: 'user_name') ?? '';

      final result = await _repo.fetchAccounts(userId);
      accounts.value = result;
      _recentCache.clear();
      loadRecent();
    } catch (e) {
      if (accounts.isEmpty) {
        errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      isLoading.value = false;
    }
  }

  void toggleBalance() => balanceVisible.value = !balanceVisible.value;

}

enum HistoryFilter { all, debit, credit }

/// Aik account ki debit / credit history.
/// Default: current month (1 tareekh se aaj tak). User start/end date badal sakta hai.
class AccountHistoryController extends GetxController {
  final DealerAccount account;

  /// Account jis branch ka hai uska `brn_code` (account se aata hai).
  String get brnCode => account.brnCode;
  AccountHistoryController(this.account);

  final DealerAccountsRepository _repo = DealerAccountsRepository();

  final transactions = <AccountTransaction>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final filter = HistoryFilter.all.obs;

  /// Balance banking apps ki tarah default me chhupa rehta hai.
  final balanceVisible = false.obs;

  /// Narration par search.
  final searchOpen = false.obs;
  final searchQuery = ''.obs;

  late final startDate = _monthStart().obs;
  late final endDate = _today().obs;

  // Purani request ka jawab nayi request ko overwrite na kare.
  int _requestId = 0;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime _monthStart() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, 1);
  }

  /// Range abhi current month wali (default) hai ya nahi.
  bool get isDefaultRange =>
      startDate.value == _monthStart() && endDate.value == _today();

  void toggleBalance() => balanceVisible.value = !balanceVisible.value;

  void toggleSearch() {
    searchOpen.value = !searchOpen.value;
    if (!searchOpen.value) searchQuery.value = '';
  }

  List<AccountTransaction> get filtered {
    final q = searchQuery.value.trim().toLowerCase();
    return transactions.where((t) {
      if (q.isNotEmpty && !t.description.toLowerCase().contains(q)) {
        return false;
      }
      switch (filter.value) {
        case HistoryFilter.debit:
          return !t.isCredit;
        case HistoryFilter.credit:
          return t.isCredit;
        case HistoryFilter.all:
          return true;
      }
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> setRange(DateTime start, DateTime end) async {
    startDate.value = DateTime(start.year, start.month, start.day);
    endDate.value = DateTime(end.year, end.month, end.day);
    transactions.clear(); // purani range ka data na dikhe
    await load();
  }

  Future<void> resetRange() =>
      setRange(_monthStart(), _today());

  Future<void> load() async {
    final id = ++_requestId;
    try {
      if (transactions.isEmpty) isLoading.value = true;
      errorMessage.value = '';
      final result = await _repo.fetchTransactions(
        account.id,
        brnCode: brnCode,
        start: startDate.value,
        end: endDate.value,
      );
      if (id != _requestId) return;
      transactions.value = result;
    } catch (e) {
      if (id != _requestId) return;
      if (transactions.isEmpty) {
        errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (id == _requestId) isLoading.value = false;
    }
  }
}
