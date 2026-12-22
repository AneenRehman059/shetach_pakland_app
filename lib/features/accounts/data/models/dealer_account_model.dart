/// Dealer ka aik account (dashboard card par dikhta hai).
class DealerAccount {
  final String id;
  final String title;
  final String accountNo;

  /// Account kis branch / project ka hai (`get-accounts` API ke `brn_code` se).
  /// [branch] = API ka `brn_name` (branch ka naam).
  final String brnCode;
  final String branch;
  final double balance;
  final double totalCredit;
  final double totalDebit;

  const DealerAccount({
    required this.id,
    required this.title,
    required this.accountNo,
    this.brnCode = '',
    required this.branch,
    required this.balance,
    required this.totalCredit,
    required this.totalDebit,
  });

  /// IBAN number: `brn_code` - `account_no` (darmiyan me dash). Account no alag rehta hai.
  /// API calls me ab bhi sirf `accountNo` / `id` jata hai.
  String get ibanNo => brnCode.isEmpty ? accountNo : '$brnCode-$accountNo';

  static String _s(dynamic v) {
    if (v == null) return '';
    final s = v.toString().trim();
    return s.toLowerCase() == 'null' ? '' : s;
  }

  static double _d(dynamic v) => double.tryParse(_s(v).replaceAll(',', '')) ?? 0;

  /// `get-accounts` API ka aik item.
  /// short_title null / 'N/A' ho to type khali rehta hai (chip nahi dikhta).
  factory DealerAccount.fromJson(Map<String, dynamic> j) {
    final accountNo = _s(j['account_no']);
    final shortTitle = _s(j['short_title']);
    return DealerAccount(
      id: accountNo,
      title: _s(j['account_title']),
      accountNo: accountNo,
      brnCode: _s(j['brn_code']),
      branch: _s(j['brn_name']),
      balance: _d(j['balance']),
      totalCredit: 0,
      totalDebit: 0,
    );
  }
}

/// Account history ki aik entry (debit ya credit).
class AccountTransaction {
  /// Ye entry kis account ki hai (API ke `account_no` se).
  final String accountNo;
  final DateTime date;
  final String description;
  final String reference;
  final double debit;
  final double credit;

  /// `get-transactions` API running balance nahi deti, is liye null ho sakta hai.
  final double? balance;

  const AccountTransaction({
    this.accountNo = '',
    required this.date,
    required this.description,
    this.reference = '',
    required this.debit,
    required this.credit,
    this.balance,
  });

  bool get isCredit => credit > 0;
  double get amount => isCredit ? credit : debit;

  static double _d(dynamic v) =>
      double.tryParse((v ?? '').toString().replaceAll(',', '')) ?? 0;

  /// `get-transactions` API ka aik item:
  /// account_no, voucher_date, cr_amount, dr_amount, transaction_narration.
  factory AccountTransaction.fromJson(Map<String, dynamic> j) {
    final narration = (j['transaction_narration'] ?? '').toString().trim();
    return AccountTransaction(
      accountNo: (j['account_no'] ?? '').toString().trim(),
      date: DateTime.tryParse((j['voucher_date'] ?? '').toString()) ??
          DateTime(2000),
      description: narration.toLowerCase() == 'null' ? '' : narration,
      debit: _d(j['dr_amount']),
      credit: _d(j['cr_amount']),
    );
  }
}