import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/login_prompt.dart';
import '../common/guest_action_notice.dart';
import '../common/identity_requirement_notice.dart';
import '../common/app_route_summary.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../core/api_failure.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../messages/messages_repository.dart';
import 'geo_city_catalog.dart';
import 'public_traveler_avatar.dart';
import 'trip.dart';
import 'trip_search_query.dart';
import 'trips_repository.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({
    required this.tripId,
    this.initialGrams,
    this.initialLuggageTypes,
    this.initialLuggageSelections,
    super.key,
  });

  final String tripId;
  final int? initialGrams;
  final List<String>? initialLuggageTypes;
  final List<TripLuggageSelection>? initialLuggageSelections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final trip = initialLuggageSelections != null
        ? ref.watch(
            tripDetailForSelectionsProvider((
              tripId,
              jsonEncode(
                initialLuggageSelections!
                    .map((selection) => selection.toJson())
                    .toList(),
              ),
            )),
          )
        : initialLuggageTypes != null
        ? ref.watch(
            tripDetailForLuggageTypesProvider((
              tripId,
              initialLuggageTypes!.join(','),
            )),
          )
        : initialGrams == null
        ? ref.watch(tripDetailProvider(tripId))
        : ref.watch(tripDetailForWeightProvider((tripId, initialGrams!)));
    final loadedTrip = trip.asData?.value;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final departure = loadedTrip?.departureLocalAt;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          departure == null
              ? strings.notSpecified
              : DateFormat('EEEE d MMMM', locale).format(departure),
        ),
      ),
      bottomNavigationBar: loadedTrip == null
          ? null
          : _TripActionBar(
              trip: loadedTrip,
              initialGrams: initialGrams,
              initialLuggageSelections: initialLuggageSelections,
            ),
      body: trip.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (error, _) => _DetailFailure(
          message: error is ApiFailure && error.statusCode == 404
              ? strings.notFound
              : strings.genericError,
          onRetry: () {
            if (initialLuggageSelections != null) {
              ref.invalidate(
                tripDetailForSelectionsProvider((
                  tripId,
                  jsonEncode(
                    initialLuggageSelections!
                        .map((selection) => selection.toJson())
                        .toList(),
                  ),
                )),
              );
            } else if (initialLuggageTypes != null) {
              ref.invalidate(
                tripDetailForLuggageTypesProvider((
                  tripId,
                  initialLuggageTypes!.join(','),
                )),
              );
            } else if (initialGrams == null) {
              ref.invalidate(tripDetailProvider(tripId));
            } else {
              ref.invalidate(
                tripDetailForWeightProvider((tripId, initialGrams!)),
              );
            }
          },
        ),
        data: (trip) => _TripDetail(
          trip: trip,
          grams: initialGrams,
          luggageTypes: initialLuggageTypes,
          luggageSelections: initialLuggageSelections,
        ),
      ),
    );
  }
}

class _TripDetail extends ConsumerWidget {
  const _TripDetail({
    required this.trip,
    this.grams,
    this.luggageTypes,
    this.luggageSelections,
  });

  final Trip trip;
  final int? grams;
  final List<String>? luggageTypes;
  final List<TripLuggageSelection>? luggageSelections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final languageCode = Localizations.localeOf(context).languageCode;
    final user = ref.watch(authControllerProvider).value;
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final departureTime = trip.departureLocalAt;
    final arrivalTime = trip.arrivalLocalAt;
    final timeFormat = DateFormat.Hm(locale);
    final priceCents =
        grams == null && luggageTypes == null && luggageSelections == null
        ? trip.startingPriceCents
        : trip.searchPriceCents;
    final searchedGrams = grams;
    final formattedPrice = priceCents == null
        ? '—'
        : NumberFormat.currency(
            locale: locale,
            symbol: '€',
          ).format(priceCents / 100);
    final displayPrice =
        grams == null && luggageTypes == null && luggageSelections == null
        ? strings.fromPrice(formattedPrice)
        : formattedPrice;
    final luggageOptions = trip.luggageOptions.where((option) {
      if (!option.isAvailable) return false;
      if (luggageTypes != null && !luggageTypes!.contains(option.luggageType)) {
        return false;
      }
      if (luggageSelections != null &&
          !luggageSelections!.any(
            (selection) =>
                selection.luggageType == option.luggageType &&
                (selection.mode == LuggageSelectionMode.full
                    ? option.pricingMode == 'FULL'
                    : option.pricingMode == 'PER_KILO' &&
                          option.supports(selection.grams!)),
          )) {
        return false;
      }
      return searchedGrams == null || option.supports(searchedGrams);
    });
    final traveler = trip.traveler;
    final origin =
        cityCatalog?.formatCity(
          trip.originCityId,
          trip.originCity,
          languageCode,
        ) ??
        trip.originCity;
    final destination =
        cityCatalog?.formatCity(
          trip.destinationCityId,
          trip.destinationCity,
          languageCode,
        ) ??
        trip.destinationCity;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppRouteSummary(
                  departureTime: departureTime == null
                      ? strings.notSpecified
                      : timeFormat.format(departureTime),
                  origin: origin,
                  arrivalTime: arrivalTime == null
                      ? null
                      : timeFormat.format(arrivalTime),
                  destination: destination,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  displayPrice,
                  key: const Key('trip-price-to-pay'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                for (final option in luggageOptions)
                  _DetailRow(
                    label: _luggageTypeLabel(strings, option.luggageType),
                    value: _luggageCapacityLabel(option, strings, locale),
                  ),
              ],
            ),
          ),
        ),
        if (traveler != null) ...[
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('open-public-traveler-profile'),
              onTap: () => context.push('/travelers/${traveler.id}'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        PublicTravelerAvatar(
                          travelerId: traveler.id,
                          firstName: traveler.firstName,
                          radius: AppSpacing.avatarStandardRadius,
                          photoAvailable: traveler.profilePhotoAvailable,
                          identityVerified: traveler.identityVerified,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            traveler.firstName ??
                                strings.travelerNameUnavailable,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Icon(AppIcons.forward(context)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          traveler.identityVerified
                              ? AppIcons.verified
                              : AppIcons.profile,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            traveler.identityVerified
                                ? strings.profileVerified
                                : strings.profileNotVerified,
                          ),
                        ),
                        if (traveler.rating != null &&
                            traveler.reviewCount > 0) ...[
                          Icon(
                            AppIcons.star,
                            size: 16,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            strings.travelerRating(
                              NumberFormat(
                                '0.0',
                                locale,
                              ).format(traveler.rating),
                              traveler.reviewCount.toString(),
                            ),
                          ),
                        ] else
                          Text(strings.newTraveler),
                      ],
                    ),
                    if (traveler.description?.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(traveler.description!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
        if (user == null) ...[
          const SizedBox(height: 12),
          GuestActionNotice(message: strings.guestBookingNotice),
        ] else if (user.identityStatus != 'VERIFIED') ...[
          const SizedBox(height: 12),
          IdentityRequirementNotice(message: strings.bookingIdentityNotice),
        ],
      ],
    );
  }
}

String _luggageTypeLabel(AppLocalizations strings, String type) =>
    switch (type) {
      'HOLD' => strings.holdLuggage,
      'CABIN' => strings.cabinLuggage,
      'BACKPACK' => strings.backpackLuggage,
      _ => type,
    };

String _luggageCapacityLabel(
  TripLuggageOption option,
  AppLocalizations strings,
  String locale,
) {
  final grams = option.pricingMode == 'FULL'
      ? option.maxGrams
      : option.remainingGrams;
  if (grams == null) return '';
  final weight = NumberFormat.decimalPattern(locale).format(grams / 1_000);
  return option.pricingMode == 'FULL'
      ? strings.maxWeightSummary(weight)
      : strings.remainingWeightSummary(weight);
}

class _TripActionBar extends ConsumerStatefulWidget {
  const _TripActionBar({
    required this.trip,
    this.initialGrams,
    this.initialLuggageSelections,
  });

  final Trip trip;
  final int? initialGrams;
  final List<TripLuggageSelection>? initialLuggageSelections;

  @override
  ConsumerState<_TripActionBar> createState() => _TripActionBarState();
}

class _TripActionBarState extends ConsumerState<_TripActionBar> {
  bool _contacting = false;

  Future<void> _contact() async {
    final signedIn = await requireSignIn(context, ref);
    if (!signedIn || !mounted) return;
    final user = ref.read(authControllerProvider).value;
    if (user?.id == widget.trip.traveler?.id) {
      _showMessage(AppLocalizations.of(context).cannotContactYourself);
      return;
    }

    setState(() => _contacting = true);
    try {
      final conversation = await ref
          .read(messagesRepositoryProvider)
          .openTripConversation(widget.trip.id);
      if (mounted) {
        context.push('/messages/${conversation.conversationId}');
      }
    } catch (error) {
      if (mounted) {
        final strings = AppLocalizations.of(context);
        _showMessage(
          error is ApiFailure && error.statusCode == 429
              ? strings.rateLimitError
              : error is ApiFailure &&
                    (error.statusCode == 403 || error.statusCode == 404)
              ? strings.contactUnavailable
              : error is ApiFailure && error.statusCode == 400
              ? strings.cannotContactYourself
              : strings.genericError,
        );
      }
    } finally {
      if (mounted) setState(() => _contacting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _requestBooking() async {
    var selections = widget.initialLuggageSelections;
    if (selections == null && widget.initialGrams == null) {
      selections = await context.push<List<TripLuggageSelection>>(
        '/luggage-search',
      );
      if (selections == null || !mounted) return;
    }

    await context.pushNamed<void>(
      'bookingRequest',
      pathParameters: {'tripId': widget.trip.id},
      queryParameters: {
        if (widget.initialGrams != null) 'grams': '${widget.initialGrams}',
        if (selections != null)
          'luggage': jsonEncode(
            selections.map((selection) => selection.toJson()).toList(),
          ),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    final isSelf = user?.id == widget.trip.traveler?.id;
    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.background,
          boxShadow: [AppShadows.floating],
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('contact-traveler'),
                  onPressed: _contacting || isSelf ? null : _contact,
                  icon: _contacting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(AppIcons.messages),
                  label: Text(strings.contactTraveler),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('request-booking'),
                  onPressed: _requestBooking,
                  icon: const Icon(AppIcons.luggage),
                  label: Text(strings.requestBooking),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _DetailFailure extends StatelessWidget {
  const _DetailFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppStateView(
    icon: AppIcons.error,
    message: message,
    action: TextButton(
      onPressed: onRetry,
      child: Text(AppLocalizations.of(context).retry),
    ),
  );
}
