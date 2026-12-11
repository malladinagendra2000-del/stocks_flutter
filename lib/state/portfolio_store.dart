import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Wallet + holdings + order history. All amounts are integer paise.
class PortfolioStore extends ChangeNotifier {
  PortfolioStore(this._prefs) {
    _load();
  }

  static const int startingBalance = 100000000; // ₹10,00,000
  static const int maxQty = 1000000;

  final SharedPreferences _prefs;
  int _wallet = startingBalance;
  final Map<String, Holding> _holdings = {};
  final List<Order> _orders = [];

  int get wallet => _wallet;
  Map<String, Holding> get holdings => Map.unmodifiable(_holdings);
  List<Order> get orders => List.unmodifiable(_orders);
  int heldQty(String symbol) => _holdings[symbol]?.qty ?? 0;

  void _load() {
    _wallet = _prefs.getInt('wallet') ?? startingBalance;
    final h = _prefs.getString('holdings');
    if (h != null) {
      for (final e in jsonDecode(h) as List) {
        final x = Holding.fromJson(Map<String, dynamic>.from(e as Map));
        _holdings[x.symbol] = x;
      }
    }
    final o = _prefs.getString('orders');
    if (o != null) {
      for (final e in jsonDecode(o) as List) {
        _orders.add(Order.fromJson(Map<String, dynamic>.from(e as Map)));
      }
    }
  }

  void _save() {
    _prefs.setInt('wallet', _wallet);
    _prefs.setString('holdings', jsonEncode(_holdings.values.map((e) => e.toJson()).toList()));
    _prefs.setString('orders', jsonEncode(_orders.map((e) => e.toJson()).toList()));
  }

  /// Executes a market order at [price] (the LTP at the moment of submission).
  ({String? error, Order? order}) placeOrder({
    required String symbol,
    required Side side,
    required int qty,
    required int price,
  }) {
    if (qty <= 0) return (error: 'Quantity must be greater than zero', order: null);
    if (qty > maxQty) return (error: 'Maximum quantity per order is $maxQty', order: null);
    final value = qty * price;
    final existing = _holdings[symbol];

    if (side == Side.buy) {
      if (value > _wallet) return (error: 'Insufficient balance for this order', order: null);
      _wallet -= value;
      _holdings[symbol] = Holding(
        symbol: symbol,
        qty: (existing?.qty ?? 0) + qty,
        invested: (existing?.invested ?? 0) + value,
      );
    } else {
      final held = existing?.qty ?? 0;
      if (qty > held) return (error: 'You hold only $held share(s) of $symbol', order: null);
      // Remove cost basis proportionally (integer math, rounded half up).
      final removed = qty == held ? existing!.invested : (existing!.invested * qty + held ~/ 2) ~/ held;
      _wallet += value;
      if (qty == held) {
        _holdings.remove(symbol);
      } else {
        _holdings[symbol] = Holding(symbol: symbol, qty: held - qty, invested: existing.invested - removed);
      }
    }

    final order = Order(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: side,
      qty: qty,
      price: price,
      time: DateTime.now(),
    );
    _orders.add(order);
    _save();
    notifyListeners();
    return (error: null, order: order);
  }
}
