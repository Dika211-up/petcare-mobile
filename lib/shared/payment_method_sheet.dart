import 'package:petcare_mobile_app/shared/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';

/// Reusable bottom sheet for selecting payment method (Transfer Bank / E-Wallet).
/// Returns the selected method name as a String, or null if dismissed.
class PaymentMethodSheet extends StatefulWidget {
  final double amount;
  final double walletBalance;

  const PaymentMethodSheet({
    super.key,
    required this.amount,
    this.walletBalance = 500000,
  });

  /// Show the payment method bottom sheet and return the selected method name.
  static Future<String?> show(
    BuildContext context, {
    required double amount,
    double walletBalance = 500000,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      sheetAnimationStyle: AppMotion.style(context),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          PaymentMethodSheet(amount: amount, walletBalance: walletBalance),
    );
  }

  @override
  State<PaymentMethodSheet> createState() => _PaymentMethodSheetState();
}

class _PaymentMethodSheetState extends State<PaymentMethodSheet> {
  int _selectedIndex = -1;

  static const List<Map<String, dynamic>> _methods = [
    {
      'name': 'GoPay',
      'sublabel': 'Saldo GoPay',
      'group': 'E-Wallet',
      'color': Color(0xFF00AA13),
    },
    {
      'name': 'OVO',
      'sublabel': 'Saldo OVO',
      'group': 'E-Wallet',
      'color': Color(0xFF4C3494),
    },
    {
      'name': 'BCA Virtual Account',
      'sublabel': 'Transfer via ATM / m-Banking',
      'group': 'Transfer Bank',
      'color': Color(0xFF003399),
    },
    {
      'name': 'Visa / Mastercard',
      'sublabel': 'Kartu kredit atau debit',
      'group': 'Kartu Kredit / Debit',
      'color': Color(0xFF1A1F71),
    },
  ];

  String _formatCurrency(double value) {
    final intVal = value.toInt();
    final str = intVal.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i > 0) buffer.write('.');
    }
    return 'Rp ${buffer.toString().split('').reversed.join('')}';
  }

  Widget _buildPaymentLogo(String name) {
    if (name == 'GoPay') {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF00AA13),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'G',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ),
      );
    } else if (name == 'OVO') {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF4C3494),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'O',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ),
      );
    } else if (name == 'BCA Virtual Account') {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF003399),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'BCA',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
      );
    } else {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A1F71), Color(0xFFEB001B)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Icon(Icons.credit_card_rounded, color: Colors.white, size: 18),
        ),
      );
    }
  }

  Widget _buildPaymentGroupHeader(String title, bool isDark, Color textSec) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textSec,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOption({
    required int index,
    required String label,
    required String sublabel,
    required bool isDark,
    required Color textPrim,
    required Color textMut,
    required Color dividerColor,
    required Widget logoWidget,
    bool isLast = false,
  }) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        margin: EdgeInsets.fromLTRB(12, 4, 12, isLast ? 12 : 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark
                    ? AppColors.primaryPurple.withValues(alpha: 0.12)
                    : AppColors.primaryUltraLight)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryPurple : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            logoWidget,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: textPrim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sublabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? AppColors.primaryPurple : textMut,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryPurple
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primaryPurple : dividerColor,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF24243C) : Colors.white;
    final titleColor = isDark ? Colors.white : AppColors.textPrimary;
    final textPrim = isDark ? Colors.white : AppColors.textPrimary;
    final textSec = isDark ? Colors.white70 : AppColors.textSecondary;
    final textMut = isDark ? Colors.white30 : AppColors.textMuted;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.divider;
    final outerBg = isDark ? const Color(0xFF24243C) : const Color(0xFFF5F5F7);
    final cardBgColor = isDark ? const Color(0xFF1E1E30) : Colors.white;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: outerBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ─── Handle Bar ───
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // ─── Title ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.payment_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Metode Pembayaran',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Total: ${_formatCurrency(widget.amount)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isDark
                              ? AppColors.primaryLight
                              : AppColors.primaryPurple,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ─── Methods List ───
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Container(
                decoration: BoxDecoration(
                  color: cardBgColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: isDark ? [] : AppColors.cardShadow,
                  border: Border.all(color: dividerColor),
                ),
                child: Column(
                  children: [
                    _buildPaymentGroupHeader(
                      '💳 Digital Wallet',
                      isDark,
                      textSec,
                    ),
                    _buildPaymentOption(
                      index: 0,
                      label: 'GoPay',
                      sublabel: 'Saldo GoPay',
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                      dividerColor: dividerColor,
                      logoWidget: _buildPaymentLogo('GoPay'),
                    ),
                    _buildPaymentOption(
                      index: 1,
                      label: 'OVO',
                      sublabel: 'Saldo OVO',
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                      dividerColor: dividerColor,
                      logoWidget: _buildPaymentLogo('OVO'),
                    ),
                    _buildPaymentGroupHeader(
                      '🏦 Transfer Bank',
                      isDark,
                      textSec,
                    ),
                    _buildPaymentOption(
                      index: 2,
                      label: 'BCA Virtual Account',
                      sublabel: 'Transfer via ATM / m-Banking',
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                      dividerColor: dividerColor,
                      logoWidget: _buildPaymentLogo('BCA Virtual Account'),
                    ),
                    _buildPaymentGroupHeader(
                      '💳 Kartu Kredit / Debit',
                      isDark,
                      textSec,
                    ),
                    _buildPaymentOption(
                      index: 3,
                      label: 'Visa / Mastercard',
                      sublabel: 'Kartu kredit atau debit',
                      isDark: isDark,
                      textPrim: textPrim,
                      textMut: textMut,
                      dividerColor: dividerColor,
                      logoWidget: _buildPaymentLogo('Visa / Mastercard'),
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Confirm Button ───
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: BoxDecoration(
              color: bgColor,
              boxShadow: isDark
                  ? []
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, -4),
                      ),
                    ],
              border: Border(top: BorderSide(color: dividerColor, width: 1)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: _selectedIndex >= 0
                    ? () => Navigator.of(
                        context,
                      ).pop(_methods[_selectedIndex]['name'])
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: _selectedIndex >= 0
                        ? AppColors.primaryGradient
                        : null,
                    color: _selectedIndex >= 0
                        ? null
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : AppColors.divider),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: null,
                  ),
                  child: Center(
                    child: Text(
                      _selectedIndex >= 0
                          ? 'Bayar dengan ${_methods[_selectedIndex]['name']}'
                          : 'Pilih metode pembayaran',
                      style: TextStyle(
                        color: _selectedIndex >= 0
                            ? Colors.white
                            : (isDark ? Colors.white30 : AppColors.textMuted),
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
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
