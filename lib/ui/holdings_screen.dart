import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../models/models.dart';
import 'order_ticket_screen.dart';
import 'orders_screen.dart';
import 'widgets/live_quote.dart';

enum HoldingSort { pnl, symbol, value }

/// Snapshot of one holding at the current LTP (all integer paise).
class _HoldingView {
  _HoldingView(this.h, this.ltp);
  final Holding h;
  final int ltp;
  int get value => ltp * h.qty;
  int get pnl => value - h.invested;
  double get pnlPct => h.invested == 0 ? 0 : pnl * 100 / h.invested;
}

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingSort _sort = HoldingSort.pnl; // default: P&L descending

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          IconButton(
            tooltip: 'Order history',
            icon: const Icon(Icons.receipt_long),
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrdersScreen())),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: app.portfolio,
        builder: (context, _) {
          final holdings = app.portfolio.holdings.values.toList();
          if (holdings.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.pie_chart_outline, size: 56, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No holdings yet'),
                  const SizedBox(height: 4),
                  Text('Balance: ${formatPaise(app.portfolio.wallet)}'),
                ],
              ),
            );
          }
          // One coalesced rebuild per frame for all held symbols: summary,
          // rows and sort order are derived from the same snapshot, so the
          // summary always equals the sum of the rows.
          return FrameCoalescedBuilder(
            listenable: Listenable.merge([for (final h in holdings) app.feed.quote(h.symbol)]),
            builder: (context) {
              final views = [for (final h in holdings) _HoldingView(h, app.feed.priceOf(h.symbol))];
              switch (_sort) {
                case HoldingSort.pnl:
                  views.sort((a, b) => b.pnl.compareTo(a.pnl));
                case HoldingSort.symbol:
                  views.sort((a, b) => a.h.symbol.compareTo(b.h.symbol));
                case HoldingSort.value:
                  views.sort((a, b) => b.value.compareTo(a.value));
              }
              final invested = views.fold<int>(0, (s, v) => s + v.h.invested);
              final value = views.fold<int>(0, (s, v) => s + v.value);
              final pnl = value - invested;
              final pct = invested == 0 ? 0.0 : pnl * 100 / invested;

              return Column(
                children: [
                  _Summary(invested: invested, value: value, pnl: pnl, pct: pct, wallet: app.portfolio.wallet),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Text('Sort: '),
                        for (final s in HoldingSort.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(switch (s) {
                                HoldingSort.pnl => 'P&L',
                                HoldingSort.symbol => 'Symbol',
                                HoldingSort.value => 'Value',
                              }),
                              selected: _sort == s,
                              onSelected: (_) => setState(() => _sort = s),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      itemCount: views.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) => _HoldingRow(key: ValueKey(views[i].h.symbol), v: views[i]),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.invested, required this.value, required this.pnl, required this.pct, required this.wallet});
  final int invested, value, pnl, wallet;
  final double pct;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_stat('Invested', formatPaise(invested)), _stat('Current value', formatPaise(value), end: true)],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _stat('Total P&L', '${formatPaise(pnl, sign: true)} (${formatPct(pct)})', color: pnlColor(pnl)),
                _stat('Balance', formatPaise(wallet), end: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String k, String v, {Color? color, bool end = false}) => Column(
        crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(k, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(v, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ],
      );
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.v});
  final _HoldingView v;

  @override
  Widget build(BuildContext context) {
    final c = pnlColor(v.pnl);
    return InkWell(
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OrderTicketScreen(symbol: v.h.symbol))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.h.symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text('Qty ${v.h.qty} · Avg ${formatPaise(v.h.avgCostPaise)}',
                      style: Theme.of(context).textTheme.bodySmall),
                  Text('LTP ${formatPaise(v.ltp)}', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatPaise(v.value), style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${formatPaise(v.pnl, sign: true)} (${formatPct(v.pnlPct)})',
                    style: TextStyle(color: c, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
