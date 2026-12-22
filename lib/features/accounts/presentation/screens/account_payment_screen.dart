import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';
import 'package:pakland/features/accounts/data/repositories/account_payments_repo.dart';

import '../widget/bank_account_widgets.dart';
import '../widget/bank_form_widgets.dart';

/// Payments: account chun kar file / registration number ke against payment.
class AccountPaymentScreen extends StatefulWidget {
  final List<DealerAccount> accounts;

  /// Dashboard par jo card select tha, wahi pehle se chuna hua dikhta hai.
  final DealerAccount? initial;

  const AccountPaymentScreen({
    super.key,
    required this.accounts,
    this.initial,
  });

  @override
  State<AccountPaymentScreen> createState() => _AccountPaymentScreenState();
}

class _AccountPaymentScreenState extends State<AccountPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fileCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final AccountPaymentsRepository _repo = AccountPaymentsRepository();

  late DealerAccount _account;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _account = init != null && widget.accounts.contains(init)
        ? init
        : widget.accounts.first;
    _fileCtrl.addListener(_rebuild);
    _amountCtrl.addListener(_rebuild);
  }

  @override
  void dispose() {
    _fileCtrl.dispose();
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

  Future<void> _pickAccount() async {
    final picked = await showBankPicker<DealerAccount>(
      context,
      title: 'Select account',
      selected: _account,
      searchable: widget.accounts.length > 6,
      items: widget.accounts
          .map((a) => BankPickItem<DealerAccount>(
                value: a,
                title: BankUi.accountName(a),
                subtitle: a.title.isEmpty ? null : a.accountNo,
                tag: BankUi.branchText(a),
              ))
          .toList(),
    );
    if (picked != null && mounted) setState(() => _account = picked);
  }

  List<BankReviewRow> _rows() => [
        BankUi.reviewAccountRow('From account', _account),
        BankReviewRow('Project', BankUi.branchName(_account)),
        BankReviewRow(
          'File No / Reg No.',
          _fileCtrl.text.trim().isEmpty ? '-' : _fileCtrl.text.trim(),
        ),
      ];

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final fileNo = _fileCtrl.text.trim();
    final amount = BankUi.parseAmount(_amountCtrl.text)!;
    final account = _account;

    final confirmed = await showBankReviewSheet(
      context,
      title: 'Review payment',
      amount: amount,
      rows: _rows(),
      slideLabel: 'Slide to pay',
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      final receipt = await _repo.submitPayment(
        account: account,
        fileNo: fileNo,
        amount: amount,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await showBankSuccessDialog(
        context,
        title: 'Payment Successful',
        message: 'Your payment has been submitted.',
        amount: amount,
        rows: [
          BankReviewRow('Reference No', receipt.reference),
          BankReviewRow('File No / Reg No.', fileNo),
          BankReviewRow('From account', account.accountNo),
        ],
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  String _continueLabel() {
    final a = BankUi.parseAmount(_amountCtrl.text);
    return (a != null && a > 0)
        ? 'Continue  •  PKR ${BankUi.formatAmount(a)}'
        : 'Continue';
  }

  @override
  Widget build(BuildContext context) {
    return BankScaffold(
      title: 'Payments',
      subtitle: 'Pay against your file',
      busy: _busy,
      formKey: _formKey,
      button: BankPrimaryButton(
        label: _continueLabel(),
        icon: Icons.arrow_forward_rounded,
        onPressed: _busy ? null : _submit,
      ),
      summary: BankSummaryPanel(
        amount: BankUi.parseAmount(_amountCtrl.text),
        rows: _rows(),
      ),
      form: [
        BankGroupCard(
          title: 'Payment details',
          children: [
            BankAccountRow(
              account: _account,
              label: 'PAY FROM',
              showBalance: true,
              showBranch: true,
              onTap: _pickAccount,
            ),
            const BankHairline(),
            BankInputRow(
              controller: _fileCtrl,
              label: 'File No / Reg No.',
              hint: 'Enter File No / Reg No.',
              icon: Icons.folder_open_rounded,
              required: true,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-/ .]')),
                LengthLimitingTextInputFormatter(30),
              ],
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Enter your File No / Reg No.'
                  : null,
            ),
          ],
        ),
        BankAmountHero(
          controller: _amountCtrl,
          label: 'Amount to Pay',
          hint: 'Enter the amount you want to pay',
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}
