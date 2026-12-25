import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../cv/cv_model.dart';

/// Sign-in and cloud copy. Everything here is optional: when the build has no
/// accounts, or the service is down, the studio works the same in this browser.
class Account extends ChangeNotifier {
  Account._();
  static final instance = Account._();

  SupabaseClient? _db;
  bool recovering = false;

  bool get ready => _db != null;
  User? get user => _db?.auth.currentUser;

  Future<void> init() async {
    if (!Config.accounts || Config.supabaseUrl.isEmpty || Config.supabaseAnon.isEmpty) return;
    try {
      await Supabase.initialize(url: Config.supabaseUrl, anonKey: Config.supabaseAnon);
      _db = Supabase.instance.client;
      _db!.auth.onAuthStateChange.listen((change) {
        if (change.event == AuthChangeEvent.passwordRecovery) recovering = true;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Session: $e'));
    } catch (e) {
      debugPrint('Accounts unavailable: $e');
    }
  }

  /// Runs [job] and returns what to tell the person, or null when it worked.
  Future<String?> _try(Future<void> Function(GoTrueClient auth) job) async {
    final db = _db;
    if (db == null) return 'Accounts are not available right now. Try again later.';
    try {
      await job(db.auth).timeout(const Duration(seconds: 20));
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'We could not reach the server. Check your connection and try again.';
    }
  }

  Future<String?> signIn(String email, String password) =>
      _try((a) => a.signInWithPassword(email: email, password: password));

  Future<String?> signUp(String first, String last, String email, String password) =>
      _try((a) => a.signUp(
            email: email,
            password: password,
            data: {'nombre': first, 'apellido': last},
          ));

  Future<String?> sendReset(String email) =>
      _try((a) => a.resetPasswordForEmail(email, redirectTo: Uri.base.origin));

  Future<String?> changePassword(String password) async {
    final error = await _try((a) => a.updateUser(UserAttributes(password: password)));
    if (error == null) {
      recovering = false;
      notifyListeners();
    }
    return error;
  }

  Future<String?> signOut() => _try((a) => a.signOut());

  Future<Map<String, dynamic>?> loadCv() async {
    final id = user?.id;
    if (id == null) return null;
    try {
      return await _db!.from('perfil_information').select().eq('id', id).maybeSingle();
    } catch (e) {
      debugPrint('Cloud copy not loaded: $e');
      return null;
    }
  }

  Future<void> saveCv(CvValues values) async {
    final id = user?.id;
    if (id == null) return;
    try {
      await _db!.from('perfil_information').upsert({
        'id': id,
        // The table has no column for the job title. It stays in this browser.
        for (final k in cvKeys)
          if (k != 'profesion') k: values[k] ?? '',
      });
    } catch (e) {
      debugPrint('Cloud copy not saved: $e');
    }
  }
}
