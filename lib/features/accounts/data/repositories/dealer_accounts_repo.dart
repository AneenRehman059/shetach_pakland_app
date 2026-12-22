import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pakland/core/constants/api_constant.dart';
import 'package:pakland/core/network/http_message_mapper.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';

class DealerAccountsRepository {
  static const bool useDemoTransactions = false;
  static const bool includeDemoAccounts = false;

  /// `get-accounts` ab sirf `id_no` leti hai; har account ke saath `brn_code` wapas aata hai.
  Future<List<DealerAccount>> fetchAccounts(String userId) async {
    var apiAccounts = <DealerAccount>[];
    try {
      apiAccounts = await _fetchAccountsFromApi(userId);
    } catch (e) {
      // Demo accounts ho to screen khali na ho; warna error upar bhej do.
      debugPrint('get-accounts failed: $e');
      if (!includeDemoAccounts) rethrow;
    }
    if (!includeDemoAccounts) return apiAccounts;
    return [...apiAccounts, ..._demoAccounts()];
  }

  /// [start] se [end] (dono din shamil) tak ki transactions, nayi entry sab se upar.
  Future<List<AccountTransaction>> fetchTransactions(
      String accountId, {
        required String brnCode,
        required DateTime start,
        required DateTime end,
      }) async {
    if (useDemoTransactions) {
      await Future.delayed(const Duration(milliseconds: 600));
      return _demoTransactions(accountId);
    }
    return _fetchTransactionsFromApi(accountId,
        brnCode: brnCode, start: start, end: end);
  }

  // ───────────────────────── Real API (TODO) ─────────────────────────

  Future<List<DealerAccount>> _fetchAccountsFromApi(String userId) async {
    final uri = Uri.parse(ApiConstants.getAccountsUrl).replace(
      queryParameters: {
        'id_no': userId,
      },
    );

    final response = await http.get(
      uri,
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

    final status = body['StatusCode']?.toString();
    if (body['error'] == true || (status != null && status != '200')) {
      throw Exception(
          body['Message']?.toString() ?? HttpMessageMapper.getMessage(500));
    }

    final obj = body['obj'];
    if (obj is! List) return [];

    return obj
        .whereType<Map>()
        .map((e) => DealerAccount.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static final DateFormat _apiDate = DateFormat('yyyy/MM/dd');

  Future<List<AccountTransaction>> _fetchTransactionsFromApi(
      String accountId, {
        required String brnCode,
        required DateTime start,
        required DateTime end,
      }) async {
    final uri = Uri.parse(ApiConstants.getTransactionsUrl).replace(
      queryParameters: {
        'brn_code': brnCode,
        'account_no': accountId,
        'start_date': _apiDate.format(start),
        'end_date': _apiDate.format(end),
      },
    );

    debugPrint('get-transactions: $uri');

    final response = await http.get(
      uri,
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

    final status = body['StatusCode']?.toString();
    if (body['error'] == true || (status != null && status != '200')) {
      throw Exception(
          body['Message']?.toString() ?? HttpMessageMapper.getMessage(500));
    }

    final obj = body['obj'];
    if (obj is! List) return [];

    // Sirf selected account ki entries rakho. API agar dusre accounts ki entries
    // bhi bheje to unhe yahin filter kar diya jata hai.
    final wanted = accountId.trim();
    final list = obj
        .whereType<Map>()
        .map((e) => AccountTransaction.fromJson(Map<String, dynamic>.from(e)))
        .where((t) => t.accountNo.isEmpty || t.accountNo == wanted)
        .toList();

    // API sirf date deti hai (time nahi). Nayi date upar; aik hi din ki entries
    // me API ki aakhri entry ko nayi maana gaya hai.
    final indexed = list.asMap().entries.toList()
      ..sort((a, b) {
        final byDate = b.value.date.compareTo(a.value.date);
        return byDate != 0 ? byDate : b.key.compareTo(a.key);
      });
    return indexed.map((e) => e.value).toList();
  }

  // ───────────────────────── Demo data ─────────────────────────

  static const _demoMeta = <Map<String, String>>[
    {'id': 'A1', 'title': 'almalik_developers Dealer Account', 'no': '0012-4587-3301', 'type': 'Current Account', 'branch': 'Lahore Main'},
    {'id': 'A2', 'title': 'Commission Account', 'no': '0012-4587-3302', 'type': 'Savings Account', 'branch': 'Lahore Main'},
    {'id': 'A3', 'title': 'Booking Deposit Account', 'no': '0012-4587-3303', 'type': 'Current Account', 'branch': 'Islamabad'},
  ];

  List<DealerAccount> _demoAccounts() {
    return _demoMeta.map((m) {
      final tx = _demoTransactions(m['id']!);
      final credit = tx.fold<double>(0, (s, t) => s + t.credit);
      final debit = tx.fold<double>(0, (s, t) => s + t.debit);
      return DealerAccount(
        id: m['id']!,
        title: m['title']!,
        accountNo: m['no']!,
        branch: m['branch']!,
        balance: tx.isEmpty ? 0 : (tx.first.balance ?? 0),
        totalCredit: credit,
        totalDebit: debit,
      );
    }).toList();
  }

  List<_Row> _rowsFor(String accountId) {
    switch (accountId) {
      case 'A2':
        return const [
          _Row(60, 'Commission - Plot 112 Block B', 'CM-1021', 0, 85000),
          _Row(41, 'Commission - Plot 87 Block D', 'CM-1044', 0, 120000),
          _Row(28, 'Withdrawal to Bank', 'WD-0310', 100000, 0),
          _Row(12, 'Commission - Plot 45 Block A', 'CM-1090', 0, 95000),
          _Row(3, 'Tax Deduction', 'TX-0077', 9500, 0),
        ];
      case 'A3':
        return const [
          _Row(50, 'Booking Deposit Received', 'BD-5501', 0, 500000),
          _Row(35, 'Booking Refund', 'BR-0112', 150000, 0),
          _Row(20, 'Booking Deposit Received', 'BD-5532', 0, 750000),
          _Row(6, 'Transfer to Company', 'TR-8890', 600000, 0),
        ];
      default:
        return const [
          _Row(75, 'Opening Balance', 'OB-0001', 0, 250000),
          _Row(62, 'Installment Received - File 4521', 'RC-20311', 0, 180000),
          _Row(55, 'Payment to Company', 'PY-3302', 220000, 0),
          _Row(40, 'Installment Received - File 4630', 'RC-20388', 0, 145000),
          _Row(31, 'Service Charges', 'SC-0912', 2500, 0),
          _Row(18, 'Installment Received - File 4712', 'RC-20450', 0, 310000),
          _Row(9, 'Payment to Company', 'PY-3377', 300000, 0),
          _Row(2, 'Installment Received - File 4801', 'RC-20512', 0, 95000),
        ];
    }
  }

  // Purani se nayi tak chalta hai, phir list ulat di jati hai.
  List<AccountTransaction> _demoTransactions(String accountId) {
    final now = DateTime.now();
    var running = 0.0;
    final list = <AccountTransaction>[];
    for (final r in _rowsFor(accountId)) {
      running += r.credit - r.debit;
      list.add(AccountTransaction(
        date: DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: r.daysAgo)),
        description: r.description,
        reference: r.reference,
        debit: r.debit,
        credit: r.credit,
        balance: running,
      ));
    }
    return list.reversed.toList(); // nayi entry sab se upar
  }
}

class _Row {
  final int daysAgo;
  final String description;
  final String reference;
  final double debit;
  final double credit;
  const _Row(this.daysAgo, this.description, this.reference, this.debit,
      this.credit);
}
