import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A buyer's favourite product ids, saved on this device per account.
class Favourites extends ChangeNotifier {
  final int userId;
  final Set<int> _ids = {};
  Favourites(this.userId);

  String get _key => 'favourites_$userId';

  bool has(int id) => _ids.contains(id);
  int get count => _ids.length;

  /// Newest first.
  List<int> get ids => _ids.toList().reversed.toList();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final stored = p.getStringList(_key) ?? [];
    _ids.addAll(stored.map(int.tryParse).whereType<int>());
    notifyListeners();
  }

  Future<void> toggle(int id) async {
    if (!_ids.remove(id)) _ids.add(id);
    notifyListeners();
    await _save();
  }

  Future<void> remove(int id) async {
    if (_ids.remove(id)) {
      notifyListeners();
      await _save();
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, _ids.map((e) => '$e').toList());
  }
}
