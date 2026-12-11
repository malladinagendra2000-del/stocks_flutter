import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../app_scope.dart';
import '../../core/format.dart';
import '../../data/catalog.dart';
import '../../models/models.dart';

/// Binds to ONE symbol's quote notifier. Only this widget rebuilds when that
/// symbol ticks, and it flashes green (up) / red (down) briefly.
class LiveQuote extends StatefulWidget {
  const LiveQuote({super.key, required this.quote, required this.builder});

  final ValueListenable<Quote> quote;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  State<LiveQuote> createState() => _LiveQuoteState();
}

class _LiveQuoteState extends State<LiveQuote> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);
  late Quote _q = widget.quote.value;
  int _dir = 0;

  @override
  void initState() {
    super.initState();
    widget.quote.addListener(_onTick);
  }

  @override
  void didUpdateWidget(LiveQuote old) {
    super.didUpdateWidget(old);
    if (old.quote != widget.quote) {
      old.quote.removeListener(_onTick);
      widget.quote.addListener(_onTick);
      _q = widget.quote.value;
      _dir = 0;
      _c.value = 1;
    }
  }

  void _onTick() {
    final n = widget.quote.value;
    final d = n.price.compareTo(_q.price);
    setState(() {
      _q = n;
      if (d != 0) _dir = d;
    });
    if (d != 0) _c.forward(from: 0);
  }

  @override
  void dispose() {
    widget.quote.removeListener(_onTick);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.builder(context, _q);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: child,
        builder: (context, child) {
          final base = _dir >= 0 ? gainColor : lossColor;
          final color = _dir == 0
              ? Colors.transparent
              : Color.lerp(base.withAlpha(90), Colors.transparent, _c.value)!;
          return ColoredBox(color: color, child: child);
        },
      ),
    );
  }
}

/// Row used by Market and Watchlist: symbol, LTP, change, change %.
class QuoteTile extends StatelessWidget {
  const QuoteTile({super.key, required this.symbol, this.onTap, this.trailing});

  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).feed.quote(symbol);
    final name = stockBySymbol(symbol).name;
    return LiveQuote(
      quote: quote,
      builder: (context, q) {
        final color = pnlColor(q.change);
        return InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatPaise(q.price),
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: color,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                    Text('${formatPaise(q.change, sign: true)}  ${formatPct(q.changePct)}',
                        style: TextStyle(fontSize: 12, color: color,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                  ],
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Rebuilds at most once per frame, however many ticks arrive in between.
/// Used where many quotes feed ONE derived view (Holdings summary + sorting).
class FrameCoalescedBuilder extends StatefulWidget {
  const FrameCoalescedBuilder({super.key, required this.listenable, required this.builder});

  final Listenable listenable;
  final WidgetBuilder builder;

  @override
  State<FrameCoalescedBuilder> createState() => _FrameCoalescedBuilderState();
}

class _FrameCoalescedBuilderState extends State<FrameCoalescedBuilder> {
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_mark);
  }

  @override
  void didUpdateWidget(FrameCoalescedBuilder old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_mark);
      widget.listenable.addListener(_mark);
    }
  }

  void _mark() {
    if (_pending) return;
    _pending = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _pending = false;
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_mark);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
