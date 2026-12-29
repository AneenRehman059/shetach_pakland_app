import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/loader.dart';
import 'package:pakland/features/billing/data/models/get_statement_model.dart';
import 'package:pakland/features/billing/presentation/controllers/pay_online_statement_controller.dart';

/// Tot Overdue  -> due_amt column
/// Tot Outstanding -> os_amt column
enum InstallmentDetailMode { overdue, outstanding }

class InstallmentDetailScreen extends StatefulWidget {
  final String registrationNo;
  final String brnCode;
  final InstallmentDetailMode mode;

  /// Pay Now dabane par entered total ke saath call hota hai.
  final ValueChanged<double> onPay;

  const InstallmentDetailScreen({
    super.key,
    required this.registrationNo,
    required this.brnCode,
    required this.mode,
    required this.onPay,
  });

  @override
  State<InstallmentDetailScreen> createState() =>
      _InstallmentDetailScreenState();
}

class _InstallmentDetailScreenState extends State<InstallmentDetailScreen> {
  /// Har row ka apna amount field. Scroll karne par bhi value save rehti hai.
  final Map<Statement, TextEditingController> _amountControllers = {};

  String get registrationNo => widget.registrationNo;
  String get brnCode => widget.brnCode;
  bool get _isOverdue => widget.mode == InstallmentDetailMode.overdue;

  @override
  void dispose() {
    for (final c in _amountControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(Statement s) =>
      _amountControllers.putIfAbsent(s, () => TextEditingController());

  double _rowAmount(Statement s) => _isOverdue ? s.dueAmt : s.osAmt;

  double _enteredAmount(Statement s) =>
      double.tryParse(_amountControllers[s]?.text ?? '') ?? 0;

  /// Dono modes mein Statementlist ki saari rows (sab payment_type) show hoti hain.
  List<Statement> _rows(List<Statement> all) => all.toList();

  String _fmtDate(DateTime d) =>
      d.year <= 1 ? '-' : DateFormat('dd/MM/yyyy').format(d);

  String _fmtAmount(double v) => v.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
  );

  static const _ink = Color(0xFF161B2E);
  static const _muted = Color(0xFF7A8199);
  static const _bg = Color(0xFFF3F5FB);

  static const _late = Color(0xFFB3232B);

  /// Date guzar chuki ho aur amount abhi baqi ho (dono modes mein).
  bool _isPastDue(Statement s) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return s.dates.year > 1 &&
        s.dates.isBefore(today) &&
        _rowAmount(s) > 0;
  }

  Color get _dark => Color.lerp(AppColors.appColor, Colors.black, 0.35)!;

  String _money(double v) {
    final parts = v.toStringAsFixed(2).split('.');
    final whole = _fmtAmount(double.parse(parts[0]));
    return parts[1] == '00' ? whole : '$whole.${parts[1]}';
  }

  /// Row par zyada se zyada kitni amount: due ya outstanding, jo bari ho.
  /// 0 ka matlab row par koi limit nahi (payment screen total check karti hai).
  double _limit(Statement s) {
    final a = _rowAmount(s) > s.osAmt ? _rowAmount(s) : s.osAmt;
    return a > 0 ? a : 0;
  }

  bool _exceeds(Statement s) =>
      _limit(s) > 0 && _enteredAmount(s) > _limit(s) + 0.001;

  /// "Pay Full" chip: row ki poori amount bharta hai, dobara dabane par khali.
  void _toggleFull(Statement s) {
    final full = ((_rowAmount(s) * 100) + 0.000001).floor() / 100;
    setState(() {
      _controllerFor(s).text =
      _enteredAmount(s) == full ? '' : full.toStringAsFixed(2);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<PayOnlineStatementController>();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: AppColors.appColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: Text(_isOverdue ? 'Overdue Details' : 'Outstanding Details',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: Obx(() {
        if (controller.isLoading(registrationNo)) {
          return const Center(child: AppLoader(size: 100));
        }
        if (controller.errors[registrationNo] != null) {
          return _message(
            'Unable to load details.',
            action: TextButton(
              onPressed: () => controller.fetchStatement(
                  regNo: registrationNo, brnCode: brnCode),
              child: const Text('Retry'),
            ),
          );
        }

        final rows = _rows(controller.statementFor(registrationNo));
        if (rows.isEmpty) return _message('No records found.');

        final total = rows.fold<double>(0, (sum, r) => sum + _rowAmount(r));
        final entered =
        rows.fold<double>(0, (sum, r) => sum + _enteredAmount(r));
        final count = rows.where((r) => _enteredAmount(r) > 0).length;
        final hasError = rows.any(_exceeds);

        return Column(
          children: [
            _hero(
                total,
                entered,
                rows.where(_isPastDue).fold<double>(
                    0, (sum, r) => sum + _rowAmount(r))),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _centered(_card(rows[i])),
              ),
            ),
            _bottomBar(entered, count, hasError),
          ],
        );
      }),
    );
  }

  Widget _centered(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: child,
    ),
  );

  Widget _hero(double total, double entered, double passed) {
    var progress = total > 0 ? (entered / total).clamp(0.0, 1.0) : 0.0;
    final percent = progress * 100;
    final percentText =
    percent > 0 && percent < 1 ? '<1%' : '${percent.floor()}%';
    // Choti amount par bhi line nazar aaye.
    if (progress > 0 && progress < 0.03) progress = 0.03;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.appColor, _dark],
        ),
        borderRadius:
        const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: _centered(Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_isOverdue ? 'Total Overdue' : 'Total Outstanding',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Rs. ${_money(total)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                    ),
                    Text('Reg # $registrationNo',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _statTile('Date Passed', passed, const Color(0xFFFF8A8F)),
              const SizedBox(width: 8),
              _statTile('Upcoming', total - passed, const Color(0xFF8FE0C4)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Paying Rs. ${_money(entered)}',
                  style: const TextStyle(color: Colors.white, fontSize: 11)),
              Text(percentText,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white30,
              valueColor: const AlwaysStoppedAnimation(Color(0xFF8FE0C4)),
            ),
          ),
        ],
      )),
    );
  }

  IconData _iconFor(String type) {
    final t = type.toUpperCase();
    if (t.contains('BOOKING')) return Icons.bookmark_added_rounded;
    if (t.contains('POSSESSION')) return Icons.key_rounded;
    if (t.contains('DEVELOPMENT')) return Icons.construction_rounded;
    if (t.contains('INSTAL')) return Icons.calendar_month_rounded;
    return Icons.receipt_long_rounded;
  }

  Widget _card(Statement s) {
    final selected = _enteredAmount(s) > 0;
    final payable = _rowAmount(s) > 0;
    final late = _isPastDue(s);
    final upcoming = payable && !late && s.dates.year > 1;
    final tone = late ? _late : AppColors.appColor;
    final accent = _exceeds(s) ? Colors.red : AppColors.appColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: selected ? accent : const Color(0xFFE3E9EB), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _ink.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: tone.withOpacity(0.10),
                child: Icon(_iconFor(s.paymentType), color: tone, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.paymentType,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800)),
                    Text('Inst # ${s.installmentNo}  •  ${_fmtDate(s.dates)}',
                        style: const TextStyle(color: _muted, fontSize: 11)),
                  ],
                ),
              ),
              if (late || upcoming)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: tone.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(late ? 'Date Passed' : 'Upcoming',
                      style: TextStyle(
                          color: tone,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Rs. ${_money(_rowAmount(s))}',
                          style: TextStyle(
                              color: late ? _late : _ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ),
                    if (payable)
                      InkWell(
                        onTap: () => _toggleFull(s),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text('Pay full ›',
                              style: TextStyle(
                                  color: AppColors.appColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(flex: 5, child: _amountField(s)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, double value, Color dot) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, size: 6, color: dot),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 10)),
          const SizedBox(width: 6),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text('Rs. ${_money(value)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _amountField(Statement s) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return TextField(
      controller: _controllerFor(s),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      textAlign: TextAlign.right,
      style: const TextStyle(
          color: _ink, fontSize: 16, fontWeight: FontWeight.w800),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        hintText: '0',
        prefixText: 'Rs. ',
        errorText:
        _exceeds(s) ? 'Max Rs. ${_money(_limit(s))}' : null,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        enabledBorder: border(const Color(0xFFDDE1EE)),
        focusedBorder: border(AppColors.appColor, 1.8),
        errorBorder: border(Colors.red),
        focusedErrorBorder: border(Colors.red, 1.8),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _bottomBar(double entered, int count, bool hasError) {
    final enabled = entered > 0 && !hasError;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: _ink.withOpacity(0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _centered(Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(count == 0 ? 'Entered Amount' : '$count selected',
                        style: const TextStyle(color: _muted, fontSize: 12)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Rs. ${_money(entered)}',
                          style: const TextStyle(
                              color: _ink,
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: enabled ? null : const Color(0xFFE6E8F0),
                  gradient: enabled
                      ? LinearGradient(colors: [AppColors.appColor, _dark])
                      : null,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: enabled
                      ? [
                    BoxShadow(
                      color: AppColors.appColor.withOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                      : null,
                ),
                child: ElevatedButton.icon(
                  onPressed: enabled
                      ? () {
                    FocusScope.of(context).unfocus();
                    widget.onPay(double.parse(entered.toStringAsFixed(2)));
                  }
                      : null,
                  icon: const Icon(Icons.lock_rounded, size: 18),
                  label: Text(enabled ? 'Pay Rs. ${_money(entered)}' : 'Pay Now',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.transparent,
                    disabledForegroundColor: const Color(0xFFA3A9BC),
                    minimumSize: const Size(150, 44),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
        )),
      ),
    );
  }

  Widget _message(String text, {Widget? action}) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: const TextStyle(color: Colors.black54)),
        if (action != null) action,
      ],
    ),
  );
}   