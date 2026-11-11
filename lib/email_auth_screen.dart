import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({
    super.key,
    required this.registering,
    required this.onSubmit,
  });

  final bool registering;
  final Future<void> Function(String email, String password) onSubmit;

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _submitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_email.text.trim(), _password.text);
      TextInput.finishAutofillContext();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _authError(error.code));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Nie udało się połączyć. Spróbuj ponownie.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _authError(String code) => switch (code) {
    'invalid-email' => 'Wpisz poprawny adres email.',
    'email-already-in-use' => 'Konto z tym adresem email już istnieje.',
    'weak-password' => 'Hasło jest zbyt słabe. Użyj silniejszego hasła.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Nieprawidłowy email lub hasło.',
    'user-disabled' => 'To konto zostało wyłączone.',
    'too-many-requests' => 'Zbyt wiele prób. Spróbuj ponownie później.',
    'network-request-failed' =>
      'Sprawdź połączenie z internetem i spróbuj ponownie.',
    'operation-not-allowed' => 'Logowanie emailem jest obecnie niedostępne.',
    _ =>
      widget.registering
          ? 'Nie udało się utworzyć konta. Spróbuj ponownie.'
          : 'Nie udało się zalogować. Spróbuj ponownie.',
  };

  @override
  Widget build(BuildContext context) {
    final registering = widget.registering;
    return Scaffold(
      appBar: AppBar(title: Text(registering ? 'Rejestracja' : 'Logowanie')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: AutofillGroup(
                onDisposeAction: AutofillContextAction.cancel,
                child: Form(
                  key: _form,
                  autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _email,
                        enabled: !_submitting,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Adres email',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value?.trim() ?? '')
                            ? null
                            : 'Wpisz poprawny adres email.',
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _password,
                        enabled: !_submitting,
                        obscureText: _obscurePassword,
                        enableSuggestions: false,
                        autocorrect: false,
                        textInputAction: registering
                            ? TextInputAction.next
                            : TextInputAction.done,
                        autofillHints: [
                          registering
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        onFieldSubmitted: registering ? null : (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Hasło',
                          helperText: registering
                              ? 'Co najmniej 6 znaków'
                              : null,
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Pokaż hasło'
                                : 'Ukryj hasło',
                            onPressed: _submitting
                                ? null
                                : () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Wpisz hasło.';
                          }
                          if (registering && value.length < 6) {
                            return 'Hasło musi mieć co najmniej 6 znaków.';
                          }
                          return null;
                        },
                      ),
                      if (registering) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _confirmation,
                          enabled: !_submitting,
                          obscureText: _obscurePassword,
                          enableSuggestions: false,
                          autocorrect: false,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            labelText: 'Powtórz hasło',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) => value == _password.text
                              ? null
                              : 'Hasła muszą być takie same.',
                        ),
                      ],
                      if (_error case final error?)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            error,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: Text(
                          _submitting
                              ? 'Proszę czekać…'
                              : registering
                              ? 'Utwórz konto'
                              : 'Zaloguj się',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
