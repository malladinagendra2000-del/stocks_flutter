import 'package:flutter/widgets.dart';

import 'data/market_feed.dart';
import 'state/portfolio_store.dart';
import 'state/watchlist_store.dart';

/// Minimal dependency holder (no extra packages needed).
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required super.child,
  });

  final MarketFeed feed;
  final WatchlistStore watchlists;
  final PortfolioStore portfolio;

  static AppScope of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
