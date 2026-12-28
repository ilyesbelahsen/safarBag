import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

class TripDatePickerScreen extends StatefulWidget {
  const TripDatePickerScreen({
    this.initialDate,
    this.allowPreviousDay = false,
    super.key,
  });

  final DateTime? initialDate;
  final bool allowPreviousDay;

  @override
  State<TripDatePickerScreen> createState() => _TripDatePickerScreenState();
}

class _TripDatePickerScreenState extends State<TripDatePickerScreen> {
  late final DateTime _firstDate;
  late final DateTime _lastDate;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _firstDate = widget.allowPreviousDay
        ? today.subtract(const Duration(days: 1))
        : today;
    _lastDate = DateTime(_firstDate.year + 2);
    final initialDate = DateUtils.dateOnly(widget.initialDate ?? _firstDate);
    _selectedDate = initialDate.isBefore(_firstDate)
        ? _firstDate
        : initialDate.isAfter(_lastDate)
        ? _lastDate
        : initialDate;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(strings.chooseTravelDate)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: CalendarDatePicker(
                  key: const Key('trip-calendar'),
                  initialDate: _selectedDate,
                  firstDate: _firstDate,
                  lastDate: _lastDate,
                  onDateChanged: (date) => setState(() => _selectedDate = date),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => context.pop(),
                    child: Text(strings.close),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('confirm-trip-date'),
                    onPressed: () => context.pop(_selectedDate),
                    child: Text(strings.selectDate),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
