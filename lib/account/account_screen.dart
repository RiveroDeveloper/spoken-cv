import 'package:flutter/material.dart';

import '../cv/cv_store.dart';
import '../ui/theme.dart';
import 'account.dart';

enum _Mode { signIn, signUp, forgot, newPassword }

/// Sign in, sign up and password recovery, on one card.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  late _Mode _mode = Account.instance.recovering ? _Mode.newPassword : _Mode.signIn;
  bool _busy = false;
  bool _visible = false;
  String? _error;
  String? _done;

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _show(_Mode mode) => setState(() {
        _mode = mode;
        _error = _done = null;
      });

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = _done = null;
    });
    final account = Account.instance;
    final email = _email.text.trim();
    final error = await switch (_mode) {
      _Mode.signIn => account.signIn(email, _password.text),
      _Mode.signUp => account.signUp(_first.text.trim(), _last.text.trim(), email, _password.text),
      _Mode.forgot => account.sendReset(email),
      _Mode.newPassword => account.changePassword(_password.text),
    };
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (error == null && account.user == null) {
        _done = _mode == _Mode.forgot
            ? 'Check your email. We sent you a link to choose a new password.'
            : 'Check your email to confirm your account, then sign in.';
      }
    });
  }

  String? _needed(String? v) => (v ?? '').trim().isEmpty ? 'Fill this in' : null;
  String? _isEmail(String? v) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v ?? '').trim()) ? null : 'Write a valid email';

  /// New passwords follow the rule. Existing ones are for the server to judge.
  String? _isPassword(String? v) {
    final p = v ?? '';
    if (_mode == _Mode.signIn) return p.isEmpty ? 'Write your password' : null;
    final ok = p.length >= 8 && p.contains(RegExp('[A-Z]')) && p.contains(RegExp(r'[^A-Za-z0-9\s]'));
    return ok ? null : 'Use 8 characters or more, with a capital letter and a symbol';
  }

  @override
  Widget build(BuildContext context) {
    final (title, action) = switch (_mode) {
      _Mode.signIn => ('Sign in', 'Sign in'),
      _Mode.signUp => ('Create your account', 'Create account'),
      _Mode.forgot => ('Forgot your password?', 'Send me a link'),
      _Mode.newPassword => ('Choose a new password', 'Save password'),
    };
    return Scaffold(
      body: Desk(
        lamp: const Alignment(0, -.3),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Wordmark(height: 38),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Tone.glass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Tone.edge),
                    ),
                    child: Form(
                      key: _form,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(title, style: const TextStyle(fontSize: 28, height: 1.1, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 18),
                            if (_mode == _Mode.signUp) ...[
                              _field('First name', _first, _needed, AutofillHints.givenName),
                              _field('Last name', _last, _needed, AutofillHints.familyName),
                            ],
                            if (_mode != _Mode.newPassword) _field('Email', _email, _isEmail, AutofillHints.email),
                            if (_mode != _Mode.forgot)
                              _field(
                                'Password',
                                _password,
                                _isPassword,
                                _mode == _Mode.signIn ? AutofillHints.password : AutofillHints.newPassword,
                                hidden: true,
                              ),
                            if (_error ?? _done case final note?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    note,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      height: 1.35,
                                      color: _error == null ? Tone.rose : Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ),
                              ),
                            FilledButton(onPressed: _busy ? null : _send, child: Text(_busy ? 'One moment' : action)),
                            if (_mode != _Mode.newPassword) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  if (_mode == _Mode.signIn) ...[
                                    TextButton(
                                      onPressed: () => _show(_Mode.signUp),
                                      child: const Text('Create an account'),
                                    ),
                                    TextButton(
                                      onPressed: () => _show(_Mode.forgot),
                                      child: const Text('Forgot password'),
                                    ),
                                  ] else
                                    TextButton(
                                      onPressed: () => _show(_Mode.signIn),
                                      child: const Text('Back to sign in'),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController text,
    FormFieldValidator<String> check,
    String autofill, {
    bool hidden = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: text,
          validator: check,
          obscureText: hidden && !_visible,
          autofillHints: [autofill],
          onFieldSubmitted: (_) => _send(),
          keyboardType: autofill == AutofillHints.email ? TextInputType.emailAddress : null,
          decoration: InputDecoration(
            labelText: label,
            errorMaxLines: 2,
            suffixIcon: hidden
                ? TextButton(
                    onPressed: () => setState(() => _visible = !_visible),
                    child: Text(_visible ? 'Hide' : 'Show'),
                  )
                : null,
          ),
        ),
      );
}

/// Who is signed in, and the way out.
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key, required this.store});
  final CvStore store;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        tooltip: 'Account',
        icon: const Icon(Icons.person_outline_rounded, color: Tone.text),
        onSelected: (choice) async {
          if (choice == 'password') {
            final email = Account.instance.user?.email;
            if (email == null) return;
            final messenger = ScaffoldMessenger.of(context);
            final error = await Account.instance.sendReset(email);
            messenger.showSnackBar(SnackBar(content: Text(error ?? 'We sent a link to $email')));
          } else {
            await store.save();
            await Account.instance.signOut();
            // The next person at this browser should not find this CV.
            store.replace({});
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(enabled: false, child: Text(Account.instance.user?.email ?? '')),
          const PopupMenuItem(value: 'password', child: Text('Change password')),
          const PopupMenuItem(value: 'out', child: Text('Sign out')),
        ],
      );
}
