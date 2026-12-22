import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/constants/image_constant.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/core/widgets/responsive_body.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';
import 'package:pakland/features/accounts/presentation/controllers/dealer_accounts_controller.dart';
import 'package:pakland/features/accounts/presentation/screens/account_history_screen.dart';
import 'package:pakland/features/accounts/presentation/screens/account_payment_screen.dart';
import 'package:pakland/features/accounts/presentation/screens/account_transfer_screen.dart';

import '../widget/transaction_tile.dart';

/// Dealer ka accounts dashboard:
/// total balance, swipe hone wale account cards, menu (Payments, Transfer)
/// aur selected account ki recent activity.
class DealersAccountsScreen extends StatefulWidget {
  const DealersAccountsScreen({super.key});

  @override
  State<DealersAccountsScreen> createState() => _DealersAccountsScreenState();
}

class _DealersAccountsScreenState extends State<DealersAccountsScreen> {
  late final DealerAccountsController controller;
  final PageController _pageController = PageController(viewportFraction: 0.9);

  static const Color _pageBg = Color(0xFFF2F6F8);
  static const Color _ink = TxColors.ink;
  static const Color _muted = TxColors.muted;
  static const Color _border = TxColors.border;

  static final NumberFormat _money = NumberFormat('#,##0.00');

  static const List<List<Color>> _gradients = [
    [Color(0xFF1F4B59), Color(0xFF3C8196)],
    [Color(0xFF1E3A5F), Color(0xFF3F6FA8)],
    [Color(0xFF3A2E5C), Color(0xFF7A5BB0)],
  ];

  @override
  void initState() {
    super.initState();
    controller = Get.put(DealerAccountsController());
  }

  @override
  void dispose() {
    _pageController.dispose();
    Get.delete<DealerAccountsController>();
    super.dispose();
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  /// Payments / Transfer screen kholta hai. Jo card select hai wo pehle se chuna hota hai.
  void _openBanking(
      Widget Function(List<DealerAccount> accounts, DealerAccount initial) build,
      ) {
    final accounts = controller.accounts.toList();
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No accounts available.')),
      );
      return;
    }
    final i = controller.selected.value.clamp(0, accounts.length - 1).toInt();
    _open(build(accounts, accounts[i]));
  }

  void _viewStatement(DealerAccount a) =>
      _open(AccountHistoryScreen(account: a));

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppHeaderBar(
        title: const Text('Accounts'),
        subtitle: 'Your accounts at a glance',
      ),
      body: Builder(builder: (ctx) {
        final mq = MediaQuery.of(ctx);
        return MediaQuery(
          data: mq.copyWith(
            textScaleFactor: mq.textScaleFactor.clamp(0.9, 1.1).toDouble(),
          ),
          child: SafeArea(
            bottom: false,
            child: ResponsiveBody(
              child: Column(
                children: [
                  Expanded(
                    child: Obx(() {
                      if (controller.isLoading.value && controller.accounts.isEmpty) {
                        return const Center(child: AppLoader(size: 80));
                      }
                      if (controller.errorMessage.value.isNotEmpty &&
                          controller.accounts.isEmpty) {
                        return _errorState(controller.errorMessage.value);
                      }
                      if (controller.accounts.isEmpty) return _emptyState();

                      final accounts = controller.accounts;
                      final selected =
                      controller.selected.value.clamp(0, accounts.length - 1).toInt();

                      // Upar ka portion FIXED (overview, swipe cards, dots, quick
                      // actions, Recent Activity header). Sirf neechay ki
                      // transactions list scroll hoti hai.
                      return Column(
                        children: [
                          _overview(accounts.length),
                          _cards(accounts),
                          _dots(accounts.length, selected),
                          _sectionTitle('QUICK ACTIONS'),
                          _menuRow(),
                          _recentHeader(accounts[selected]),
                          Expanded(
                            child: RefreshIndicator(
                              color: AppColors.appColor,
                              onRefresh: controller.load,
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(
                                    parent: BouncingScrollPhysics()),
                                padding: EdgeInsets.only(
                                    bottom:
                                    16 + MediaQuery.of(context).padding.bottom),
                                children: [_recentList()],
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  // ───────────────────────── Overview ─────────────────────────

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Widget _overview(int count) {
    final name = controller.userName.value.trim();
    final initial = name.isEmpty ? 'D' : name[0].toUpperCase();
    final base = AppColors.appColor;
    final hello = name.isEmpty ? 'Welcome back' : '${_greeting()}, $name';

    // Compact: sirf 2 lines + avatar + eye, taake Recent Activity ko jagah mile.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: base.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.lightAppColor, base],
                ),
              ),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hello,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: _muted, height: 1.2),
                  ),
                  const SizedBox(height: 1),
                  Obx(() => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      controller.balanceVisible.value
                          ? 'PKR ${_money.format(controller.totalBalance)}'
                          : 'PKR ••••••••',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        height: 1.2,
                      ),
                    ),
                  )),
                  Text(
                    'Total balance • $count account${count == 1 ? '' : 's'}',
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 10.5, color: _muted, height: 1.2),
                  ),
                ],
              ),
            ),
            Obx(() => IconButton(
              onPressed: controller.toggleBalance,
              tooltip: 'Show or hide balance',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                controller.balanceVisible.value
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: base,
                size: 21,
              ),
            )),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Cards ─────────────────────────

  Widget _cards(List<DealerAccount> accounts) {
    final w = MediaQuery.of(context).size.width;
    // Card ki height kam ki gayi taake neechay Recent Activity ko zyada jagah mile.
    final cardHeight = (w * 0.37).clamp(138.0, 148.0).toDouble();
    return SizedBox(
      height: cardHeight,
      child: PageView.builder(
        controller: _pageController,
        itemCount: accounts.length,
        onPageChanged: (i) {
          HapticFeedback.selectionClick();
          controller.select(i);
        },
        itemBuilder: (_, i) {
          return AnimatedBuilder(
            animation: _pageController,
            builder: (_, child) {
              double page = _pageController.initialPage.toDouble();
              if (_pageController.hasClients &&
                  _pageController.position.haveDimensions) {
                page = _pageController.page ?? page;
              }
              final scale =
              (1 - ((page - i).abs() * 0.06)).clamp(0.92, 1.0).toDouble();
              return Transform.scale(scale: scale, child: child);
            },
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaleFactor: 1.0),
              child: _accountCard(accounts[i], i),
            ),
          );
        },
      ),
    );
  }

  Widget _accountCard(DealerAccount a, int index) {
    final colors = _gradients[index % _gradients.length];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.first.withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned(right: -40, top: -40, child: _circle(130, 0.08)),
              Positioned(right: 40, bottom: -70, child: _circle(130, 0.06)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Title: ab poori width milti hai, truncate nahi hota ──
                    SizedBox(
                      height: 26,
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(Icons.account_balance_rounded,
                                color: Colors.white, size: 16),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              a.title,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          // ── Share: bottom sheet me poori account details ──
                          InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () => _showShareSheet(a),
                            child: Container(
                              width: 28,
                              height: 26,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(Icons.share_rounded,
                                  color: Colors.white, size: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    // ── Account No (tap par copy) + Branch name ──
                    _numberRow('Account No', a.accountNo),
                    if (a.branch.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      _textRow('Branch', a.branch),
                    ],
                    const Spacer(),
                    // ── Balance (left) + Statement button (right), aik hi row ──
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Available Balance',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 11,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 1),
                              SizedBox(
                                height: 24,
                                width: double.infinity,
                                child: Obx(() => FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    controller.balanceVisible.value
                                        ? 'PKR ${_money.format(a.balance)}'
                                        : 'PKR ••••••••',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                      height: 1.2,
                                    ),
                                  ),
                                )),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _viewStatement(a),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.receipt_long_rounded,
                                      size: 15, color: colors.first),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Statement',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: colors.first,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Icon(Icons.arrow_forward_rounded,
                                      size: 14, color: colors.first),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Label + number, tap par number copy hota hai.
  Widget _numberRow(String label, String value) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text('$label copied'),
              duration: const Duration(seconds: 1),
            ));
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label  ',
              style: TextStyle(
                color: Colors.white.withOpacity(0.65),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12.5,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.copy_rounded,
                size: 11, color: Colors.white.withOpacity(0.7)),
          ],
        ),
      ),
    );
  }

  /// Label + plain text (copy nahi hota), jaise branch name.
  Widget _textRow(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label  ',
          style: TextStyle(
            color: Colors.white.withOpacity(0.65),
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12.5,
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Share sheet ─────────────────────────

  /// Account ki saari details (IBAN samet) bottom sheet me.
  /// Har row par tap = us value ki copy, neechay "Copy all details".
  void _showShareSheet(DealerAccount a) {
    final balance = controller.balanceVisible.value
        ? 'PKR ${_money.format(a.balance)}'
        : 'PKR ••••••••';

    final rows = <MapEntry<String, String>>[
      MapEntry('Account Title', a.title),
      MapEntry('Account No', a.accountNo),
      MapEntry('IBAN No', a.ibanNo),
      if (a.branch.isNotEmpty) MapEntry('Branch Name', a.branch),
      if (a.brnCode.isNotEmpty) MapEntry('Branch Code', a.brnCode),
      MapEntry('Available Balance', balance),
    ].where((e) => e.value.trim().isNotEmpty).toList();

    final allText = rows.map((e) => '${e.key}: ${e.value}').join('\n');

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.appColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.share_rounded,
                        color: AppColors.appColor, size: 19),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Account Details',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final e in rows) _sheetRow(ctx, e.key, e.value),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: allText));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(const SnackBar(
                        content: Text('Account details copied'),
                        duration: Duration(seconds: 1),
                      ));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy all details'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.appColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetRow(BuildContext sheetCtx, String label, String value) {
    return InkWell(
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('$label copied'),
            duration: const Duration(seconds: 1),
          ));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: const TextStyle(
                    fontSize: 12.5,
                    color: _muted,
                    fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, double opacity) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withOpacity(opacity),
    ),
  );

  Widget _dots(int count, int selected) {
    if (count <= 1) return const SizedBox(height: 2);
    // Card aur dots ke darmiyan thori jagah (top 12), neechay bhi thora gap.
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = i == selected;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: active ? 20 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: active ? AppColors.appColor : const Color(0xFFCBD5DC),
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  // ───────────────────────── Menu ─────────────────────────

  Widget _sectionTitle(String text, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 16, 4),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.t2,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.appColor,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _menuRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _menuTile(
              image: ImageConstant.paymen,
              icon: Icons.account_balance_wallet_rounded,
              label: 'Payments',
              caption: 'Pay your file',
              onTap: () => _openBanking((accounts, initial) =>
                  AccountPaymentScreen(accounts: accounts, initial: initial)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _menuTile(
              image: ImageConstant.transfer,
              icon: Icons.payments_rounded,
              label: 'Transfer',
              caption: 'Between accounts',
              onTap: () => _openBanking((accounts, initial) =>
                  AccountTransferScreen(accounts: accounts, initial: initial)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required String image,
    required IconData icon,
    required String label,
    required String caption,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.appColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(7),
                child: Image.asset(
                  image,
                  fit: BoxFit.contain,

                  errorBuilder: (_, __, ___) =>
                      Icon(icon, color: AppColors.appColor, size: 20),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: _muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Recent activity ─────────────────────────

  /// Fixed header (scroll nahi hota).
  Widget _recentHeader(DealerAccount account) {
    return _sectionTitle(
      'RECENT ACTIVITY',
      trailing: TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () => _viewStatement(account),
        child: Text(
          'See all',
          style: TextStyle(
            color: AppColors.appColor,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }

  /// Sirf yeh hissa scroll hota hai.
  Widget _recentList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          if (controller.recentLoading.value && controller.recent.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          if (controller.recent.isEmpty && controller.recentError.value.isNotEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  Text(
                    controller.recentError.value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: _muted),
                  ),
                  TextButton(
                    onPressed: controller.loadRecent,
                    child: Text('Retry',
                        style: TextStyle(color: AppColors.appColor)),
                  ),
                ],
              ),
            );
          }
          if (controller.recent.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('No recent activity',
                    style: TextStyle(fontSize: 12.5, color: _muted)),
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: controller.recent
                  .map((t) => TransactionTile(tx: t, compact: true))
                  .toList(),
            ),
          );
        }),
      ],
    );
  }

  // ───────────────────────── States ─────────────────────────

  Widget _emptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.22),
        const Icon(Icons.account_balance_outlined, size: 56, color: _muted),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'No accounts found',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'There are no accounts linked to your profile.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
        ),
      ],
    );
  }

  Widget _errorState(String message, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 56, color: _muted),
            const SizedBox(height: 12),
            const Text(
              'Could not load accounts',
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
              onPressed: onRetry ?? controller.load,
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