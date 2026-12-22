import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';
import 'package:pakland/core/widgets/responsive_body.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';

import 'transaction_tile.dart' show TxColors;

/// Payments / Transfer screens ke shared widgets aur helpers.
class BankUi {
  BankUi._();

  static const Color pageBg = Color(0xFFF2F6F8);
  static const Color ink = TxColors.ink;
  static const Color muted = TxColors.muted;
  static const Color border = TxColors.border;
  static const Color success = TxColors.credit;
  static const Color gradientEnd = Color(0xFF3C8196);

  /// Is width se bari screen par form + summary do hisson me aata hai.
  static const double wideBreakpoint = 900;

  /// false = tablet par bhi mobile wala layout (ResponsiveBody se scale hota hai).
  /// true  = purana do-column tablet layout (form + summary).
  static bool allowWideLayout = false;

  /// Tablet par scale hone ke baad form ko kam az kam itni height (logical px)
  /// milni chahiye, taake Transfer jaisi lambi screen scroll ke baghair fit aaye.
  /// Height kam ho (jaise landscape) to scale khud kam ho jata hai.
  static const double minFormHeight = 620;

  /// Chhoti tablet / phone par form ki zyada se zyada chaurai.
  static const double formMaxWidth = 560;

  static final NumberFormat money = NumberFormat('#,##0.00');

  /// "1,250.50" -> 1250.5. Khali / ghalat ho to null.
  static double? parseAmount(String? s) =>
      double.tryParse((s ?? '').replaceAll(',', '').trim());

  static String? validateAmount(String? v) {
    final a = parseAmount(v);
    if (a == null) return 'Enter the amount';
    if (a <= 0) return 'Amount must be greater than zero';
    return null;
  }

  /// Whole ho to "6,000", warna "6,000.50".
  static String formatAmount(double v) => v == v.truncateToDouble()
      ? NumberFormat('#,##0').format(v)
      : NumberFormat('#,##0.00').format(v);

  static String branchText(DealerAccount a) {
    if (a.brnCode.isEmpty) return '-';
    return a.branch.isNotEmpty ? '${a.branch} (${a.brnCode})' : a.brnCode;
  }

  static String accountName(DealerAccount a) =>
      a.title.isEmpty ? a.accountNo : a.title;

  /// Review sheet ke liye: sirf branch ka naam (code nahi). Naam na ho to '-'.
  static String branchName(DealerAccount a) =>
      a.branch.isNotEmpty ? a.branch : '-';

  /// Review sheet ke liye account row: title upar, neechay `brn_code-account_no`.
  /// Title na ho to `brn_code-account_no` hi main text ban jata hai.
  static BankReviewRow reviewAccountRow(String label, DealerAccount? a) {
    if (a == null) return BankReviewRow(label, '-');
    return a.title.isEmpty
        ? BankReviewRow(label, a.ibanNo)
        : BankReviewRow(label, a.title, sub: a.ibanNo);
  }

  // ───────────── Raqam alfaaz me (Pakistani nizam: lakh / crore) ─────────────

  static const List<String> _ones = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];
  static const List<String> _tens = [
    '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy',
    'Eighty', 'Ninety',
  ];

  static String _below100(int n) => n < 20
      ? _ones[n]
      : _tens[n ~/ 10] + (n % 10 > 0 ? ' ${_ones[n % 10]}' : '');

  static String _below1000(int n) {
    final parts = <String>[];
    if (n ~/ 100 > 0) parts.add('${_ones[n ~/ 100]} Hundred');
    if (n % 100 > 0) parts.add(_below100(n % 100));
    return parts.join(' ');
  }

  static String _words(int n) {
    if (n == 0) return 'Zero';
    final parts = <String>[];
    final crore = n ~/ 10000000;
    n %= 10000000;
    final lakh = n ~/ 100000;
    n %= 100000;
    final thousand = n ~/ 1000;
    n %= 1000;
    if (crore > 0) parts.add('${_words(crore)} Crore');
    if (lakh > 0) parts.add('${_below100(lakh)} Lakh');
    if (thousand > 0) parts.add('${_below100(thousand)} Thousand');
    if (n > 0) parts.add(_below1000(n));
    return parts.join(' ');
  }

  /// 150000 -> "Rupees One Lakh Fifty Thousand Only".
  static String amountInWords(double amount) {
    if (amount <= 0) return '';
    var rupees = amount.floor();
    var paisa = ((amount - rupees) * 100).round();
    if (paisa >= 100) {
      rupees += 1;
      paisa = 0;
    }
    final b = StringBuffer('Rupees ${_words(rupees)}');
    if (paisa > 0) b.write(' and ${_words(paisa)} Paisa');
    b.write(' Only');
    return b.toString();
  }
}

InputDecoration bankInputDecoration({
  String? hint,
  IconData? icon,
  Widget? suffix,
  int density = 0,
}) {
  final vPad = density == 0 ? 14.0 : (density == 1 ? 11.0 : 9.0);
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      fontSize: 13.5,
      color: BankUi.muted.withOpacity(0.7),
    ),
    prefixIcon:
        icon == null ? null : Icon(icon, size: 20, color: AppColors.appColor),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: vPad),
    enabledBorder: b(BankUi.border),
    focusedBorder: b(AppColors.appColor, 1.6),
    errorBorder: b(Colors.red.shade400),
    focusedErrorBorder: b(Colors.red.shade400, 1.6),
    errorStyle: const TextStyle(fontSize: 11.5),
  );
}

/// Digits + sirf 2 decimal, hazaron par comma ("1,250,000.50").
class AmountFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.replaceAll(',', '');
    if (raw.isEmpty) return newValue.copyWith(text: '');
    if (!RegExp(r'^\d*\.?\d{0,2}$').hasMatch(raw)) return oldValue;

    final parts = raw.split('.');
    var intPart = parts[0].replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intPart.isEmpty) intPart = '0';
    if (intPart.length > 12) return oldValue;

    final grouped = NumberFormat('#,##0').format(int.parse(intPart));
    final text = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Aik row ("label  ->  value / sub").
class BankReviewRow {
  final String label;
  final String value;
  final String? sub;
  const BankReviewRow(this.label, this.value, {this.sub});
}

class BankRows extends StatelessWidget {
  final List<BankReviewRow> rows;
  const BankRows(this.rows, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i == rows.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: BankUi.border)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    rows[i].label,
                    style:
                        const TextStyle(fontSize: 12.5, color: BankUi.muted),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rows[i].value,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: BankUi.ink,
                        ),
                      ),
                      if (rows[i].sub != null && rows[i].sub!.isNotEmpty)
                        Text(
                          rows[i].sub!,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: BankUi.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Bank receipt jaisi dotted line.
class BankDashedLine extends StatelessWidget {
  const BankDashedLine({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final n = (c.maxWidth / 8).floor();
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(
          n,
          (_) => Container(width: 4, height: 1.2, color: BankUi.border),
        ),
      );
    });
  }
}

/// Screen ki dastiyab height ke hisaab se form ki "ghanayi".
/// 0 = khula, 1 = compact, 2 = tight. Is se aam phones par scroll ke baghair
/// sab kuch fit aata hai (bohat chhoti screen / keyboard par scroll chalta hai).
class BankDensity extends InheritedWidget {
  final int level;
  const BankDensity({super.key, required this.level, required super.child});

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BankDensity>()?.level ?? 0;

  static double pick(
    BuildContext context,
    double normal,
    double compact,
    double tight,
  ) {
    switch (of(context)) {
      case 0:
        return normal;
      case 1:
        return compact;
      default:
        return tight;
    }
  }

  /// [usable] = form ke liye bachi hui height (appbar aur neeche ke button ke baad).
  static int levelFor(double usable) =>
      usable >= 540 ? 0 : (usable >= 460 ? 1 : 2);

  @override
  bool updateShouldNotify(BankDensity old) => old.level != level;
}

// ───────────────────────── Scaffold ─────────────────────────

/// Banking screens ka responsive frame.
///  - Phone: form upar, button neeche fixed. Content screen me fit hota hai
///    (spacing height ke hisaab se khud adjust), is liye scroll nahi aata.
///  - Tablet (>= 600): form beech me, max chaurai 560.
///  - Chaura tablet / landscape: bayen taraf form, dayen taraf live summary + button.
class BankScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> form;
  final Widget summary;
  final Widget button;
  final String footnote;
  final bool busy;

  /// Diya ho to form ko is key ke saath [Form] me wrap kiya jata hai.
  final GlobalKey<FormState>? formKey;

  const BankScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    required this.summary,
    required this.button,
    this.footnote = 'You will review the details before confirming.',
    this.busy = false,
    this.formKey,
  });

  Widget _formColumn() {
    return Builder(builder: (ctx) {
      final gap = BankDensity.pick(ctx, 16, 12, 10);
      final items = <Widget>[];
      for (var i = 0; i < form.length; i++) {
        if (i > 0) items.add(SizedBox(height: gap));
        items.add(_BankReveal(index: i, child: form[i]));
      }
      final col = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      );
      if (formKey == null) return col;
      return Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: col,
      );
    });
  }

  Widget _note() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline_rounded,
                size: 12, color: BankUi.muted),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                footnote,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: BankUi.muted),
              ),
            ),
          ],
        ),
      );

  Widget _scroll(Widget child, EdgeInsets padding) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const ClampingScrollPhysics(),
        padding: padding,
        child: child,
      );

  Widget _narrow(double width, bool showNote) {
    final maxW = width >= 600 ? BankUi.formMaxWidth : double.infinity;
    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: _scroll(
                _formColumn(),
                const EdgeInsets.fromLTRB(16, 18, 16, 16),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: BankUi.border)),
          ),
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [button, if (showNote) _note()],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BankUi.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14202B).withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'SUMMARY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: BankUi.muted,
            ),
          ),
          const SizedBox(height: 14),
          summary,
          const SizedBox(height: 18),
          button,
          _note(),
        ],
      ),
    );
  }

  Widget _wide() {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 6,
              child: _scroll(
                _formColumn(),
                const EdgeInsets.fromLTRB(24, 18, 12, 18),
              ),
            ),
            Expanded(
              flex: 4,
              child: _scroll(
                _summaryCard(),
                const EdgeInsets.fromLTRB(12, 18, 24, 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _busyOverlay() {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withOpacity(0.35),
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.appColor,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Processing...',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BankUi.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Screen ki poori height se hisaab (keyboard se nahi), taake keyboard
    // khulne par layout achanak chhota na ho jaye.
    // Tablet par ResponsiveBody mobile layout ko scale karta hai, is liye
    // dastiyab height ko bhi usi scale se taqseem karte hain (phone par scale = 1).
    final mq = MediaQuery.of(context);
    final bodyH = mq.size.height - mq.padding.top - mq.padding.bottom - 76;
    // Scale itna hi barhta hai ke scaled height minFormHeight se neechay na jaye.
    final maxScale =
        math.max(1.0, math.min(2.4, bodyH / BankUi.minFormHeight)).toDouble();
    final scale = BankUi.allowWideLayout
        ? 1.0
        : ResponsiveBody.scaleFor(context, maxScale: maxScale);
    final base = bodyH / scale;

    Widget content() => Stack(
          children: [
            Positioned.fill(
              child: LayoutBuilder(builder: (_, c) {
                final wide = BankUi.allowWideLayout &&
                    (c.maxWidth >= BankUi.wideBreakpoint ||
                        (c.maxWidth >= 640 && c.maxWidth > c.maxHeight * 1.25));
                final usable = base - (wide ? 36 : 104);
                return BankDensity(
                  level: BankDensity.levelFor(usable),
                  child: wide ? _wide() : _narrow(c.maxWidth, usable >= 460),
                );
              }),
            ),
            if (busy) _busyOverlay(),
          ],
        );

    return Scaffold(
      backgroundColor: BankUi.pageBg,
      appBar: AppHeaderBar(title: Text(title), subtitle: subtitle),
      body: Builder(builder: (ctx) {
        final m = MediaQuery.of(ctx);
        return MediaQuery(
          data: m.copyWith(
            textScaleFactor: m.textScaleFactor.clamp(0.9, 1.15).toDouble(),
          ),
          child: SafeArea(
            bottom: false,
            // Dashboard / history jaisa: tablet par mobile layout scale ho kar aata hai.
            child: BankUi.allowWideLayout
                ? content()
                : ResponsiveBody(maxScale: maxScale, child: content()),
          ),
        );
      }),
    );
  }
}

/// Screen khulte waqt har block halka sa upar slide ho kar fade-in hota hai.
class _BankReveal extends StatelessWidget {
  final int index;
  final Widget child;
  const _BankReveal({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 360 + index * 110),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: c),
      ),
    );
  }
}

// ───────────────────────── Grouped list pieces ─────────────────────────

/// Upar chhota section title, neeche safed rounded card jis me rows aati hain
/// (account, branch, file no...). Rows ke beech [BankHairline] lagayen.
class BankGroupCard extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final Widget? footer;

  const BankGroupCard({
    super.key,
    this.title,
    required this.children,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title!.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: BankUi.muted,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: radius,
            border: Border.all(color: BankUi.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF14202B).withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.white,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
        if (footer != null) footer!,
      ],
    );
  }
}

/// Rows ke beech patli line. [indent] se line avatar ke baad se shuru hoti hai.
class BankHairline extends StatelessWidget {
  final double indent;
  const BankHairline({super.key, this.indent = 68});

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: EdgeInsets.only(left: indent),
        color: BankUi.border,
      );
}

/// From aur To rows ke beech: patli line aur dayen taraf swap ka chhota button.
class BankSwapDivider extends StatefulWidget {
  final VoidCallback? onSwap;
  const BankSwapDivider({super.key, this.onSwap});

  @override
  State<BankSwapDivider> createState() => _BankSwapDividerState();
}

class _BankSwapDividerState extends State<BankSwapDivider> {
  double _turns = 0;

  void _tap() {
    HapticFeedback.lightImpact();
    setState(() => _turns += 0.5);
    widget.onSwap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onSwap != null;
    final h = BankDensity.pick(context, 36, 32, 28);
    return SizedBox(
      height: h,
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          Align(
            alignment: Alignment.center,
            child: Container(
              height: 1,
              margin: const EdgeInsets.only(left: 68),
              color: BankUi.border,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: enabled ? AppColors.appColor : Colors.white,
                border: Border.all(
                  color: enabled ? AppColors.appColor : BankUi.border,
                ),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: AppColors.appColor.withOpacity(0.28),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: enabled ? _tap : null,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: AnimatedRotation(
                      turns: _turns,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        Icons.swap_vert_rounded,
                        size: 18,
                        color: enabled ? Colors.white : BankUi.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gol avatar: [text] (pehla harf) ya [icon].
class BankAvatar extends StatelessWidget {
  final IconData? icon;
  final String? text;
  final bool error;

  /// Focus / selected: avatar rang se bhar jata hai.
  final bool active;

  const BankAvatar({
    super.key,
    this.icon,
    this.text,
    this.error = false,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = BankDensity.pick(context, 42, 38, 34);
    final color = error ? Colors.red.shade500 : AppColors.appColor;
    final fg = active ? Colors.white : color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? color : color.withOpacity(0.10),
        shape: BoxShape.circle,
      ),
      child: text != null && text!.isNotEmpty
          ? Text(
              text!.characters.first.toUpperCase(),
              style: TextStyle(
                fontSize: size * 0.4,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            )
          : Icon(icon ?? Icons.circle, size: size * 0.48, color: fg),
    );
  }
}

/// Group card ki aik row: label upar, value neeche. [onTap] ho to chunne wali.
class BankInfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  const BankInfoTile({
    super.key,
    required this.label,
    required this.value,
    this.icon = Icons.apartment_rounded,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final v = BankDensity.pick(context, 14, 11, 9);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, v, 12, v),
        child: Row(
          children: [
            BankAvatar(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: BankUi.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: BankUi.ink,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              onTap != null
                  ? Icons.unfold_more_rounded
                  : Icons.lock_outline_rounded,
              size: onTap != null ? 20 : 16,
              color: BankUi.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Group card ki text-input row (borderless): avatar, chhota label, neeche field.
/// Focus par row halki rang se highlight hoti hai.
class BankInputRow extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool required;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;

  const BankInputRow({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.required = false,
    this.validator,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
  });

  @override
  State<BankInputRow> createState() => _BankInputRowState();
}

class _BankInputRowState extends State<BankInputRow> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final v = BankDensity.pick(context, 14, 11, 9);
    final focused = _focus.hasFocus;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        color: focused
            ? AppColors.appColor.withOpacity(0.045)
            : Colors.transparent,
        padding: EdgeInsets.fromLTRB(16, v, 16, v),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BankAvatar(icon: widget.icon, active: focused),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      text: widget.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: focused ? AppColors.appColor : BankUi.muted,
                      ),
                      children: [
                        if (widget.required)
                          TextSpan(
                            text: ' *',
                            style: TextStyle(color: Colors.red.shade500),
                          ),
                      ],
                    ),
                  ),
                  TextFormField(
                    controller: widget.controller,
                    focusNode: _focus,
                    validator: widget.validator,
                    inputFormatters: widget.inputFormatters,
                    textCapitalization: widget.textCapitalization,
                    textInputAction: widget.textInputAction,
                    cursorColor: AppColors.appColor,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: BankUi.ink,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      hintText: widget.hint,
                      hintStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: BankUi.muted.withOpacity(0.7),
                      ),
                      contentPadding:
                          const EdgeInsets.only(top: 3, bottom: 2),
                      errorStyle: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Amount ─────────────────────────

/// Amount card: PKR, bara raqam, raqam alfaaz me, aur aik line ke quick-add chips.
class BankAmountHero extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  final String label;
  final String hint;

  const BankAmountHero({
    super.key,
    required this.controller,
    this.onSubmitted,
    this.label = 'Amount to Pay',
    this.hint = 'Enter the amount you want to pay',
  });

  @override
  State<BankAmountHero> createState() => _BankAmountHeroState();
}

class _BankAmountHeroState extends State<BankAmountHero> {
  static const List<String> _quickLabels = [
    '+1K',
    '+5K',
    '+10K',
    '+50K',
    '+1L',
  ];
  static const List<double> _quickValues = [1000, 5000, 10000, 50000, 100000];

  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
    _focus.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _focus.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  void _set(String text, FormFieldState<String> state) {
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    state.didChange(text);
  }

  void _add(double v, FormFieldState<String> state) {
    final next = (BankUi.parseAmount(widget.controller.text) ?? 0) + v;
    if (next >= 1e12) return;
    HapticFeedback.selectionClick();
    _set(BankUi.formatAmount(next), state);
  }

  Widget _chip(String label, VoidCallback onTap, double vPad) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: vPad),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.appColor.withOpacity(0.28)),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.appColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final amount = BankUi.parseAmount(text) ?? 0;
    final len = text.length;
    final base = BankDensity.pick(context, 38, 34, 30);
    final size = len > 16
        ? base * 0.62
        : (len > 13 ? base * 0.76 : (len > 10 ? base * 0.9 : base));
    final padV = BankDensity.pick(context, 16, 13, 11);
    final gap = BankDensity.pick(context, 12, 9, 7);
    final chipV = BankDensity.pick(context, 9, 7, 6);
    final wordsH = BankDensity.pick(context, 32, 18, 18);

    return Container(
      padding: EdgeInsets.fromLTRB(18, padV, 18, padV + 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BankUi.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14202B).withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FormField<String>(
        validator: (_) => BankUi.validateAmount(widget.controller.text),
        builder: (state) {
          final lineColor = state.hasError
              ? Colors.red.shade400
              : (_focus.hasFocus ? AppColors.appColor : BankUi.border);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 24,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.label.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: BankUi.muted,
                        ),
                      ),
                    ),
                    if (text.isNotEmpty)
                      InkWell(
                        onTap: () => _set('', state),
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.close_rounded,
                                  size: 14, color: Colors.red.shade400),
                              const SizedBox(width: 2),
                              Text(
                                'Clear',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.red.shade400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: gap - 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'PKR',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: BankUi.muted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      inputFormatters: [AmountFormatter()],
                      cursorColor: AppColors.appColor,
                      onChanged: (v) => state.didChange(v),
                      onSubmitted: widget.onSubmitted,
                      style: TextStyle(
                        fontSize: size,
                        fontWeight: FontWeight.w800,
                        color: BankUi.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: '0.00',
                        hintStyle: TextStyle(
                          fontSize: size,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFD3DCE3),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 4),
                      ),
                    ),
                  ),
                ],
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 2,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  color: lineColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: wordsH),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Align(
                  key: ValueKey<int>(state.hasError ? 2 : (amount > 0 ? 1 : 0)),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.hasError
                        ? state.errorText!
                        : (amount > 0
                            ? BankUi.amountInWords(amount)
                            : widget.hint),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle:
                          state.hasError ? FontStyle.normal : FontStyle.italic,
                      color:
                          state.hasError ? Colors.red.shade600 : BankUi.muted,
                    ),
                  ),
                ),
                ),
              ),
              SizedBox(height: gap - 2),
              Row(
                children: [
                  for (var i = 0; i < _quickLabels.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _chip(
                        _quickLabels[i],
                        () => _add(_quickValues[i], state),
                        chipV,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Live summary (sirf bari screen par dayen panel me, aur review sheet me).
class BankSummaryPanel extends StatelessWidget {
  final double? amount;
  final List<BankReviewRow> rows;
  final String label;

  const BankSummaryPanel({
    super.key,
    required this.amount,
    required this.rows,
    this.label = 'Amount to pay',
  });

  @override
  Widget build(BuildContext context) {
    final a = amount ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: BankUi.muted),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'PKR ${BankUi.money.format(a)}',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: a > 0 ? AppColors.appColor : const Color(0xFFC9D4DC),
            ),
          ),
        ),
        if (a > 0) ...[
          const SizedBox(height: 4),
          Text(
            BankUi.amountInWords(a),
            style: const TextStyle(
              fontSize: 11.5,
              fontStyle: FontStyle.italic,
              color: BankUi.muted,
            ),
          ),
        ],
        const SizedBox(height: 14),
        const BankDashedLine(),
        const SizedBox(height: 4),
        BankRows(rows),
      ],
    );
  }
}

/// Neeche wala bara button.
class BankPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  const BankPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.appColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.appColor.withOpacity(0.4),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
