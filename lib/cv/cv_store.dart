import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account/account.dart';
import 'cv_model.dart';

/// The CV being written. Kept in this browser, and in the account when there is one.
class CvStore extends ChangeNotifier {
  static const _slot = 'cv_draft';

  CvValues _values = {};
  String _lang = 'en';
  bool _langPicked = false;
  Timer? _timer;

  CvValues get values => _values;
  String get lang => _lang;
  bool get isEmpty => _values.values.every((v) => v.trim().isEmpty);

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_slot);
      if (raw != null) {
        final saved = jsonDecode(raw) as Map<String, dynamic>;
        _values = _clean(saved['values'] as Map<String, dynamic>? ?? const {});
        _lang = saved['lang'] == 'es' ? 'es' : 'en';
        _langPicked = saved['picked'] == true;
      }
    } catch (e) {
      debugPrint('Draft not readable: $e');
    }
    await syncFromAccount();
  }

  /// An empty page takes what the account holds. A page in progress wins over it.
  Future<void> syncFromAccount() async {
    if (isEmpty) {
      final cloud = await Account.instance.loadCv();
      if (cloud != null) _values = _clean(cloud);
    }
    notifyListeners();
  }

  static CvValues _clean(Map<String, dynamic> raw) => {
        for (final k in cvKeys)
          if ((raw[k]?.toString() ?? '').isNotEmpty) k: raw[k].toString(),
      };

  void set(String key, String value) {
    if (_values[key] == value) return;
    _values = {..._values, key: value};
    _changed();
  }

  void merge(CvValues found) {
    _values = {..._values, ...found};
    _changed();
  }

  void replace(CvValues values) {
    _values = {...values};
    _changed();
  }

  /// Follows the language that was spoken until someone picks one by hand.
  void heard(String? language) {
    if (_langPicked || language == null) return;
    _lang = language.startsWith('es') || language.startsWith('spa') ? 'es' : 'en';
    _changed();
  }

  void pickLang(String lang) {
    _lang = lang;
    _langPicked = true;
    _changed();
  }

  void _changed() {
    notifyListeners();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), save);
  }

  Future<void> save() async {
    _timer?.cancel();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (isEmpty) {
        await prefs.remove(_slot);
      } else {
        await prefs.setString(
          _slot,
          jsonEncode({'values': _values, 'lang': _lang, 'picked': _langPicked}),
        );
      }
    } catch (e) {
      debugPrint('Draft not saved: $e');
    }
    await Account.instance.saveCv(_values);
  }
}
