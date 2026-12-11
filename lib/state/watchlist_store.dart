import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class WatchlistStore extends ChangeNotifier {
  WatchlistStore(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  final List<Watchlist> _lists = [];
  String? _selectedId;

  List<Watchlist> get lists => List.unmodifiable(_lists);

  Watchlist? get selected {
    if (_lists.isEmpty) return null;
    return _lists.firstWhere((l) => l.id == _selectedId, orElse: () => _lists.first);
  }

  void _load() {
    final raw = _prefs.getString('watchlists');
    if (raw == null) {
      // First run only: seed one list so the app isn't blank.
      _lists.add(Watchlist(id: _newId(), name: 'Favourites', symbols: ['RELIANCE', 'TCS', 'INFY']));
      _selectedId = _lists.first.id;
      _save();
      return;
    }
    for (final e in jsonDecode(raw) as List) {
      _lists.add(Watchlist.fromJson(Map<String, dynamic>.from(e as Map)));
    }
    _selectedId = _prefs.getString('watchlist_selected');
  }

  void _save() {
    _prefs.setString('watchlists', jsonEncode(_lists.map((e) => e.toJson()).toList()));
    if (_selectedId != null) _prefs.setString('watchlist_selected', _selectedId!);
  }

  void _commit() {
    _save();
    notifyListeners();
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void select(String id) {
    _selectedId = id;
    _commit();
  }

  void create(String name) {
    final w = Watchlist(id: _newId(), name: name.trim());
    _lists.add(w);
    _selectedId = w.id;
    _commit();
  }

  void rename(String id, String name) {
    _lists.firstWhere((l) => l.id == id).name = name.trim();
    _commit();
  }

  void delete(String id) {
    _lists.removeWhere((l) => l.id == id);
    _selectedId = _lists.isEmpty ? null : _lists.first.id;
    if (_selectedId == null) _prefs.remove('watchlist_selected');
    _commit();
  }

  void addSymbol(String id, String symbol) {
    final l = _lists.firstWhere((l) => l.id == id);
    if (!l.symbols.contains(symbol)) l.symbols.add(symbol);
    _commit();
  }

  void removeSymbol(String id, String symbol) {
    _lists.firstWhere((l) => l.id == id).symbols.remove(symbol);
    _commit();
  }

  void reorder(String id, int oldIndex, int newIndex) {
    final l = _lists.firstWhere((l) => l.id == id);
    if (newIndex > oldIndex) newIndex -= 1;
    final s = l.symbols.removeAt(oldIndex);
    l.symbols.insert(newIndex, s);
    _commit();
  }
}
