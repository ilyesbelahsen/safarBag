import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'trip_search_query.dart';

class LuggageSearchScreen extends StatefulWidget {
  const LuggageSearchScreen({this.initialSelections = const [], super.key});

  final List<TripLuggageSelection> initialSelections;

  @override
  State<LuggageSearchScreen> createState() => _LuggageSearchScreenState();
}

class _LuggageSearchScreenState extends State<LuggageSearchScreen> {
  static const _types = ['HOLD', 'CABIN', 'BACKPACK'];
  final _formKey = GlobalKey<FormState>();
  final Map<String, String> _modes = {};
  final Map<String, TextEditingController> _weights = {};

  @override
  void initState() {
    super.initState();
    for (final type in _types) {
      final selection = widget.initialSelections
          .where((item) => item.luggageType == type)
          .firstOrNull;
      _modes[type] = switch (selection?.mode) {
        LuggageSelectionMode.perKilo => 'PER_KILO',
        LuggageSelectionMode.full => 'FULL',
        null => 'NONE',
      };
      _weights[type] = TextEditingController(
        text: selection?.grams == null
            ? ''
            : NumberFormat('0.###').format(selection!.grams! / 1_000),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _weights.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _parseGrams(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final kilograms = int.tryParse(parts.first);
    final fraction = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(3, '0'));
    if (kilograms == null || fraction == null) return null;
    final grams = kilograms * 1_000 + fraction;
    return grams > 0 && grams <= 2_147_483_647 ? grams : null;
  }

  void _confirm() {
    final selections = <TripLuggageSelection>[];
    for (final type in _types) {
      final mode = _modes[type];
      if (mode == 'PER_KILO') {
        final grams = _parseGrams(_weights[type]!.text);
        if (grams == null) {
          _formKey.currentState?.validate();
          return;
        }
        selections.add(
          TripLuggageSelection(
            luggageType: type,
            mode: LuggageSelectionMode.perKilo,
            grams: grams,
          ),
        );
      } else if (mode == 'FULL') {
        selections.add(
          TripLuggageSelection(
            luggageType: type,
            mode: LuggageSelectionMode.full,
          ),
        );
      }
    }
    if (selections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).luggageSelectionRequired),
        ),
      );
      return;
    }
    Navigator.of(context).pop(selections);
  }

  String _typeLabel(AppLocalizations strings, String type) => switch (type) {
    'HOLD' => strings.holdLuggage,
    'CABIN' => strings.cabinLuggage,
    _ => strings.backpackLuggage,
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.searchWhatToSend)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            for (final type in _types) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _typeLabel(strings, type),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        key: Key('luggage-mode-$type'),
                        initialValue: _modes[type],
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.searchWhatToSend,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'NONE',
                            child: Text(strings.luggageNothing),
                          ),
                          DropdownMenuItem(
                            value: 'PER_KILO',
                            child: Text(strings.luggagePerKilo),
                          ),
                          DropdownMenuItem(
                            value: 'FULL',
                            child: Text(strings.luggageComplete),
                          ),
                        ],
                        onChanged: (value) => setState(() {
                          _modes[type] = value ?? 'NONE';
                        }),
                      ),
                      if (_modes[type] == 'PER_KILO') ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          key: Key('luggage-weight-$type'),
                          controller: _weights[type],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9,.]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: strings.searchWeightKg,
                          ),
                          validator: (value) =>
                              _modes[type] == 'PER_KILO' &&
                                  _parseGrams(value ?? '') == null
                              ? strings.invalidWeight
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              key: const Key('confirm-luggage-selection'),
              onPressed: _confirm,
              child: Text(strings.confirmLuggageSelection),
            ),
          ],
        ),
      ),
    );
  }
}
