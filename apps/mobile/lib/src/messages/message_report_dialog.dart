import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'messages_repository.dart';

class MessageReportDraft {
  const MessageReportDraft({required this.reason, this.comment});

  final MessageReportReason reason;
  final String? comment;
}

Future<MessageReportDraft?> showMessageReportDialog(
  BuildContext context, {
  required bool isMessage,
}) => showDialog<MessageReportDraft>(
  context: context,
  builder: (_) => _MessageReportDialog(isMessage: isMessage),
);

class _MessageReportDialog extends StatefulWidget {
  const _MessageReportDialog({required this.isMessage});

  final bool isMessage;

  @override
  State<_MessageReportDialog> createState() => _MessageReportDialogState();
}

class _MessageReportDialogState extends State<_MessageReportDialog> {
  final TextEditingController _commentController = TextEditingController();
  MessageReportReason? _selectedReason;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.isMessage ? strings.reportMessage : strings.reportConversation,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.reportReason),
            RadioGroup<MessageReportReason>(
              groupValue: _selectedReason,
              onChanged: (value) => setState(() => _selectedReason = value),
              child: Column(
                children: [
                  for (final reason in MessageReportReason.values)
                    RadioListTile<MessageReportReason>(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_reasonLabel(strings, reason)),
                      value: reason,
                    ),
                ],
              ),
            ),
            Text(strings.reportPrivacyNotice),
            TextField(
              key: const Key('message-report-comment'),
              controller: _commentController,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(labelText: strings.reportCommentHint),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.close),
        ),
        FilledButton(
          key: const Key('submit-message-report'),
          onPressed: _selectedReason == null
              ? null
              : () => Navigator.pop(
                  context,
                  MessageReportDraft(
                    reason: _selectedReason!,
                    comment: _commentController.text.trim(),
                  ),
                ),
          child: Text(strings.submitReport),
        ),
      ],
    );
  }
}

String _reasonLabel(AppLocalizations strings, MessageReportReason reason) =>
    switch (reason) {
      MessageReportReason.scamOrOffPlatformPayment => strings.reportScam,
      MessageReportReason.prohibitedItem => strings.reportProhibitedItem,
      MessageReportReason.insultsOrHarassment => strings.reportHarassment,
      MessageReportReason.other => strings.reportOther,
    };
