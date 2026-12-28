import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/login_prompt.dart';
import '../settings/locale_controller.dart';
import 'trip_search_query.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _departureController = TextEditingController();
  final _arrivalController = TextEditingController();
  final _gramsController = TextEditingController();
  final _dateController = TextEditingController();
  DateTime? _travelDate;

  @override
  void dispose() {
    _departureController.dispose();
    _arrivalController.dispose();
    _gramsController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      locale: Localizations.localeOf(context),
      initialDate: _travelDate ?? today,
      firstDate: today,
      lastDate: DateTime(today.year + 2),
    );
    if (selected != null && mounted) {
      setState(() {
        _travelDate = selected;
        _dateController.text = DateFormat.yMMMd(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(selected);
      });
    }
  }

  void _search() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final gramsText = _gramsController.text.trim();
    final grams = gramsText.isEmpty ? null : int.parse(gramsText);
    final query = TripSearchQuery(
      departure: _departureController.text.trim(),
      arrival: _arrivalController.text.trim(),
      date: _travelDate,
      grams: grams,
    );
    context.goNamed(
      'searchResults',
      queryParameters: query.toQueryParameters(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.appName),
        actions: [
          PopupMenuButton<String>(
            key: const Key('guest-language-menu'),
            tooltip: strings.language,
            icon: const Icon(Icons.translate),
            onSelected: (languageCode) => ref
                .read(localeControllerProvider.notifier)
                .setLanguage(languageCode),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'fr', child: Text(strings.french)),
              PopupMenuItem(value: 'ar', child: Text(strings.arabic)),
            ],
          ),
          IconButton(
            tooltip: strings.profileTitle,
            onPressed: () async {
              final signedIn = await requireSignIn(context, ref);
              if (!context.mounted || !signedIn) return;
              context.go('/profile');
            },
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.luggage_outlined,
                      size: 52,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      strings.searchTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      key: const Key('departure-city'),
                      controller: _departureController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: strings.departureCity,
                        prefixIcon: const Icon(Icons.trip_origin),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? strings.requiredField
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('arrival-city'),
                      controller: _arrivalController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: strings.arrivalCity,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? strings.requiredField
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('travel-date'),
                      readOnly: true,
                      onTap: _chooseDate,
                      decoration: InputDecoration(
                        labelText: strings.travelDate,
                        hintText: strings.anyDate,
                        prefixIcon: const Icon(Icons.calendar_month_outlined),
                        suffixIcon: _travelDate == null
                            ? null
                            : IconButton(
                                tooltip: strings.anyDate,
                                onPressed: () => setState(() {
                                  _travelDate = null;
                                  _dateController.clear();
                                }),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      controller: _dateController,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('weight-grams'),
                      controller: _gramsController,
                      keyboardType: TextInputType.number,
                      textDirection: ui.TextDirection.ltr,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: strings.weightGrams,
                        prefixIcon: const Icon(Icons.scale_outlined),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        final grams = int.tryParse(text);
                        return grams == null ||
                                grams <= 0 ||
                                grams > 2_147_483_647
                            ? strings.invalidWeight
                            : null;
                      },
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      key: const Key('search-trips'),
                      onPressed: _search,
                      icon: const Icon(Icons.search),
                      label: Text(strings.searchTrips),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
