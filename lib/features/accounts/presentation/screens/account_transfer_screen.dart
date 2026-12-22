import 'package:flutter/material.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';
import 'package:pakland/features/accounts/data/repositories/account_payments_repo.dart';

import '../widget/bank_account_widgets.dart';
import '../widget/bank_form_widgets.dart';

/// Transfer: aik branch ke andar apne aik account se doosre account me raqam.
class AccountTransferScreen extends StatefulWidget {
  final List<DealerAccount> accounts;

  /// Dashboard par jo card select tha, wahi "From Account" me pehle se chuna hota hai.
  final DealerAccount? initial;

  const AccountTransferScreen({
    super.key,
    required this.accounts,
    this.initial,
  });

  @override
  State<AccountTransferScreen> createState() => _AccountTransferScreenState();
}

class _AccountTransferScreenState extends State<AccountTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final AccountPaymentsRepository _repo = AccountPaymentsRepository();

  late final List<String> _branches;
  late String _branch;
  DealerAccount? _from;
  DealerAccount? _to;
  bool _toError = false;
  bool _busy = false;

  List<DealerAccount> get _branchAccounts =>
      widget.accounts.where((a) => a.brnCode == _branch).toList();

  @override
  void initState() {
    super.initState();
    _branches = <String>[];
    for (final a in widget.accounts) {
      if (!_branches.contains(a.brnCode)) _branches.add(a.brnCode);
    }
    final init = widget.initial;
    final hasInit = init != null && widget.accounts.contains(init);
    _branch = hasInit ? init.brnCode : _branches.first;
    _from = hasInit ? init : _branchAccounts.first;
    _amountCtrl.addListener(_rebuild);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : null),
    );
  }

  BankPickItem<DealerAccount> _item(DealerAccount a) => BankPickItem(
        value: a,
        title: BankUi.accountName(a),
        subtitle: a.title.isEmpty ? null : a.accountNo,
        tag: BankUi.branchText(a),
      );

  Future<void> _pickBranch() async {
    final picked = await showBankPicker<String>(
      context,
      title: 'Select branch',
      selected: _branch,
      items: _branches
          .map((b) => BankPickItem<String>(
                value: b,
                title: b.isEmpty ? '-' : b,
                icon: Icons.apartment_rounded,
              ))
          .toList(),
    );
    if (picked == null || picked == _branch || !mounted) return;
    setState(() {
      _branch = picked;
      _from = _branchAccounts.first;
      _to = null;
      _toError = false;
    });
  }

  Future<void> _pickFrom() async {
    final choices = _branchAccounts;
    final picked = await showBankPicker<DealerAccount>(
      context,
      title: 'Transfer from',
      selected: _from,
      searchable: choices.length > 6,
      items: choices.map(_item).toList(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _from = picked;
      if (_to == picked) _to = null;
    });
  }

  Future<void> _pickTo() async {
    final choices = _branchAccounts.where((a) => a != _from).toList();
    final picked = await showBankPicker<DealerAccount>(
      context,
      title: 'Transfer to',
      selected: _to,
      searchable: choices.length > 6,
      items: choices.map(_item).toList(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _to = picked;
      _toError = false;
    });
  }

  void _swap() {
    if (_from == null || _to == null) return;
    setState(() {
      final t = _from;
      _from = _to;
      _to = t;
    });
  }

  List<BankReviewRow> _rows() {
    final from = _from;
    final to = _to;
    return [
      BankReviewRow('Branch', from == null ? '-' : BankUi.branchName(from)),
      BankUi.reviewAccountRow('From account', from),
      BankUi.reviewAccountRow('To account', to),
    ];
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState?.validate() ?? false;
    final toOk = _to != null;
    setState(() => _toError = !toOk);
    if (!formOk || !toOk) return;

    final from = _from!;
    final to = _to!;
    final amount = BankUi.parseAmount(_amountCtrl.text)!;

    final confirmed = await showBankReviewSheet(
      context,
      title: 'Review transfer',
      amount: amount,
      rows: _rows(),
      slideLabel: 'Slide to transfer',
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      final receipt = await _repo.submitTransfer(
        from: from,
        to: to,
        amount: amount,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await showBankSuccessDialog(
        context,
        title: 'Transfer Successful',
        message: 'Your transfer has been submitted.',
        amount: amount,
        rows: [
          BankReviewRow('Reference No', receipt.reference),
          BankReviewRow('From', from.accountNo),
          BankReviewRow('To', to.accountNo),
        ],
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  Widget _notEnoughAccounts() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF2D9A6)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF9A6A00)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You need at least two accounts in this branch to make a transfer.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF6B4A00)),
            ),
          ),
        ],
      ),
    );
  }

  String _continueLabel() {
    final a = BankUi.parseAmount(_amountCtrl.text);
    return (a != null && a > 0)
        ? 'Continue  •  PKR ${BankUi.formatAmount(a)}'
        : 'Continue';
  }

  @override
  Widget build(BuildContext context) {
    final canTransfer = _branchAccounts.length >= 2;

    return BankScaffold(
      title: 'Transfer',
      subtitle: 'Between your accounts',
      busy: _busy,
      formKey: _formKey,
      button: BankPrimaryButton(
        label: _continueLabel(),
        icon: Icons.arrow_forward_rounded,
        onPressed: (!canTransfer || _busy) ? null : _submit,
      ),
      summary: BankSummaryPanel(
        amount: BankUi.parseAmount(_amountCtrl.text),
        rows: _rows(),
        label: 'Amount to transfer',
      ),
      form: [
        if (!canTransfer) _notEnoughAccounts(),
        BankGroupCard(
          title: 'Transfer details',
          footer: _toError
              ? Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Select the account to transfer to',
                    style: TextStyle(fontSize: 11.5, color: Colors.red.shade600),
                  ),
                )
              : null,
          children: [
            BankInfoTile(
              label: 'Branch',
              value: BankUi.branchText(_branchAccounts.first),
              icon: Icons.apartment_rounded,
              onTap: _branches.length > 1 ? _pickBranch : null,
            ),
            const BankHairline(),
            BankAccountRow(
              account: _from,
              label: 'FROM ACCOUNT',
              showBalance: true,
              onTap: _pickFrom,
            ),
            BankSwapDivider(onSwap: _to == null ? null : _swap),
            BankAccountRow(
              account: _to,
              label: 'TO ACCOUNT',
              placeholder: 'Select destination account',
              hasError: _toError,
              onTap: canTransfer ? _pickTo : null,
            ),
          ],
        ),
        BankAmountHero(
          controller: _amountCtrl,
          label: 'Amount to Transfer',
          hint: 'Enter the amount you want to transfer',
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}
