import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../theme/colors.dart';
import '../core/api_failure.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'password_reset_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.onClose, this.onAuthenticated, super.key});

  final VoidCallback? onClose;
  final VoidCallback? onAuthenticated;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

enum _LoginStep {
  welcome,
  loginEmail,
  loginPassword,
  registrationEmail,
  registrationName,
  registrationBirthDate,
  registrationSalutation,
  registrationPassword,
  registrationPhone,
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _phoneController = TextEditingController();
  _LoginStep _step = _LoginStep.welcome;
  String _salutation = 'PREFER_NOT_TO_SAY';
  String? _verificationToken;
  bool _codeSent = false;
  bool _busy = false;
  Object? _requestError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codeController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _continueLoginEmail() async {
    if (!_validateEmail()) return;
    setState(() {
      _requestError = null;
      _step = _LoginStep.loginPassword;
    });
  }

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _requestError = null);
    await ref
        .read(authControllerProvider.notifier)
        .signIn(_emailController.text, _passwordController.text);
    if (!mounted) return;
    final authState = ref.read(authControllerProvider);
    if (authState.value != null) {
      widget.onAuthenticated?.call();
    } else if (authState.hasError) {
      setState(() => _requestError = authState.error);
    }
  }

  Future<void> _requestRegistrationCode() async {
    if (!_validateEmail()) return;
    setState(() {
      _busy = true;
      _requestError = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .requestRegistrationCode(_emailController.text);
      if (mounted) setState(() => _codeSent = true);
    } catch (error) {
      if (mounted) setState(() => _requestError = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyRegistrationCode() async {
    if (!_validateEmail() ||
        !RegExp(r'^\d{6}$').hasMatch(_codeController.text)) {
      setState(() => _requestError = const ApiFailure(401));
      return;
    }
    setState(() {
      _busy = true;
      _requestError = null;
    });
    try {
      _verificationToken = await ref
          .read(authRepositoryProvider)
          .verifyRegistrationCode(_emailController.text, _codeController.text);
      if (mounted) {
        setState(() {
          _step = _LoginStep.registrationName;
          _codeController.clear();
        });
      }
    } catch (error) {
      if (mounted) setState(() => _requestError = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final verificationToken = _verificationToken;
    if (verificationToken == null) return;
    setState(() => _requestError = null);
    await ref
        .read(authControllerProvider.notifier)
        .register(
          email: _emailController.text,
          verificationToken: verificationToken,
          firstName: _firstNameController.text,
          lastName: _lastNameController.text,
          birthDate: _birthDateController.text,
          salutation: _salutation,
          password: _passwordController.text,
          phone: _phoneController.text,
        );
    if (!mounted) return;
    final authState = ref.read(authControllerProvider);
    if (authState.value != null) {
      widget.onAuthenticated?.call();
    } else if (authState.hasError) {
      setState(() => _requestError = authState.error);
    }
  }

  bool _validateEmail() {
    final email = _emailController.text.trim();
    if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return true;
    setState(() => _requestError = 'email');
    return false;
  }

  void _back() {
    setState(() {
      _requestError = null;
      _step = switch (_step) {
        _LoginStep.loginEmail ||
        _LoginStep.registrationEmail => _LoginStep.welcome,
        _LoginStep.loginPassword => _LoginStep.loginEmail,
        _LoginStep.registrationName => _LoginStep.registrationEmail,
        _LoginStep.registrationBirthDate => _LoginStep.registrationName,
        _LoginStep.registrationSalutation => _LoginStep.registrationBirthDate,
        _LoginStep.registrationPassword => _LoginStep.registrationSalutation,
        _LoginStep.registrationPhone => _LoginStep.registrationPassword,
        _LoginStep.welcome => _LoginStep.welcome,
      };
    });
  }

  Future<void> _openPasswordReset() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            PasswordResetScreen(initialEmail: _emailController.text.trim()),
      ),
    );
  }

  int? get _registrationStep => switch (_step) {
    _LoginStep.registrationEmail => 1,
    _LoginStep.registrationName => 2,
    _LoginStep.registrationBirthDate => 3,
    _LoginStep.registrationSalutation => 4,
    _LoginStep.registrationPassword => 5,
    _LoginStep.registrationPhone => 6,
    _ => null,
  };

  void _advanceRegistration() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _requestError = null;
      _step = switch (_step) {
        _LoginStep.registrationName => _LoginStep.registrationBirthDate,
        _LoginStep.registrationBirthDate => _LoginStep.registrationSalutation,
        _LoginStep.registrationSalutation => _LoginStep.registrationPassword,
        _LoginStep.registrationPassword => _LoginStep.registrationPhone,
        _ => _step,
      };
    });
  }

  String? _validateBirthDate(String? value, AppLocalizations strings) {
    final date = DateTime.tryParse(value?.trim() ?? '');
    if (date == null || date.isAfter(DateTime.now())) {
      return strings.authInvalidBirthDate;
    }
    final today = DateTime.now();
    var age = today.year - date.year;
    if (today.month < date.month ||
        (today.month == date.month && today.day < date.day)) {
      age--;
    }
    return age >= 18 ? null : strings.authMinimumAge;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final authState = ref.watch(authControllerProvider);
    final registrationStep = _registrationStep;
    final error =
        _requestError ?? (authState.hasError ? authState.error : null);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: _step == _LoginStep.welcome
              ? const Key('close-login')
              : const Key('login-back'),
          tooltip: strings.authBack,
          onPressed: _step == _LoginStep.welcome ? widget.onClose : _back,
          icon: Icon(
            _step == _LoginStep.welcome
                ? AppIcons.close
                : AppIcons.back(context),
          ),
        ),
        title: Text(
          registrationStep == null
              ? strings.loginTitle
              : strings.authRegistrationProgress(registrationStep, 6),
        ),
        bottom: registrationStep == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(value: registrationStep / 6),
              ),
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
                    if (_step == _LoginStep.welcome)
                      _buildWelcome(strings)
                    else
                      ..._buildStep(strings),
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
                    if (_step != _LoginStep.welcome) ...[
                      const SizedBox(height: 20),
                      ElevatedButton(
                        key: const Key('login-submit'),
                        onPressed: _busy || authState.isLoading
                            ? null
                            : _submitAction,
                        child: _busy || authState.isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_submitLabel(strings)),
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

  Widget _buildWelcome(AppLocalizations strings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Icon(AppIcons.luggage, color: AppColors.accent, size: 52),
      const SizedBox(height: 12),
      Text(
        strings.appName,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 32),
      Text(strings.loginTitle, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 20),
      FilledButton(
        key: const Key('login-continue-email'),
        onPressed: () => setState(() {
          _requestError = null;
          _step = _LoginStep.loginEmail;
        }),
        child: Text(strings.authContinueWithEmail),
      ),
      const SizedBox(height: 8),
      TextButton(
        key: const Key('login-open-registration'),
        onPressed: () => setState(() {
          _requestError = null;
          _step = _LoginStep.registrationEmail;
        }),
        child: Text(strings.authNotMember),
      ),
    ],
  );

  List<Widget> _buildStep(AppLocalizations strings) {
    switch (_step) {
      case _LoginStep.welcome:
        return const [];
      case _LoginStep.loginEmail:
        return [
          Text(strings.authContinueWithEmail),
          const SizedBox(height: 16),
          _emailField(strings),
        ];
      case _LoginStep.loginPassword:
        return [
          Text(strings.authPasswordTitle),
          const SizedBox(height: 16),
          _passwordField(strings),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('forgot-password'),
              onPressed: _openPasswordReset,
              child: Text(strings.authForgotPassword),
            ),
          ),
        ];
      case _LoginStep.registrationEmail:
        return [
          Text(strings.authRegistrationTitle),
          const SizedBox(height: 16),
          _emailField(strings, readOnly: _codeSent),
          if (_codeSent) ...[
            const SizedBox(height: 12),
            Text(
              strings.authRegistrationCodeSent(_emailController.text.trim()),
              key: const Key('registration-code-sent'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('registration-code'),
              controller: _codeController,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: strings.codeLabel),
            ),
            TextButton(
              onPressed: () => setState(() {
                _codeSent = false;
                _codeController.clear();
              }),
              child: Text(strings.changeEmail),
            ),
          ],
        ];
      case _LoginStep.registrationName:
        return [
          Text(strings.authNameTitle),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('registration-first-name'),
            controller: _firstNameController,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.givenName],
            decoration: InputDecoration(labelText: strings.authFirstName),
            validator: (value) => value == null || value.trim().isEmpty
                ? strings.requiredField
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('registration-last-name'),
            controller: _lastNameController,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.familyName],
            decoration: InputDecoration(labelText: strings.authLastName),
            validator: (value) => value == null || value.trim().isEmpty
                ? strings.requiredField
                : null,
          ),
        ];
      case _LoginStep.registrationBirthDate:
        return [
          Text(strings.authBirthDateTitle),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('registration-birth-date'),
            controller: _birthDateController,
            keyboardType: TextInputType.datetime,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: strings.authBirthDate,
              hintText: 'YYYY-MM-DD',
            ),
            validator: (value) => _validateBirthDate(value, strings),
          ),
        ];
      case _LoginStep.registrationSalutation:
        return [
          Text(strings.authSalutationTitle),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('registration-salutation'),
            initialValue: _salutation,
            isExpanded: true,
            decoration: InputDecoration(labelText: strings.authSalutation),
            items: [
              DropdownMenuItem(
                value: 'MADAME',
                child: Text(strings.authMadame),
              ),
              DropdownMenuItem(
                value: 'MONSIEUR',
                child: Text(strings.authMonsieur),
              ),
              DropdownMenuItem(
                value: 'PREFER_NOT_TO_SAY',
                child: Text(strings.authPreferNotToSay),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _salutation = value);
            },
          ),
        ];
      case _LoginStep.registrationPassword:
        return [
          Text(strings.authPasswordTitle),
          const SizedBox(height: 16),
          _passwordField(strings),
          const SizedBox(height: 8),
          Text(strings.authPasswordRules),
        ];
      case _LoginStep.registrationPhone:
        return [
          Text(strings.authPhoneTitle),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('registration-phone'),
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.telephoneNumber],
            decoration: InputDecoration(
              labelText: strings.authPhone,
              hintText: '+33612345678',
            ),
            validator: (value) =>
                RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(value?.trim() ?? '')
                ? null
                : strings.authInvalidPhone,
          ),
          const SizedBox(height: 8),
          Text(strings.authPhoneUnverified),
        ];
    }
  }

  Widget _emailField(AppLocalizations strings, {bool readOnly = false}) =>
      TextFormField(
        key: const Key('login-email'),
        controller: _emailController,
        readOnly: readOnly,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        decoration: InputDecoration(
          labelText: strings.emailLabel,
          prefixIcon: const Icon(AppIcons.mail),
        ),
        validator: (value) {
          final email = value?.trim() ?? '';
          return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
              ? null
              : strings.emailRequired;
        },
      );

  Widget _passwordField(AppLocalizations strings) => TextFormField(
    key: const Key('login-password'),
    controller: _passwordController,
    obscureText: true,
    autofillHints: const [AutofillHints.password],
    decoration: InputDecoration(
      labelText: strings.authPassword,
      prefixIcon: const Icon(AppIcons.lock),
    ),
    validator: (value) {
      if (value == null || value.length < 10) {
        return strings.authPasswordRules;
      }
      return null;
    },
  );

  void _submitAction() {
    switch (_step) {
      case _LoginStep.loginEmail:
        _continueLoginEmail();
      case _LoginStep.loginPassword:
        _signIn();
      case _LoginStep.registrationEmail:
        _codeSent ? _verifyRegistrationCode() : _requestRegistrationCode();
      case _LoginStep.registrationName ||
          _LoginStep.registrationBirthDate ||
          _LoginStep.registrationSalutation ||
          _LoginStep.registrationPassword:
        _advanceRegistration();
      case _LoginStep.registrationPhone:
        _register();
      case _LoginStep.welcome:
        break;
    }
  }

  String _submitLabel(AppLocalizations strings) => switch (_step) {
    _LoginStep.loginEmail => strings.authNext,
    _LoginStep.loginPassword => strings.verifyCode,
    _LoginStep.registrationEmail =>
      _codeSent ? strings.authVerifyEmail : strings.authRequestCode,
    _LoginStep.registrationPhone => strings.authRegister,
    _ => strings.authNext,
  };

  String _errorMessage(AppLocalizations strings, Object error) {
    if (error == 'email') return strings.emailRequired;
    if (error is ApiFailure) {
      if (error.statusCode == 429) return strings.rateLimitError;
      if (error.statusCode == 401) {
        return _step == _LoginStep.registrationEmail
            ? strings.invalidCode
            : strings.authInvalidCredentials;
      }
    }
    return strings.genericError;
  }
}
