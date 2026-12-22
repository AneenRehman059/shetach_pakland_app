import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pakland/features/accounts/data/models/dealer_account_model.dart';

class TxColors {
  static const Color ink = Color(0xFF14202B);
  static const Color muted = Color(0xFF6B7785);
  static const Color border = Color(0xFFE3EAEF);
  static const Color credit = Color(0xFF1E9E63);
  static const Color debit = Color(0xFFD64545);
}

/// Debit / credit ki aik row. Dashboard (compact) aur statement dono me use hoti hai.
class TransactionTile extends StatelessWidget {
  final AccountTransaction tx;
  final bool compact;
  const TransactionTile({super.key, required this.tx, this.compact = false});

  static final NumberFormat _money = NumberFormat('#,##0.00');
  static final DateFormat _short = DateFormat('dd MMM');

  @override
  Widget build(BuildContext context) {
    final color = tx.isCredit ? TxColors.credit : TxColors.debit;
    return Container(
      // Statement (non-compact) me rows ke darmiyan kam jagah.
      margin: EdgeInsets.only(bottom: compact ? 8 : 4),
      padding: compact
          ? const EdgeInsets.all(12)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TxColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 40 : 36,
            height: compact ? 40 : 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              tx.isCredit ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: TxColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  compact
                      ? (tx.reference.isEmpty
                      ? _short.format(tx.date)
                      : '${_short.format(tx.date)}  •  ${tx.reference}')
                      : tx.reference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: TxColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _money.format(tx.amount),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              if (compact)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tx.isCredit ? 'CREDIT' : 'DEBIT',
                    style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: color),
                  ),
                )
              else if (tx.balance != null)
                Text(
                  'Bal ${_money.format(tx.balance)}',
                  style: const TextStyle(fontSize: 10.5, color: TxColors.muted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}