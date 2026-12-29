import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../theme/spacing.dart';
import 'geo_city_catalog.dart';

class CityPickerScreen extends ConsumerStatefulWidget {
  const CityPickerScreen({super.key});

  @override
  ConsumerState<CityPickerScreen> createState() => _CityPickerScreenState();
}

class _CityPickerScreenState extends ConsumerState<CityPickerScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDelay;
  String _query = '';

  @override
  void dispose() {
    _searchDelay?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    _searchDelay?.cancel();
    _searchDelay = Timer(const Duration(milliseconds: 120), () {
      if (mounted) setState(() => _query = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final catalog = ref.watch(geoCityCatalogProvider);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          key: const Key('city-search'),
          controller: _searchController,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _search,
          decoration: InputDecoration(
            hintText: strings.citySearchHint,
            border: InputBorder.none,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: catalog.when(
              loading: () => Center(
                child: Semantics(
                  label: strings.loading,
                  child: const CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => AppStateView(
                icon: AppIcons.error,
                message: strings.genericError,
                action: TextButton(
                  onPressed: () => ref.invalidate(geoCityCatalogProvider),
                  child: Text(strings.retry),
                ),
              ),
              data: (catalog) {
                if (_query.trim().isEmpty) {
                  return AppStateView(
                    icon: AppIcons.search,
                    message: strings.citySearchPrompt,
                  );
                }
                final cities = catalog.search(_query);
                if (cities.isEmpty) {
                  return AppStateView(
                    icon: AppIcons.locationOff,
                    message: strings.citySearchNoResults,
                  );
                }
                return ListView.builder(
                  key: const Key('city-suggestions'),
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  itemCount: cities.length,
                  itemBuilder: (context, index) {
                    final city = cities[index];
                    return ListTile(
                      key: Key('city-option-${city.id}'),
                      leading: const Icon(AppIcons.location),
                      title: Text(city.displayName(languageCode)),
                      onTap: () => context.pop(city),
                    );
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              child: Text(
                strings.geoNamesAttribution,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CitySelectorField extends StatelessWidget {
  const CitySelectorField({
    required this.fieldKey,
    required this.label,
    required this.icon,
    required this.city,
    required this.onSelected,
    super.key,
  });

  final Key fieldKey;
  final String label;
  final IconData icon;
  final GeoCity? city;
  final ValueChanged<GeoCity> onSelected;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;

    return FormField<GeoCity>(
      key: ValueKey('$fieldKey-form-${city?.id}'),
      initialValue: city,
      validator: (value) => value == null ? strings.requiredField : null,
      builder: (field) => InkWell(
        key: fieldKey,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        onTap: () async {
          final selected = await context.push<GeoCity>('/city-picker');
          if (selected == null || !context.mounted || !field.mounted) return;
          field.didChange(selected);
          onSelected(selected);
        },
        child: InputDecorator(
          isEmpty: field.value == null,
          decoration: InputDecoration(
            labelText: label,
            errorText: field.errorText,
            prefixIcon: Icon(icon),
            suffixIcon: Icon(AppIcons.forward(context)),
          ),
          child: field.value == null
              ? const SizedBox.shrink()
              : Text(
                  field.value!.displayName(languageCode),
                  textAlign: TextAlign.start,
                ),
        ),
      ),
    );
  }
}
