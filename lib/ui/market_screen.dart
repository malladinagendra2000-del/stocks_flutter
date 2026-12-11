import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/catalog.dart';
import 'order_ticket_screen.dart';
import 'widgets/live_quote.dart';

class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          IconButton(
            tooltip: 'Tick rate',
            icon: const Icon(Icons.speed),
            onPressed: () => showModalBottomSheet(context: context, builder: (_) => const _TickRateSheet()),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: kStocks.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final symbol = kStocks[i].symbol;
          return QuoteTile(
            key: ValueKey(symbol),
            symbol: symbol,
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => OrderTicketScreen(symbol: symbol))),
          );
        },
      ),
    );
  }
}

class _TickRateSheet extends StatelessWidget {
  const _TickRateSheet();

  @override
  Widget build(BuildContext context) {
    final rate = AppScope.of(context).feed.ticksPerSecPerStock;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: ValueListenableBuilder<int>(
        valueListenable: rate,
        builder: (context, v, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mock feed tick rate', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('$v tick(s)/sec per stock  =  ${v * kStocks.length} ticks/sec overall'),
            Slider(
              value: v.toDouble(),
              min: 1,
              max: 20,
              divisions: 19,
              label: '$v',
              onChanged: (x) => rate.value = x.round(),
            ),
            Wrap(spacing: 8, children: [
              ActionChip(label: const Text('Normal (2/s)'), onPressed: () => rate.value = 2),
              ActionChip(label: const Text('Stress (10/s = 100 total)'), onPressed: () => rate.value = 10),
            ]),
          ],
        ),
      ),
    );
  }
}
