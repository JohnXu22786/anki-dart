/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart';
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'review_reminder_service.dart';

/// Small profile-scoped management surface for global and deck reminders.
final class ReviewRemindersScreen extends StatefulWidget {
  const ReviewRemindersScreen({
    required this.profileId,
    required this.deckId,
    required this.service,
    required this.onClose,
    super.key,
  });

  final ProfileId profileId;
  final BigInt deckId;
  final ReviewReminderService service;
  final VoidCallback onClose;

  @override
  State<ReviewRemindersScreen> createState() => _ReviewRemindersScreenState();
}

class _ReviewRemindersScreenState extends State<ReviewRemindersScreen> {
  late Future<List<ReviewReminder>> _load;
  String? _status;
  bool _canRetryPermission = false;

  @override
  void initState() {
    super.initState();
    _load = widget.service.load(widget.profileId);
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() => _load = widget.service.load(widget.profileId));
  }

  Future<void> _addOrEdit({
    ReviewReminder? existing,
    bool global = false,
  }) async {
    final time = await showTimePicker(
      context: context,
      initialTime: existing == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: existing.time.hour, minute: existing.time.minute),
      helpText: 'Choose reminder time',
    );
    if (time == null || !mounted) return;
    final selectedThreshold = await showDialog<int>(
      context: context,
      builder: (_) => _ReminderThresholdDialog(
        title: existing == null ? 'Add reminder' : 'Edit reminder',
        initialValue: existing?.cardTriggerThreshold.threshold ?? 0,
      ),
    );
    if (selectedThreshold == null || !mounted) return;
    final scope =
        existing?.scope ??
        (global
            ? const GlobalReminderScope()
            : DeckSpecificReminderScope(widget.deckId));
    try {
      final reminder = ReviewReminder.createReviewReminder(
        id: existing?.id ?? await widget.service.allocateId(widget.profileId),
        time: ReviewReminderTime(hour: time.hour, minute: time.minute),
        cardTriggerThreshold: ReviewReminderCardTriggerThreshold(
          selectedThreshold,
        ),
        scope: scope,
        enabled: existing?.enabled ?? true,
        latestNotifTime: existing?.latestNotifTime ?? BigInt.zero,
        profileID: widget.profileId.value,
        onlyNotifyIfNoReviews: existing?.onlyNotifyIfNoReviews ?? false,
      );
      final permission = await widget.service.save(widget.profileId, reminder);
      if (mounted) {
        setState(() {
          _canRetryPermission = permission == ReminderPermission.denied;
          _status = switch (permission) {
            ReminderPermission.granted => 'Reminder saved and scheduled.',
            ReminderPermission.denied => 'Reminder saved. Notification permission was denied; enable notifications in system settings, then retry.',
            ReminderPermission.unsupported =>
              'Reminder saved. ${widget.service.availabilityMessage}',
            null => 'Reminder saved and disabled.',
          };
        });
        await _reload();
      }
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(
          () => _status = 'Reminder saved, but scheduling failed: $error',
        );
      }
      await _reload();
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(() => _status = 'Reminder may not have been saved: $error');
      }
    } on Object catch (error) {
      if (mounted) setState(() => _status = 'Could not save reminder: $error');
    }
  }

  Future<void> _delete(ReviewReminder reminder) async {
    try {
      await widget.service.delete(widget.profileId, reminder);
      if (mounted) setState(() => _status = 'Reminder deleted.');
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(
          () => _status =
              'Reminder was retained because cancellation failed. Retry the delete: $error',
        );
      }
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(() => _status = 'Reminder could not be deleted: $error');
      }
    }
    await _reload();
  }

  Future<void> _toggle(ReviewReminder reminder) async {
    final updated = ReviewReminder.createReviewReminder(
      id: reminder.id,
      time: reminder.time,
      cardTriggerThreshold: reminder.cardTriggerThreshold,
      scope: reminder.scope,
      enabled: !reminder.enabled,
      latestNotifTime: reminder.latestNotifTime,
      profileID: widget.profileId.value,
      onlyNotifyIfNoReviews: reminder.onlyNotifyIfNoReviews,
    );
    try {
      final permission = await widget.service.save(widget.profileId, updated);
      if (mounted) {
        setState(() {
          _canRetryPermission = permission == ReminderPermission.denied;
          if (permission == ReminderPermission.denied) {
            _status = 'Reminder saved, but notification permission was denied.';
          }
        });
      }
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(
          () => _status = 'Reminder saved, but scheduling failed: $error',
        );
      }
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(() => _status = 'Reminder may not have been saved: $error');
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _status = 'Could not update reminder: $error');
      }
    }
    await _reload();
  }

  Future<void> _retryPermission() async {
    try {
      final result = await widget.service.permissionForNewReminder();
      if (!mounted) return;
      setState(() {
        _canRetryPermission = result == ReminderPermission.denied;
        _status = switch (result) {
          ReminderPermission.granted => 'Notification permission granted. Enable or save a reminder to schedule it.',
          ReminderPermission.denied => 'Permission is still denied. Enable notifications in system settings.',
          ReminderPermission.unsupported => widget.service.availabilityMessage,
        };
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _canRetryPermission = true;
          _status = 'Could not request notification permission. Retry: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review reminders'),
        leading: MergeSemantics(
          child: Semantics(
            label: strings.backToDecks,
            child: IconButton(
              tooltip: strings.backToDecks,
              onPressed: widget.onClose,
              icon: const Icon(Icons.arrow_back),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<ReviewReminder>>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load reminders.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final reminders = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.service.availabilityMessage),
              if (_status != null)
                Semantics(liveRegion: true, child: Text(_status!)),
              if (_canRetryPermission)
                TextButton(
                  onPressed: _retryPermission,
                  child: const Text('Try notification permission again'),
                ),
              for (final reminder in reminders)
                Card(
                  child: ListTile(
                    title: Text(
                      '${reminder.time.hour.toString().padLeft(2, '0')}:${reminder.time.minute.toString().padLeft(2, '0')}',
                    ),
                    subtitle: Text(
                      reminder.scope is GlobalReminderScope
                          ? 'All decks'
                          : 'Deck ${((reminder.scope as DeckSpecificReminderScope).deckId)} · ${reminder.cardTriggerThreshold.threshold} due cards',
                    ),
                    leading: MergeSemantics(
                      child: Semantics(
                        label: strings.enableReminderAtTime(
                          _reminderTime(reminder),
                        ),
                        child: Switch(
                          value: reminder.enabled,
                          onChanged: (_) => _toggle(reminder),
                        ),
                      ),
                    ),
                    trailing: Wrap(
                      children: [
                        MergeSemantics(
                          child: Semantics(
                            label: strings.editReminderAtTime(
                              _reminderTime(reminder),
                            ),
                            child: IconButton(
                              tooltip: strings.editReminderAtTime(
                                _reminderTime(reminder),
                              ),
                              onPressed: () => _addOrEdit(existing: reminder),
                              icon: const Icon(Icons.edit),
                            ),
                          ),
                        ),
                        MergeSemantics(
                          child: Semantics(
                            label: strings.deleteReminderAtTime(
                              _reminderTime(reminder),
                            ),
                            child: IconButton(
                              tooltip: strings.deleteReminderAtTime(
                                _reminderTime(reminder),
                              ),
                              onPressed: () => _delete(reminder),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _addOrEdit(),
                icon: const Icon(Icons.add_alarm),
                label: const Text('Add deck reminder'),
              ),
              OutlinedButton.icon(
                onPressed: () => _addOrEdit(global: true),
                icon: const Icon(Icons.public),
                label: const Text('Add all-decks reminder'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _reminderTime(ReviewReminder reminder) =>
      '${reminder.time.hour.toString().padLeft(2, '0')}:${reminder.time.minute.toString().padLeft(2, '0')}';
}

final class _ReminderThresholdDialog extends StatefulWidget {
  const _ReminderThresholdDialog({
    required this.title,
    required this.initialValue,
  });

  final String title;
  final int initialValue;

  @override
  State<_ReminderThresholdDialog> createState() =>
      _ReminderThresholdDialogState();
}

final class _ReminderThresholdDialogState
    extends State<_ReminderThresholdDialog> {
  late final TextEditingController _threshold;
  String? _error;

  @override
  void initState() {
    super.initState();
    _threshold = TextEditingController(text: '${widget.initialValue}');
  }

  @override
  void dispose() {
    _threshold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _threshold,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: 'Minimum due cards',
        helperText: '0 reminds regardless of due card count',
        errorText: _error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final value = int.tryParse(_threshold.text);
          if (value == null || value < 0) {
            setState(() => _error = 'Enter a whole number of zero or more.');
            return;
          }
          Navigator.pop(context, value);
        },
        child: const Text('Save'),
      ),
    ],
  );
}
