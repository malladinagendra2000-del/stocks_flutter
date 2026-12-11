import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'catalog.dart';

/// Mock market-data feed. The SINGLE source of prices for the whole app.
///
/// * One [ValueNotifier<Quote>] per symbol, so a widget bound to a symbol is
///   rebuilt only when *that* symbol ticks (and always shows the right symbol,
///   regardless of list order).
/// * Runs independently of any screen, so returning to a screen always shows
///   current prices.
/// * [ticksPerSecPerStock] is configurable at runtime (Market > speed icon).
class MarketFeed {
  MarketFeed({int seed = 42}) : _rnd = Random(seed) {
    for (final s in kStocks) {
      _quotes[s.symbol] = ValueNotifier(Quote(s.startPaise, s.startPaise));
    }
  }

  final Random _rnd;
  final Map<String, ValueNotifier<Quote>> _quotes = {};
  final ValueNotifier<int> ticksPerSecPerStock = ValueNotifier(2);
  Timer? _timer;

  ValueNotifier<Quote> quote(String symbol) => _quotes[symbol]!;
  int priceOf(String symbol) => _quotes[symbol]!.value.price;

  void start() {
    ticksPerSecPerStock.addListener(_reschedule);
    _reschedule();
  }

  void dispose() {
    _timer?.cancel();
    ticksPerSecPerStock.removeListener(_reschedule);
  }

  void _reschedule() {
    _timer?.cancel();
    final totalPerSec = ticksPerSecPerStock.value.clamp(1, 50) * kStocks.length;
    final ms = max(2, (1000 / totalPerSec).round());
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) => _tick());
  }

  void _tick() {
    final symbol = kStocks[_rnd.nextInt(kStocks.length)].symbol;
    final n = _quotes[symbol]!;
    final q = n.value;

    // Random walk: up to +/-0.1% per tick, min 1 paisa move.
    var delta = (q.price * (_rnd.nextDouble() - 0.5) * 0.002).round();
    if (delta == 0) delta = _rnd.nextBool() ? 1 : -1;

    // Circuit limits: stay within +/-10% of previous close.
    final lo = (q.prevClose * 0.9).round();
    final hi = (q.prevClose * 1.1).round();
    final next = (q.price + delta).clamp(lo, hi);
    if (next == q.price) return;
    n.value = Quote(next, q.prevClose);
  }
}
