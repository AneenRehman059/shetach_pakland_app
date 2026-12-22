import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/core/widgets/responsive_body.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';
import 'package:pakland/features/accounts/presentation/controllers/dealer_accounts_controller.dart';
import 'package:pakland/features/accounts/presentation/services/account_statement_service.dart';

import '../widget/transaction_tile.dart';

enum _StatementAction { share, printSave }

/// Aik account ki history: Debit / Credit entries, type aur period filter ke saath.
class AccountHistoryScreen extends StatefulWidget {
  final DealerAccount account;
  const AccountHistoryScreen({super.key, required this.account});

  @override
  State<AccountHistoryScreen> createState() => _AccountHistoryScreenState();
}

class _AccountHistoryScreenState extends State<AccountHistoryScreen> {
  late final AccountHistoryController controller;
  final TextEditingController _searchCtrl = TextEditingController();
  bool _exporting = false;

  static const Color _pageBg = Color(0xFFF2F6F8);
  static const Color _ink = TxColors.ink;
  static const Color _muted = TxColors.muted;
  static const Color _border = TxColors.border;
  static const Color _credit = TxColors.credit;
  static const Color _debit = TxColors.debit;

  static final NumberFormat _money = NumberFormat('#,##0.00');
  static final DateFormat _dayFmt = DateFormat('dd MMM yyyy');

  String get _tag => 'history_${widget.account.brnCode}_${widget.account.id}';

  @override
  void initState() {
    super.initState();
    controller = Get.put(AccountHistoryController(widget.account), tag: _tag);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    Get.delete<AccountHistoryController>(tag: _tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppHeaderBar(
        title: const Text('Account Statement'),
        subtitle: 'Your transaction history',
        actions: [
          IconButton(
            tooltip: 'Download statement',
            onPressed: _exporting ? null : _showStatementOptions,
            icon: _exporting
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            )
                : const Icon(Icons.file_download_outlined,
                color: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: _content(),
        ),
      ),
    );
  }

  // ───────────────────────── Statement (PDF) ─────────────────────────

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red : null,
      ),
    );
  }

  /// Selected date range ki saari transactions ka statement
  /// (All/Debit/Credit filter aur search se alag).
  Future<void> _showStatementOptions() async {
    if (controller.transactions.isEmpty) {
      _snack('No transactions in the selected date range.');
      return;
    }
    final start = controller.startDate.value;
    final end = controller.endDate.value;

    final action = await showModalBottomSheet<_StatementAction>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                title: const Text('Account Statement',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                    '${_dayFmt.format(start)}  -  ${_dayFmt.format(end)}'),
              ),
              ListTile(
                leading: Icon(Icons.share_rounded, color: AppColors.appColor),
                title: const Text('Share PDF'),
                onTap: () => Navigator.pop(ctx, _StatementAction.share),
              ),
              ListTile(
                leading: Icon(Icons.print_rounded, color: AppColors.appColor),
                title: const Text('Print / Save as PDF'),
                onTap: () => Navigator.pop(ctx, _StatementAction.printSave),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;

    setState(() => _exporting = true);
    try {
      final bytes = await AccountStatementService.buildPdf(
        account: widget.account,
        brnCode: widget.account.brnCode,
        start: start,
        end: end,
        transactions: controller.transactions.toList(),
      );
      final name =
      AccountStatementService.fileName(widget.account, start, end);
      if (mounted) setState(() => _exporting = false);
      if (action == _StatementAction.share) {
        await AccountStatementService.share(bytes, name);
      } else {
        await AccountStatementService.printOrSave(bytes, name);
      }
    } catch (e) {
      debugPrint('Statement PDF error: $e');
      _snack('Could not create the statement. Please try again.', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // ───────────────────────── Summary ─────────────────────────

  Widget _summary() {
    final acc = widget.account;
    final base = AppColors.appColor;
    final dark = Color.lerp(base, Colors.black, 0.28)!;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, dark],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: base.withOpacity(0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (acc.title.isNotEmpty) ...[
            Text(
              acc.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _idBlock('ACCOUNT NO', acc.accountNo, flex: 2),
              if (acc.branch.isNotEmpty) ...[
                const SizedBox(width: 10),
                _idBlock('BRANCH', acc.branch, flex: 3),
              ],
            ],
          ),
          const SizedBox(height: 9),
          _actionRow(),
          _searchField(),
        ],
      ),
    );
  }

  /// Account / IBAN number: chhoti font, aur jagah kam ho to scale ho kar pura
  /// dikhta hai (kabhi "..." me nahi katta).
  Widget _idBlock(String label, String value, {required int flex}) {
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 1),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Show Balance + Search.
  Widget _actionRow() {
    return Obx(() {
      final visible = controller.balanceVisible.value;
      final searching = controller.searchOpen.value;
      return Row(
        children: [
          Expanded(
            child: _actionPill(
              icon: visible
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
              label: visible
                  ? 'PKR ${_money.format(widget.account.balance)}'
                  : 'Show Balance',
              active: visible,
              strong: visible,
              onTap: controller.toggleBalance,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _actionPill(
              icon: searching ? Icons.close_rounded : Icons.search_rounded,
              label: searching ? 'Close' : 'Search',
              active: searching,
              onTap: _toggleSearch,
            ),
          ),
        ],
      );
    });
  }

  /// Gradient card ke upar glass-style button. Active ho to white fill.
  Widget _actionPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
    bool strong = false,
  }) {
    final fg = active ? AppColors.appColor : Colors.white;
    return Material(
      color: active ? Colors.white : Colors.white.withOpacity(0.16),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? Colors.white : Colors.white.withOpacity(0.35),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: strong ? 14 : 12.5,
                      fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleSearch() {
    if (controller.searchOpen.value) _searchCtrl.clear();
    controller.toggleSearch();
  }

  /// transaction_narration par search.
  Widget _searchField() {
    return Obx(() {
      if (!controller.searchOpen.value) return const SizedBox.shrink();
      final hasText = controller.searchQuery.value.isNotEmpty;
      return Padding(
        padding: const EdgeInsets.only(top: 9),
        child: TextField(
          controller: _searchCtrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (v) => controller.searchQuery.value = v,
          style: const TextStyle(fontSize: 13.5, color: _ink),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search in narration',
            hintStyle: const TextStyle(fontSize: 13, color: _muted),
            prefixIcon:
            const Icon(Icons.search_rounded, size: 20, color: _muted),
            suffixIcon: hasText
                ? IconButton(
              icon: const Icon(Icons.clear_rounded, size: 18),
              color: _muted,
              onPressed: () {
                _searchCtrl.clear();
                controller.searchQuery.value = '';
              },
            )
                : null,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      );
    });
  }

  /// List ke upar chhota section title.
  Widget _listTitle() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'TRANSACTIONS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: _muted,
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Filters ─────────────────────────

  /// All / Debit / Credit ka segmented control.
  Widget _typeSwitch() {
    const labels = <HistoryFilter, String>{
      HistoryFilter.all: 'All',
      HistoryFilter.debit: 'Debit',
      HistoryFilter.credit: 'Credit',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Obx(() {
        final selected = controller.filter.value;
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: const Color(0xFFE4EBEF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: labels.entries.map((e) {
              final active = e.key == selected;
              final color = e.key == HistoryFilter.credit
                  ? _credit
                  : e.key == HistoryFilter.debit
                  ? _debit
                  : AppColors.appColor;
              return Expanded(
                child: GestureDetector(
                  onTap: () => controller.filter.value = e.key,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: active ? color : _muted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }),
    );
  }

  /// Start / end date ka filter. Tap karne par date range picker khulta hai.
  Widget _dateRange() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Obx(() {
        final start = controller.startDate.value;
        final end = controller.endDate.value;
        final isDefault = controller.isDefaultRange;
        return Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _pickRange,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: isDefault ? _border : AppColors.appColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.date_range_rounded,
                          size: 18, color: AppColors.appColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_dayFmt.format(start)}  -  ${_dayFmt.format(end)}',
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _ink),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded,
                          size: 20, color: _muted),
                    ],
                  ),
                ),
              ),
            ),
            if (!isDefault)
              IconButton(
                tooltip: 'Current month',
                onPressed: controller.resetRange,
                icon: const Icon(Icons.restart_alt_rounded, color: _muted),
              ),
          ],
        );
      }),
    );
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(
        start: controller.startDate.value,
        end: controller.endDate.value,
      ),
      helpText: 'Select start & end date',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
            primary: AppColors.appColor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    controller.setRange(picked.start, picked.end);
  }

  // ───────────────────────── List ─────────────────────────

  /// Upar ka header (account card, filters, dates, title) fixed rehta hai.
  /// Sirf transactions ki list scroll hoti hai.
  Widget _content() {
    return Column(
      children: [
        _summary(),
        _typeSwitch(),
        _dateRange(),
        _listTitle(),
        Expanded(child: _transactionList()),
      ],
    );
  }

  Widget _transactionList() {
    return Obx(() {
      final loading =
          controller.isLoading.value && controller.transactions.isEmpty;
      final error = controller.errorMessage.value;
      final hasError = error.isNotEmpty && controller.transactions.isEmpty;
      final list = controller.filtered;

      Widget body;
      if (loading) {
        body = const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: AppLoader(size: 80)),
        );
      } else if (hasError) {
        body = SliverFillRemaining(
          hasScrollBody: false,
          child: _errorState(error),
        );
      } else if (list.isEmpty) {
        body = SliverToBoxAdapter(child: _emptyState());
      } else {
        body = SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (_, i) => TransactionTile(tx: list[i], compact: true),
              childCount: list.length,
            ),
          ),
        );
      }

      return RefreshIndicator(
        color: AppColors.appColor,
        onRefresh: controller.load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          slivers: [body],
        ),
      );
    });
  }

  // ───────────────────────── States ─────────────────────────

  Widget _emptyState() {
    return const Column(
      children: [
        SizedBox(height: 60),
        Icon(Icons.receipt_long_outlined, size: 56, color: _muted),
        SizedBox(height: 12),
        Center(
          child: Text(
            'No transactions found',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
          ),
        ),
        SizedBox(height: 4),
        Center(
          child: Text('Try a different search, filter or date range.',
              style: TextStyle(fontSize: 12.5, color: _muted)),
        ),
      ],
    );
  }

  Widget _errorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 56, color: _muted),
            const SizedBox(height: 12),
            const Text(
              'Could not load statement',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: controller.load,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.appColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}