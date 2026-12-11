import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../data/catalog.dart';
import '../models/models.dart';
import '../state/portfolio_store.dart';
import 'order_confirmation_screen.dart';

class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({super.key, required this.symbol, this.initialSide = Side.buy});

  final String symbol;
  final Side initialSide;

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  final _qtyController = TextEditingController();
  late Side _side = widget.initialSide;
  String? _submitError;

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  /// Returns (qty, error). qty is null when empty/invalid.
  ({int? qty, String? error}) _validate(int price, PortfolioStore pf) {
    final raw = _qtyController.text.trim();
    if (raw.isEmpty) return (qty: null, error: null);
    final n = int.tryParse(raw);
    if (n == null) {
      if (raw.startsWith('-')) return (qty: null, error: 'Quantity cannot be negative');
      if (double.tryParse(raw) != null) return (qty: null, error: 'Quantity must be a whole number');
      return (qty: null, error: 'Enter a valid quantity');
    }
    if (n <= 0) return (qty: null, error: 'Quantity must be greater than zero');
    if (n > PortfolioStore.maxQty) {
      return (qty: null, error: 'Maximum quantity per order is ${PortfolioStore.maxQty}');
    }
    if (_side == Side.buy) {
      if (n * price > pf.wallet) {
        return (
          qty: null,
          error: 'Order value ${formatPaise(n * price)} exceeds available balance ${formatPaise(pf.wallet)}'
        );
      }
    } else {
      final held = pf.heldQty(widget.symbol);
      if (n > held) {
        return (qty: null, error: held == 0 ? 'You do not hold ${widget.symbol}' : 'You hold only $held share(s)');
      }
    }
    return (qty: n, error: null);
  }

  void _submit() {
    final app = AppScope.of(context);
    final qty = int.tryParse(_qtyController.text.trim());
    if (qty == null) return;
    // Executes at the LTP at THIS moment, then re-validates against it.
    final result = app.portfolio.placeOrder(
      symbol: widget.symbol,
      side: _side,
      qty: qty,
      price: app.feed.priceOf(widget.symbol),
    );
    if (result.error != null) {
      setState(() => _submitError = result.error);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderConfirmationScreen(order: result.order!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final quote = app.feed.quote(widget.symbol);
    final stock = stockBySymbol(widget.symbol);
    final isBuy = _side == Side.buy;
    final accent = isBuy ? gainColor : lossColor;

    return Scaffold(
      appBar: AppBar(title: Text('${isBuy ? 'Buy' : 'Sell'} ${widget.symbol}')),
      body: ListenableBuilder(
        // Re-evaluates on: price tick, wallet/holdings change, typing.
        listenable: Listenable.merge([quote, app.portfolio, _qtyController]),
        builder: (context, _) {
          final q = quote.value;
          final v = _validate(q.price, app.portfolio);
          final qty = int.tryParse(_qtyController.text.trim());
          final projected = (qty != null && qty > 0) ? qty * q.price : null;
          final held = app.portfolio.heldQty(widget.symbol);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<Side>(
                segments: const [
                  ButtonSegment(value: Side.buy, label: Text('Buy')),
                  ButtonSegment(value: Side.sell, label: Text('Sell')),
                ],
                selected: {_side},
                onSelectionChanged: (s) => setState(() {
                  _side = s.first;
                  _submitError = null;
                }),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(stock.symbol, style: Theme.of(context).textTheme.titleLarge),
                            Text(stock.name, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('LTP', style: TextStyle(fontSize: 12)),
                          Text(formatPaise(q.price),
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: pnlColor(q.change))),
                          Text('${formatPaise(q.change, sign: true)}  ${formatPct(q.changePct)}',
                              style: TextStyle(fontSize: 12, color: pnlColor(q.change))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _kv('Available balance', formatPaise(app.portfolio.wallet)),
              _kv('Shares held', '$held'),
              const SizedBox(height: 12),
              TextField(
                controller: _qtyController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  border: const OutlineInputBorder(),
                  errorText: v.error,
                  errorMaxLines: 3,
                ),
                onChanged: (_) => _submitError = null,
              ),
              const SizedBox(height: 12),
              _kv('Order value (at LTP)', projected == null ? '—' : formatPaise(projected), bold: true),
              if (_submitError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_submitError!, style: const TextStyle(color: lossColor)),
                ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52)),
                onPressed: v.qty == null ? null : _submit,
                child: Text(isBuy ? 'BUY' : 'SELL'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _kv(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k),
            Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, fontSize: bold ? 18 : 14)),
          ],
        ),
      );
}
