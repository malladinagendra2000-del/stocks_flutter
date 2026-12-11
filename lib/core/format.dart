import 'package:flutter/material.dart';

/// All money in the app is stored as integer paise (1 INR = 100 paise),
/// so there is never any floating-point drift in balances, costs or P&L.
const Color gainColor = Color(0xFF2EBD85);
const Color lossColor = Color(0xFFF6465D);

Color pnlColor(num v) => v > 0 ? gainColor : (v < 0 ? lossColor : Colors.grey);

/// 123456789 paise -> "₹12,34,567.89" (Indian digit grouping).
String formatPaise(int paise, {bool sign = false}) {
  final neg = paise < 0;
  final a = paise.abs();
  final rupees = (a ~/ 100).toString();
  final ps = (a % 100).toString().padLeft(2, '0');
  var s = rupees;
  if (rupees.length > 3) {
    final last3 = rupees.substring(rupees.length - 3);
    var rest = rupees.substring(0, rupees.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    s = '${parts.join(',')},$last3';
  }
  final prefix = neg ? '-' : (sign && paise > 0 ? '+' : '');
  return '$prefix₹$s.$ps';
}

/// Display-only percentage.
String formatPct(double v) {
  final r = v.abs() < 0.005 ? 0.0 : v;
  return '${r > 0 ? '+' : ''}${r.toStringAsFixed(2)}%';
}

String formatTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}
