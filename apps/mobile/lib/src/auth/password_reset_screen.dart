import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../core/api_failure.dart';
import 'auth_repository.dart';

class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({this.initialEmail = '', super.key});

  final String initialEmail;

  @override
  ConsumerState<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

class _PasswordResetScreenState extends ConsumerState<PasswordResetScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _codeRequested = false;
  bool _busy = false;
  bool _completed = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    if (!_validEmail()) {
      setState(() => _error = 'email');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(_emailController.text);
      if (mounted) setState(() => _codeRequested = true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_validEmail()) {
      setState(() => _error = 'email');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(_codeController.text.trim())) {
      setState(() => _error = const ApiFailure(401));
      return;
    }
    if (_passwordController.text.length < 10) {
      setState(() => _error = 'password');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(
            _emailController.text,
            _codeController.text,
            _passwordController.text,
          );
      if (mounted) setState(() => _completed = true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _validEmail() =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
          .hasMatch(_emailController.text.trim());

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.authResetTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(strings.authResetTitle),
                  const SizedBox(height: 12),
                  Text(strings.authResetRequest),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('reset-email'),
                    controller: _emailController,
                    readOnly: _codeRequested || _completed,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(labelText: strings.emailLabel),
                  ),
                  if (_codeRequested && !_completed) ...[
                    const SizedBox(height: 12),
                    Text(
                      strings.authResetCodeSent(_emailController.text.trim()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('reset-code'),
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.center,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: strings.authResetCode,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('reset-password'),
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: strings.authNewPassword,
                      ),
                    ),
                  ],
                  if (_completed) ...[
                    const SizedBox(height: 20),
                    Text(
                      strings.authResetSuccess,
                      key: const Key('reset-password-success'),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage(strings),
                      key: const Key('reset-password-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  if (!_completed) ...[
                    const SizedBox(height: 20),
                    ElevatedButton(
                      key: const Key('reset-password-submit'),
                      onPressed: _busy
                          ? null
                          : _codeRequested
                          ? _resetPassword
                          : _requestCode,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _codeRequested
                                  ? strings.authResetSubmit
                                  : strings.authRequestCode,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _errorMessage(AppLocalizations strings) {
    final error = _error;
    if (error == 'email') return strings.emailRequired;
    if (error == 'password') return strings.authPasswordRules;
    if (error is ApiFailure && error.statusCode == 429) {
      return strings.rateLimitError;
    }
    return strings.invalidCode;
  }
}
