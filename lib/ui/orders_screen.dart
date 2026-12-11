import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../models/models.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = AppScope.of(context).portfolio.orders.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Order history')),
      body: orders.isEmpty
          ? const Center(child: Text('No orders yet'))
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final o = orders[i];
                final buy = o.side == Side.buy;
                return ListTile(
                  leading: Icon(buy ? Icons.arrow_downward : Icons.arrow_upward, color: buy ? gainColor : lossColor),
                  title: Text('${buy ? 'BUY' : 'SELL'} ${o.symbol}  ×  ${o.qty}'),
                  subtitle: Text('${formatTime(o.time)}  @ ${formatPaise(o.price)}'),
                  trailing: Text(formatPaise(o.value)),
                );
              },
            ),
    );
  }
}
