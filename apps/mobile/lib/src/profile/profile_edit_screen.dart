import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../core/api_failure.dart';
import 'profile_repository.dart';

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _description;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).value;
    _name = TextEditingController(text: user?.name ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _address = TextEditingController(text: user?.postalAddress ?? '');
    _description = TextEditingController(text: user?.description ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.editPersonalInformation)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              key: const Key('profile-name'),
              controller: _name,
              maxLength: 120,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: strings.nameLabel),
              validator: (value) => value == null || value.trim().isEmpty
                  ? strings.requiredField
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('profile-phone'),
              controller: _phone,
              maxLength: 20,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: strings.phoneLabel),
              validator: (value) {
                final number = value?.trim() ?? '';
                if (number.isEmpty ||
                    RegExp(r'^\+?[0-9\s().-]{5,20}$').hasMatch(number)) {
                  return null;
                }
                return strings.invalidPhone;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('profile-address'),
              controller: _address,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: strings.postalAddress,
                alignLabelWithHint: true,
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('profile-description'),
              controller: _description,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: strings.shortDescription,
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('save-profile'),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const CircularProgressIndicator()
                  : Text(strings.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            postalAddress: _address.text.trim(),
            description: _description.text.trim(),
          );
      ref.read(authControllerProvider.notifier).updateProfile(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).profileUpdated)),
        );
        context.pop();
      }
    } on ApiFailure {
      if (mounted) _showFailure();
    } on FormatException {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showFailure() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).profileUpdateFailed)),
    );
  }
}
