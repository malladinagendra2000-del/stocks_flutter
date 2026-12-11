class Stock {
  const Stock(this.symbol, this.name, this.startPaise);
  final String symbol;
  final String name;
  final int startPaise;
}

/// Immutable price snapshot. [price] and [prevClose] are in paise.
class Quote {
  const Quote(this.price, this.prevClose);
  final int price;
  final int prevClose;
  int get change => price - prevClose;
  double get changePct => prevClose == 0 ? 0 : change * 100 / prevClose;
}

enum Side { buy, sell }

class Holding {
  const Holding({required this.symbol, required this.qty, required this.invested});
  final String symbol;
  final int qty;

  /// Total cost basis in paise. Avg cost is derived, so it never drifts.
  final int invested;

  int get avgCostPaise => qty == 0 ? 0 : (invested + qty ~/ 2) ~/ qty;

  Map<String, dynamic> toJson() => {'s': symbol, 'q': qty, 'i': invested};
  factory Holding.fromJson(Map<String, dynamic> j) =>
      Holding(symbol: j['s'] as String, qty: j['q'] as int, invested: j['i'] as int);
}

class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.qty,
    required this.price,
    required this.time,
  });
  final String id;
  final String symbol;
  final Side side;
  final int qty;
  final int price; // paise, LTP at submission
  final DateTime time;
  int get value => qty * price;

  Map<String, dynamic> toJson() => {
        'id': id,
        's': symbol,
        'side': side.name,
        'q': qty,
        'p': price,
        't': time.millisecondsSinceEpoch,
      };
  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        symbol: j['s'] as String,
        side: Side.values.byName(j['side'] as String),
        qty: j['q'] as int,
        price: j['p'] as int,
        time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
      );
}

class Watchlist {
  Watchlist({required this.id, required this.name, List<String>? symbols})
      : symbols = symbols ?? [];
  final String id;
  String name;
  final List<String> symbols;

  Map<String, dynamic> toJson() => {'id': id, 'n': name, 's': symbols};
  factory Watchlist.fromJson(Map<String, dynamic> j) => Watchlist(
        id: j['id'] as String,
        name: j['n'] as String,
        symbols: List<String>.from(j['s'] as List),
      );
}
