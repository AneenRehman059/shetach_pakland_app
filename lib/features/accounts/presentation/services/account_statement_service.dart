import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Bank jaisa Account Statement (PDF).
///
/// PDF seedha Dart me `pdf` package se banta hai (WebView / HTML nahi), is liye
/// ye tez hai aur kisi device par atakta nahi.
class AccountStatementService {
  AccountStatementService._();

  static final NumberFormat _money = NumberFormat('#,##0.00');
  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _short = DateFormat('dd/MM/yy');
  static final DateFormat _file = DateFormat('yyyyMMdd');

  // Header ki company details. Khali string wali line print nahi hoti.
  static const String _company = 'PAKLAND HOUSING';
  static const String _address =
      '19-A, Block A New Chauburji Park,\nLahore, 54000';
  static const String _contact = 'Tel : 0333 0444777';
  static const String _logoAsset = 'assets/images/logo.png';

  // Table ke columns (points). Particulars baqi jagah leta hai.
  static const double _wDate = 50;
  static const double _wDoc = 52;
  static const double _wAmt = 68;

  static final PdfColor _ink = PdfColor.fromInt(0xFF1A1A1A);
  static final PdfColor _headerBg = PdfColor.fromInt(0xFFDDE6E9);
  static final PdfColor _pattern = PdfColor.fromInt(0xFFEFF1F2);

  static String fileName(DealerAccount account, DateTime start, DateTime end) =>
      'Statement_${account.accountNo}_${_file.format(start)}_${_file.format(end)}.pdf';

  /// Statement ka PDF (A4). [transactions] kisi bhi order me ho, statement me
  /// purani date pehle aati hai (bank ki tarah).
  static Future<Uint8List> buildPdf({
    required DealerAccount account,
    required String brnCode,
    required DateTime start,
    required DateTime end,
    required List<AccountTransaction> transactions,
  }) {
    // Timeout: kisi wajah se atak jaye to spinner hamesha ghoomta na rahe.
    return _build(
      account: account,
      brnCode: brnCode,
      start: start,
      end: end,
      transactions: transactions,
    ).timeout(const Duration(seconds: 30));
  }

  static Future<void> share(Uint8List bytes, String filename) =>
      Printing.sharePdf(bytes: bytes, filename: filename);

  /// System ka print / "Save as PDF" dialog.
  static Future<void> printOrSave(Uint8List bytes, String filename) async {
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: filename);
  }

  /// Built-in PDF font sirf Latin-1 dikha sakta hai; baqi characters '?' ban jate hain.
  static String _clean(String s) {
    final b = StringBuffer();
    for (final r in s.replaceAll(RegExp(r'\s+'), ' ').trim().runes) {
      b.write(r <= 0xFF ? String.fromCharCode(r) : '?');
    }
    final out = b.toString();
    return out.isEmpty ? '-' : out;
  }

  static Future<Uint8List> _build({
    required DealerAccount account,
    required String brnCode,
    required DateTime start,
    required DateTime end,
    required List<AccountTransaction> transactions,
  }) async {
    final brand = PdfColor.fromInt(AppColors.appColor.value);
    final logo = pw.MemoryImage(
      (await rootBundle.load(_logoAsset)).buffer.asUint8List(),
    );

    // Login par save hua user ka naam aur address.
    const storage = FlutterSecureStorage();
    final userName = (await storage.read(key: 'user_name') ?? '').trim();
    var address = (await storage.read(key: 'address') ?? '').trim();
    if (address.toLowerCase() == 'null') address = '';

    // Purani se nayi (list nayi se purani aati hai).
    final rows = transactions.reversed.toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    // API running balance nahi deti. account.balance aaj ka balance hai, is liye
    // balance sirf tab nikalta hai jab period aaj tak ho.
    final now = DateTime.now();
    final knowsBalance = !end.isBefore(DateTime(now.year, now.month, now.day));
    final opening = knowsBalance
        ? rows.fold<double>(account.balance, (s, t) => s - t.credit + t.debit)
        : null;
    var running = opening;

    final doc = pw.Document(title: 'Account Statement ${account.accountNo}');

    doc.addPage(
      pw.MultiPage(
        maxPages: 2000,
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
          buildBackground: (ctx) => pw.FullPage(
            ignoreMargins: true,
            child: pw.CustomPaint(
              size: PdfPoint(PdfPageFormat.a4.width, PdfPageFormat.a4.height),
              painter: _paintPattern,
            ),
          ),
        ),
        header: (ctx) =>
        ctx.pageNumber == 1 ? pw.SizedBox() : _columnHeader(),
        footer: (ctx) => pw.Column(
          children: [
            pw.SizedBox(height: 8),
            pw.Text('COMPUTER GENERATED DOCUMENT - NO SIGNATURE REQUIRED',
                style: pw.TextStyle(fontSize: 7, color: _ink)),
            pw.SizedBox(height: 4),
            pw.Container(
              color: brand,
              padding: const pw.EdgeInsets.all(6),
              alignment: pw.Alignment.centerRight,
              child: pw.Text('Page No : ${ctx.pageNumber} of ${ctx.pagesCount}',
                  style: const pw.TextStyle(
                      fontSize: 8, color: PdfColors.white)),
            ),
          ],
        ),
        build: (ctx) => [
          _letterhead(logo),
          pw.SizedBox(height: 22),
          pw.Center(
            child: pw.Text('E-STATEMENT OF ACCOUNT',
                style: pw.TextStyle(fontSize: 13, color: brand)),
          ),
          pw.SizedBox(height: 26),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                        _clean(userName.isEmpty ? account.title : userName)
                            .toUpperCase(),
                        style: pw.TextStyle(fontSize: 11, color: _ink)),
                    if (address.isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(_clean(address),
                          style: pw.TextStyle(fontSize: 9, color: _ink)),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.SizedBox(
                width: 240,
                child: pw.Column(children: [
                  _info('Account Title', _clean(account.title)),
                  _info('Account No', _clean(account.accountNo)),
                  _info('IBAN No', _clean(account.ibanNo)),
                  _info('Branch Code', _clean(brnCode)),
                  _info('Currency', 'PKR'),
                  _info('From Date', _date.format(start).toUpperCase()),
                  _info('To Date', _date.format(end).toUpperCase()),
                ]),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          _columnHeader(),
          if (opening != null)
            _line(_short.format(start), '', '<-- Opening Balance -->', '', '',
                _money.format(opening)),
          for (final t in rows)
            _line(
              _short.format(t.date),
              t.reference.isEmpty ? '' : _clean(t.reference),
              _clean(t.description),
              t.debit > 0 ? _money.format(t.debit) : '',
              t.credit > 0 ? _money.format(t.credit) : '',
              running == null
                  ? '-'
                  : _money.format(running = running! + t.credit - t.debit),
            ),
          if (knowsBalance)
            _line(_short.format(end), '', '<-- Closing Balance -->', '', '',
                _money.format(account.balance)),
          pw.SizedBox(height: 24),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: _ink)),
            child: pw.Text(
              'Any discrepancy in this statement must be reported to the company '
                  'within 7 days of receipt, failing which the statement will be '
                  'deemed correct.',
              style: pw.TextStyle(fontSize: 8, color: _ink),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  // ───────────────────────── PDF widgets ─────────────────────────

  /// Background watermark: 8 kono wale sitaron ka geometric pattern.
  static void _paintPattern(PdfGraphics canvas, PdfPoint size) {
    const step = 46.0, r = 20.0, d = r * 0.707;
    canvas
      ..setStrokeColor(_pattern)
      ..setLineWidth(1);
    for (var x = 0.0; x <= size.x + step; x += step) {
      for (var y = 0.0; y <= size.y + step; y += step) {
        canvas
          ..drawRect(x - d, y - d, d * 2, d * 2)
          ..moveTo(x, y - r)
          ..lineTo(x + r, y)
          ..lineTo(x, y + r)
          ..lineTo(x - r, y)
          ..closePath()
          ..strokePath();
      }
    }
  }

  /// Left par logo aur company name saath saath, beech me address aur number.
  static pw.Widget _letterhead(pw.ImageProvider logo) {
    final st = pw.TextStyle(fontSize: 9, color: _ink);
    return pw.SizedBox(
      width: double.infinity,
      height: 55,
      child: pw.Stack(
        alignment: pw.Alignment.center,
        children: [
          pw.Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: pw.Row(children: [
              pw.ConstrainedBox(
                constraints:
                const pw.BoxConstraints(maxWidth: 55, maxHeight: 55),
                child: pw.Image(logo, fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(width: 4),
              pw.Text(_company,
                  style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink)),
            ]),
          ),
          pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              if (_address.isNotEmpty)
                pw.Text(_address, textAlign: pw.TextAlign.center, style: st),
              if (_contact.isNotEmpty) pw.Text(_contact, style: st),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _info(String k, String v) {
    final st = pw.TextStyle(fontSize: 9, color: _ink);
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3),
      child: pw.Row(children: [
        pw.SizedBox(width: 90, child: pw.Text(k, style: st)),
        pw.SizedBox(width: 16, child: pw.Text(':', style: st)),
        pw.Expanded(child: pw.Text(v, style: st)),
      ]),
    );
  }

  static pw.Widget _cells(List<String> c, {bool bold = false}) {
    final st = pw.TextStyle(
      fontSize: 8,
      color: _ink,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    pw.Widget cell(String text, double? width, [bool right = false]) {
      final child = pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 2),
        child: pw.Text(text,
            style: st,
            textAlign: right ? pw.TextAlign.right : pw.TextAlign.left),
      );
      return width == null
          ? pw.Expanded(child: child)
          : pw.SizedBox(width: width, child: child);
    }

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        cell(c[0], _wDate),
        cell(c[1], _wDate), // Value Date
        cell(c[2], _wDoc),
        cell(c[3], null),
        cell(c[4], _wAmt, true),
        cell(c[5], _wAmt, true),
        cell(c[6], _wAmt, true),
      ],
    );
  }

  static pw.Widget _columnHeader() => pw.Container(
    padding: const pw.EdgeInsets.symmetric(vertical: 7),
    margin: const pw.EdgeInsets.only(bottom: 6),
    decoration: pw.BoxDecoration(
      color: _headerBg,
      border: pw.Border(
        top: pw.BorderSide(color: _ink, width: 0.7),
        bottom: pw.BorderSide(color: _ink, width: 0.7),
      ),
    ),
    child: _cells(const [
      'Date', 'Value Date', 'Doc. No', 'Particulars',
      'Debit', 'Credit', 'Balance',
    ], bold: true),
  );

  static pw.Widget _line(String date, String doc, String text, String debit,
      String credit, String balance) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        // API value date nahi deti, is liye dono me voucher date hai.
        child: _cells([date, date, doc, text, debit, credit, balance]),
      );
}