import 'package:flutter/material.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';

import 'bank_form_widgets.dart';

// ───────────────────────── Picker (bottom sheet) ─────────────────────────

class BankPickItem<T> {
  final T value;
  final String title;
  final String? subtitle;

  /// Chhota tag (jaise project / branch).
  final String? tag;
  final IconData icon;

  const BankPickItem({
    required this.value,
    required this.title,
    this.subtitle,
    this.tag,
    this.icon = Icons.account_balance_wallet_rounded,
  });
}

/// Dropdown ki jagah bara, saaf bottom sheet. Chunne par value wapas aati hai.
Future<T?> showBankPicker<T>(
  BuildContext context, {
  required String title,
  required List<BankPickItem<T>> items,
  T? selected,
  bool searchable = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: BankUi.formMaxWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _PickerSheet<T>(
      title: title,
      items: items,
      selected: selected,
      searchable: searchable,
    ),
  );
}

class _PickerSheet<T> extends StatefulWidget {
  final String title;
  final List<BankPickItem<T>> items;
  final T? selected;
  final bool searchable;

  const _PickerSheet({
    required this.title,
    required this.items,
    required this.selected,
    required this.searchable,
  });

  @override
  State<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends State<_PickerSheet<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final q = _q.trim().toLowerCase();
    final list = q.isEmpty
        ? widget.items
        : widget.items
            .where((i) =>
                i.title.toLowerCase().contains(q) ||
                (i.subtitle ?? '').toLowerCase().contains(q) ||
                (i.tag ?? '').toLowerCase().contains(q))
            .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: mq.size.height * 0.72),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BankUi.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: BankUi.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded,
                          color: BankUi.muted),
                    ),
                  ],
                ),
              ),
              if (widget.searchable)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: bankInputDecoration(
                      hint: 'Search',
                      icon: Icons.search_rounded,
                    ),
                  ),
                ),
              Flexible(
                child: list.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'No results found',
                          style: TextStyle(color: BankUi.muted),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, i) {
                          final it = list[i];
                          final sel = it.value == widget.selected;
                          return Material(
                            color: sel
                                ? AppColors.appColor.withOpacity(0.07)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => Navigator.pop(context, it.value),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 10),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: AppColors.appColor
                                            .withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(it.icon,
                                          size: 20,
                                          color: AppColors.appColor),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            it.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: BankUi.ink,
                                            ),
                                          ),
                                          if (it.subtitle != null)
                                            Text(
                                              it.subtitle!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: BankUi.muted,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                          if (it.tag != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 4),
                                              child: Container(
                                                padding: const EdgeInsets
                                                    .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppColors.appColor
                                                      .withOpacity(0.08),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          10),
                                                ),
                                                child: Text(
                                                  it.tag!,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                    color: AppColors.appColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (sel)
                                      Icon(Icons.check_circle_rounded,
                                          color: AppColors.appColor),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Account row ─────────────────────────

/// Group card ki account row: avatar, naam, account no, (balance + eye).
/// Tap karne par account chunne ka sheet khulta hai.
class BankAccountRow extends StatefulWidget {
  final DealerAccount? account;
  final String label;
  final String placeholder;
  final VoidCallback? onTap;
  final bool showBalance;
  final bool showBranch;
  final bool hasError;

  const BankAccountRow({
    super.key,
    required this.account,
    required this.label,
    this.placeholder = 'Select account',
    this.onTap,
    this.showBalance = false,
    this.showBranch = false,
    this.hasError = false,
  });

  @override
  State<BankAccountRow> createState() => _BankAccountRowState();
}

class _BankAccountRowState extends State<BankAccountRow> {
  bool _show = false;

  @override
  void didUpdateWidget(covariant BankAccountRow old) {
    super.didUpdateWidget(old);
    if (old.account?.accountNo != widget.account?.accountNo) _show = false;
  }

  Widget _labelText(String t) => Text(
        t,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: widget.hasError ? Colors.red.shade500 : BankUi.muted,
        ),
      );

  Widget _empty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _labelText(widget.label),
        const SizedBox(height: 2),
        Text(
          widget.placeholder,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: BankUi.muted,
          ),
        ),
      ],
    );
  }

  Widget _info(DealerAccount a) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _labelText(widget.label),
        const SizedBox(height: 2),
        Text(
          BankUi.accountName(a),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: BankUi.ink,
          ),
        ),
        const SizedBox(height: 1),
        Text.rich(
          TextSpan(
            text: a.accountNo,
            style: const TextStyle(
              fontSize: 12,
              letterSpacing: 0.5,
              color: BankUi.muted,
            ),
            children: [
              if (widget.showBranch && a.brnCode.isNotEmpty)
                TextSpan(
                  text: '  •  ${BankUi.branchText(a)}',
                  style: const TextStyle(letterSpacing: 0),
                ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _balance(DealerAccount a) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 128),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Balance',
            style: TextStyle(fontSize: 10, color: BankUi.muted),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _show ? 'PKR ${BankUi.money.format(a.balance)}' : 'PKR ••••••',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: BankUi.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              InkWell(
                onTap: () => setState(() => _show = !_show),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    _show
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    size: 17,
                    color: AppColors.appColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final v = BankDensity.pick(context, 14, 11, 9);

    return InkWell(
      onTap: widget.onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, v, 12, v),
        child: Row(
          children: [
            a == null
                ? BankAvatar(icon: Icons.add_rounded, error: widget.hasError)
                : BankAvatar(
                    text: a.title.isEmpty ? null : a.title,
                    icon: Icons.account_balance_wallet_rounded,
                  ),
            const SizedBox(width: 12),
            Expanded(child: a == null ? _empty() : _info(a)),
            if (a != null && widget.showBalance) ...[
              const SizedBox(width: 8),
              _balance(a),
            ],
            if (widget.onTap != null)
              const Padding(
                padding: EdgeInsets.only(left: 2),
                child: Icon(Icons.unfold_more_rounded,
                    size: 20, color: BankUi.muted),
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Slide to confirm ─────────────────────────

/// Galti se confirm na ho, is liye slide kar ke confirm karne wala button.
class SlideToConfirm extends StatefulWidget {
  final String label;
  final VoidCallback onConfirmed;

  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
  });

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  static const double _h = 56;
  static const double _thumb = 48;
  static const double _pad = 4;

  double _t = 0;
  bool _dragging = false;
  bool _done = false;

  void _confirm() {
    if (_done) return;
    setState(() {
      _dragging = false;
      _t = 1;
      _done = true;
    });
    widget.onConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final double maxDx =
          (c.maxWidth - _thumb - _pad * 2).clamp(1.0, 4000.0).toDouble();
      final dx = _t * maxDx;
      final dur =
          _dragging ? Duration.zero : const Duration(milliseconds: 220);

      return Semantics(
        button: true,
        label: widget.label,
        onTap: _confirm,
        child: SizedBox(
          height: _h,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_h / 2),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: AppColors.appColor.withOpacity(0.10),
                  ),
                ),
                AnimatedPositioned(
                  duration: dur,
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: _pad + _thumb + dx + _pad,
                  child: Container(
                    color: AppColors.appColor.withOpacity(0.18),
                  ),
                ),
                Positioned.fill(
                  child: Center(
                    child: Opacity(
                      opacity: (1 - _t * 1.5).clamp(0.0, 1.0).toDouble(),
                      child: Padding(
                        padding: const EdgeInsets.only(left: _thumb),
                        child: Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.appColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: dur,
                  left: _pad + dx,
                  top: _pad,
                  child: GestureDetector(
                    onHorizontalDragUpdate: (d) {
                      if (_done) return;
                      setState(() {
                        _dragging = true;
                        _t = (_t + d.delta.dx / maxDx).clamp(0.0, 1.0).toDouble();
                      });
                    },
                    onHorizontalDragEnd: (_) {
                      if (_done) return;
                      if (_t >= 0.85) {
                        _confirm();
                      } else {
                        setState(() {
                          _dragging = false;
                          _t = 0;
                        });
                      }
                    },
                    child: Container(
                      width: _thumb,
                      height: _thumb,
                      decoration: BoxDecoration(
                        color: AppColors.appColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        _done
                            ? Icons.check_rounded
                            : Icons.keyboard_double_arrow_right_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ───────────────────────── Review sheet / Success ─────────────────────────

/// "Review" bottom sheet. Slide karne par true wapas aata hai, Cancel par false.
Future<bool> showBankReviewSheet(
  BuildContext context, {
  required String title,
  required double amount,
  required List<BankReviewRow> rows,
  String slideLabel = 'Slide to confirm',
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: BankUi.formMaxWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BankUi.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppColors.appColor,
                ),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'PKR ${BankUi.money.format(amount)}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: BankUi.ink,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                BankUi.amountInWords(amount),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: BankUi.muted,
                ),
              ),
              const SizedBox(height: 14),
              const BankDashedLine(),
              BankRows(rows),
              const BankDashedLine(),
              const SizedBox(height: 14),
              Row(
                children: const [
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: BankUi.muted),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Please check the details carefully before you confirm.',
                      style: TextStyle(fontSize: 11.5, color: BankUi.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SlideToConfirm(
                label: slideLabel,
                onConfirmed: () => Future.delayed(
                  const Duration(milliseconds: 250),
                  () {
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  },
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: BankUi.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Kamyabi ka dialog (reference no, amount waghera).
Future<void> showBankSuccessDialog(
  BuildContext context, {
  required String title,
  required String message,
  required double amount,
  required List<BankReviewRow> rows,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) =>
                      Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: BankUi.success.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 40, color: BankUi.success),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: BankUi.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: BankUi.muted),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'PKR ${BankUi.money.format(amount)}',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppColors.appColor,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const BankDashedLine(),
                BankRows(rows),
                const SizedBox(height: 14),
                BankPrimaryButton(
                  label: 'Done',
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
