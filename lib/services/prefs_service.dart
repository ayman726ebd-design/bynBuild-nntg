import 'package:shared_preferences/shared_preferences.dart';

class PrefsService {
  PrefsService(this._prefs);

  static const String _keyFavorites = 'favorite_sermon_numbers_v1';
  static const String _positionPrefix = 'sermon_pos_ms_';

  final SharedPreferences _prefs;

  static Future<PrefsService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PrefsService(prefs);
  }

  Set<int> getFavorites() {
    final list = _prefs.getStringList(_keyFavorites) ?? const <String>[];
    return list.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> saveFavorites(Set<int> favorites) async {
    await _prefs.setStringList(
      _keyFavorites,
      favorites.map((n) => n.toString()).toList(growable: false),
    );
  }

  Duration getSavedPosition(int sermonNumber) {
    final ms = _prefs.getInt('$_positionPrefix$sermonNumber') ?? 0;
    return ms > 0 ? Duration(milliseconds: ms) : Duration.zero;
  }

  Future<void> savePosition(int sermonNumber, Duration position) async {
    if (position.inSeconds < 2) return;
    await _prefs.setInt('$_positionPrefix$sermonNumber', position.inMilliseconds);
  }

  Future<void> clearPosition(int sermonNumber) async {
    await _prefs.remove('$_positionPrefix$sermonNumber');
  }
}
