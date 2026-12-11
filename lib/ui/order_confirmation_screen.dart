import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/models.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final buy = order.side == Side.buy;
    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmed'), automaticallyImplyLeading: false),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.check_circle, size: 80, color: gainColor),
            const SizedBox(height: 12),
            Text('${buy ? 'Bought' : 'Sold'} ${order.qty} × ${order.symbol}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            _row('Executed price', formatPaise(order.price)),
            _row('Quantity', '${order.qty}'),
            _row(buy ? 'Total debited' : 'Total credited', formatPaise(order.value)),
            _row('Time', formatTime(order.time)),
            _row('Order id', order.id),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(k), Text(v)]),
      );
}
