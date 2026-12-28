import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../core/api_failure.dart';
import 'auth_repository.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.onClose, this.onAuthenticated, super.key});

  final VoidCallback? onClose;
  final VoidCallback? onAuthenticated;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _requestingCode = false;
  Object? _requestError;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _requestingCode = true;
      _requestError = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestCode(_emailController.text);
      if (mounted) setState(() => _codeSent = true);
    } catch (error) {
      if (mounted) setState(() => _requestError = error);
    } finally {
      if (mounted) setState(() => _requestingCode = false);
    }
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _requestError = const ApiFailure(401));
      return;
    }
    setState(() => _requestError = null);
    await ref
        .read(authControllerProvider.notifier)
        .signIn(_emailController.text, code);
    if (mounted && ref.read(authControllerProvider).value != null) {
      widget.onAuthenticated?.call();
    }
  }

  void _changeEmail() {
    setState(() {
      _codeSent = false;
      _codeController.clear();
      _requestError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);
    final error =
        _requestError ?? (authState.hasError ? authState.error : null);

    return Scaffold(
      appBar: widget.onClose == null
          ? null
          : AppBar(
              leading: IconButton(
                key: const Key('close-login'),
                tooltip: strings.close,
                onPressed: widget.onClose,
                icon: const Icon(Icons.close),
              ),
              title: Text(strings.loginTitle),
            ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.luggage_outlined,
                      color: Color(0xFFE8603C),
                      size: 52,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      strings.appName,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      strings.loginTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(strings.loginDescription),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const Key('login-email'),
                      controller: _emailController,
                      readOnly: _codeSent,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: strings.emailLabel,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(email)
                            ? null
                            : strings.emailRequired;
                      },
                    ),
                    if (_codeSent) ...[
                      const SizedBox(height: 12),
                      Text(
                        strings.codeSent(_emailController.text.trim()),
                        key: const Key('code-sent-message'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('login-code'),
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: strings.codeLabel,
                          prefixIcon: const Icon(Icons.lock_outline),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: _changeEmail,
                          child: Text(strings.changeEmail),
                        ),
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage(strings, error),
                        key: const Key('login-error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      key: const Key('login-submit'),
                      onPressed: _requestingCode || authState.isLoading
                          ? null
                          : _codeSent
                          ? _verifyCode
                          : _requestCode,
                      child: _requestingCode || authState.isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _codeSent ? strings.verifyCode : strings.sendCode,
                            ),
                    ),
                    if (authState.hasError && !_codeSent) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => ref
                            .read(authControllerProvider.notifier)
                            .retrySession(),
                        child: Text(strings.retry),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _errorMessage(AppLocalizations strings, Object error) {
    if (error is ApiFailure) {
      if (error.statusCode == 429) return strings.rateLimitError;
      if (error.statusCode == 401) return strings.invalidCode;
    }
    return strings.genericError;
  }
}
