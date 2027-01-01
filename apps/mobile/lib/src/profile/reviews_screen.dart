import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../trips/public_traveler_avatar.dart';
import '../trips/public_traveler_repository.dart';
import '../theme/spacing.dart';
import 'reviews_repository.dart';

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.reviews),
          bottom: TabBar(
            tabs: [
              Tab(text: strings.reviewsReceived),
              Tab(text: strings.reviewsGiven),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ReviewsList(received: true),
            _ReviewsList(received: false),
          ],
        ),
      ),
    );
  }
}

class PublicTravelerReviewsScreen extends ConsumerWidget {
  const PublicTravelerReviewsScreen({required this.travelerId, super.key});

  final String travelerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final traveler = ref.watch(publicTravelerProvider(travelerId));
    final reviews = ref.watch(publicTravelerReviewsProvider(travelerId));
    return Scaffold(
      appBar: AppBar(),
      body: traveler.when(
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
            onPressed: () => ref.invalidate(publicTravelerProvider(travelerId)),
            child: Text(strings.retry),
          ),
        ),
        data: (profile) => reviews.when(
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
              onPressed: () =>
                  ref.invalidate(publicTravelerReviewsProvider(travelerId)),
              child: Text(strings.retry),
            ),
          ),
          data: (entries) {
            final locale = Localizations.localeOf(context).toLanguageTag();
            final average = profile.rating == null
                ? strings.publicNoRating
                : '${NumberFormat('0.0', locale).format(profile.rating)}/5';
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Text(
                        strings.publicAverageRatingTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            AppIcons.star,
                            color: Theme.of(context).colorScheme.primary,
                            size: 30,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            average,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(strings.reviewCount(profile.reviewCount.toString())),
                    ],
                  ),
                ),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: Text(strings.noReviewsYet)),
                  )
                else
                  for (final review in entries) ...[
                    _ReviewCard(
                      review: review,
                      received: true,
                      allowReport: false,
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReviewsList extends ConsumerWidget {
  const _ReviewsList({required this.received});

  final bool received;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final reviews = ref.watch(
      received ? receivedReviewsProvider : givenReviewsProvider,
    );
    return reviews.when(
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
          onPressed: () => ref.invalidate(
            received ? receivedReviewsProvider : givenReviewsProvider,
          ),
          child: Text(strings.retry),
        ),
      ),
      data: (entries) => entries.isEmpty
          ? Center(child: Text(strings.noReviewsYet))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _ReviewCard(review: entries[index], received: received),
            ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({
    required this.review,
    required this.received,
    this.allowReport = true,
  });

  final ReviewEntry review;
  final bool received;
  final bool allowReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final name = review.personName?.trim();
    final personId = review.personId;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: Key('review-person-${review.id}'),
            onTap: personId == null
                ? null
                : () => context.push('/travelers/$personId'),
            child: ListTile(
              leading: personId == null
                  ? const Icon(AppIcons.profile)
                  : PublicTravelerAvatar(
                      travelerId: personId,
                      firstName: name,
                      radius: AppSpacing.avatarStandardRadius,
                      photoAvailable: review.personPhotoAvailable,
                      identityVerified: review.personIdentityVerified,
                    ),
              title: Text(
                name == null || name.isEmpty
                    ? strings.travelerNameUnavailable
                    : name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              trailing: personId == null
                  ? null
                  : Icon(AppIcons.forward(context)),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_ratingCategory(strings, review.rating)),
                if (review.comment?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text(review.comment!),
                ],
                if (!received) ...[
                  const SizedBox(height: 8),
                  Text(
                    review.removed
                        ? strings.reviewRemoved
                        : review.published
                        ? strings.reviewPublished
                        : strings.reviewPending,
                  ),
                ],
                if (received && allowReport) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      key: Key('report-review-${review.id}'),
                      onPressed: () => _report(context, ref, strings),
                      icon: const Icon(AppIcons.flag),
                      label: Text(strings.reportReview),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _report(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations strings,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _ReviewReportDialog(strings: strings),
    );
    if (reason == null || !context.mounted) return;
    try {
      await ref.read(reviewsRepositoryProvider).report(review.id, reason);
      if (!context.mounted) return;
      ref.invalidate(receivedReviewsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.reviewReportSent)));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.genericError)));
      }
    }
  }
}

String _ratingCategory(AppLocalizations strings, int rating) =>
    switch (rating) {
      5 => strings.reviewRatingExcellent,
      4 => strings.reviewRatingGood,
      3 => strings.reviewRatingCorrect,
      2 => strings.reviewRatingDisappointing,
      _ => strings.reviewRatingVeryDisappointing,
    };

class _ReviewReportDialog extends StatefulWidget {
  const _ReviewReportDialog({required this.strings});

  final AppLocalizations strings;

  @override
  State<_ReviewReportDialog> createState() => _ReviewReportDialogState();
}

class _ReviewReportDialogState extends State<_ReviewReportDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.strings.reportReview),
    content: TextField(
      controller: _controller,
      minLines: 2,
      maxLines: 5,
      maxLength: 1_000,
      decoration: InputDecoration(labelText: widget.strings.reviewReportReason),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.strings.cancel),
      ),
      FilledButton(
        onPressed: () {
          final reason = _controller.text.trim();
          if (reason.length >= 3) Navigator.pop(context, reason);
        },
        child: Text(widget.strings.submitReviewReport),
      ),
    ],
  );
}

class ReviewComposerScreen extends ConsumerStatefulWidget {
  const ReviewComposerScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  ConsumerState<ReviewComposerScreen> createState() =>
      _ReviewComposerScreenState();
}

class _ReviewComposerScreenState extends ConsumerState<ReviewComposerScreen> {
  final _commentController = TextEditingController();
  int _rating = 0;
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final status = ref.watch(bookingReviewStatusProvider(widget.bookingId));
    return Scaffold(
      appBar: AppBar(title: Text(strings.reviewBooking)),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => AppStateView(
          icon: AppIcons.error,
          message: strings.genericError,
          action: TextButton(
            onPressed: () =>
                ref.invalidate(bookingReviewStatusProvider(widget.bookingId)),
            child: Text(strings.retry),
          ),
        ),
        data: (value) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (value.submitted)
              Text(strings.reviewAlreadySubmitted)
            else if (!value.eligible)
              Text(strings.reviewPeriodEnded)
            else ...[
              Text(
                strings.reviewRating,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              RadioGroup<int>(
                groupValue: _rating,
                onChanged: (value) {
                  if (value != null) setState(() => _rating = value);
                },
                child: Column(
                  children: [
                    for (final rating in [5, 4, 3, 2, 1])
                      RadioListTile<int>(
                        key: Key('review-rating-$rating'),
                        value: rating,
                        title: Text(_ratingCategory(strings, rating)),
                      ),
                  ],
                ),
              ),
              TextField(
                controller: _commentController,
                maxLength: 500,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: strings.reviewComment,
                  hintText: strings.reviewCommentHint,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('submit-review'),
                onPressed: _rating == 0 || _submitting ? null : _submit,
                child: _submitting
                    ? const CircularProgressIndicator()
                    : Text(strings.submitReview),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final strings = AppLocalizations.of(context);
    setState(() => _submitting = true);
    try {
      await ref
          .read(reviewsRepositoryProvider)
          .submit(widget.bookingId, _rating, _commentController.text);
      ref.invalidate(bookingReviewStatusProvider(widget.bookingId));
      ref.invalidate(givenReviewsProvider);
      ref.invalidate(receivedReviewsProvider);
      if (mounted) context.go('/profile/reviews');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.genericError)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
