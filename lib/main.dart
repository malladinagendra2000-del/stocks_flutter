import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'data/market_feed.dart';
import 'state/portfolio_store.dart';
import 'state/watchlist_store.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final feed = MarketFeed()..start();
  runApp(AppScope(
    feed: feed,
    watchlists: WatchlistStore(prefs),
    portfolio: PortfolioStore(prefs),
    child: const TradingApp(),
  ));
}

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trading App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF3D7BFF),
      ),
      home: const HomeShell(),
    );
  }
}
