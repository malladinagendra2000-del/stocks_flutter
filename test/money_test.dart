import 'package:demo_trading_app/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Indian grouping and sign', () {
    expect(formatPaise(123456789), '₹12,34,567.89');
    expect(formatPaise(5), '₹0.05');
    expect(formatPaise(-250050), '-₹2,500.50');
    expect(formatPaise(1000, sign: true), '+₹10.00');
  });
}
