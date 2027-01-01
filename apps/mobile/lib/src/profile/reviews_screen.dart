import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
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
  const _ReviewCard({required this.review, required this.received});

  final ReviewEntry review;
  final bool received;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = review.personName?.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name == null || name.isEmpty
                        ? strings.travelerNameUnavailable
                        : name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(
                  AppIcons.star,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 4),
                Text('${review.rating}/5'),
              ],
            ),
            const SizedBox(height: 6),
            Text('${review.originCity} → ${review.destinationCity}'),
            Text(
              DateFormat.yMMMd(locale).format(review.createdAt.toLocal()),
              style: Theme.of(context).textTheme.bodySmall,
            ),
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
            if (received) ...[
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
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var rating = 1; rating <= 5; rating++)
                    IconButton(
                      key: Key('review-rating-$rating'),
                      tooltip: '$rating/5',
                      onPressed: () => setState(() => _rating = rating),
                      icon: Icon(
                        AppIcons.star,
                        color: rating <= _rating
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outline,
                      ),
                    ),
                ],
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
