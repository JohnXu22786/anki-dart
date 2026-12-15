/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart';
import 'package:flutter/foundation.dart';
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

  @override
  void initState() {
    super.initState();
    _load = widget.service.load(widget.profileId);
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() {
      _load = widget.service.load(widget.profileId);
    });
  }

  Future<void> _addOrEdit({
    ReviewReminder? existing,
    bool global = false,
  }) async {
    final strings = AppLocalizations.of(context)!;
    final time = await showTimePicker(
      context: context,
      initialTime: existing == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: existing.time.hour, minute: existing.time.minute),
      helpText: strings.reminderTimePickerHelp,
    );
    if (time == null || !mounted) return;
    final selectedThreshold = await showDialog<int>(
      context: context,
      builder: (_) => _ReminderThresholdDialog(
        title: existing == null ? strings.addReminder : strings.editReminder,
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
      final permission = await widget.service.save(
        widget.profileId,
        reminder,
        retryPending: true,
      );
      if (mounted) {
        setState(() {
          _status = switch (permission) {
            ReminderPermission.granted => strings.reminderSavedScheduled,
            ReminderPermission.denied =>
              !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                  ? strings.reminderSavedPermissionDenied
                  : strings.reminderTogglePermissionDenied,
            ReminderPermission.unsupported => strings.reminderSavedUnsupported(
              widget.service.availabilityMessage,
            ),
            null => strings.reminderSavedDisabled,
          };
        });
        await _reload();
      }
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderSchedulingFailed(error.toString()),
        );
      }
      await _reload();
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderPersistenceFailed(error.toString()),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _status = strings.reminderSaveFailed(error.toString()));
      }
    }
  }

  Future<void> _delete(ReviewReminder reminder) async {
    final strings = AppLocalizations.of(context)!;
    try {
      await widget.service.delete(widget.profileId, reminder);
      if (mounted) setState(() => _status = strings.reminderDeleted);
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderDeleteSchedulingFailed(
            error.toString(),
          ),
        );
      }
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderDeletePersistenceFailed(
            error.toString(),
          ),
        );
      }
    }
    await _reload();
  }

  Future<void> _toggle(ReviewReminder reminder) async {
    final strings = AppLocalizations.of(context)!;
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
      final permission = await widget.service.save(
        widget.profileId,
        updated,
        retryPending: true,
      );
      if (mounted) {
        setState(() {
          _status = switch (permission) {
            ReminderPermission.granted => strings.reminderSavedScheduled,
            ReminderPermission.denied => strings.reminderTogglePermissionDenied,
            ReminderPermission.unsupported => strings.reminderSavedUnsupported(
              widget.service.availabilityMessage,
            ),
            null => strings.reminderSavedDisabled,
          };
        });
      }
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderSchedulingFailed(error.toString()),
        );
      }
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderPersistenceFailed(error.toString()),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _status = strings.reminderUpdateFailed(error.toString()),
        );
      }
    }
    await _reload();
  }

  Future<void> _retryPermission() async {
    final strings = AppLocalizations.of(context)!;
    try {
      final result = await widget.service.retryPermission(widget.profileId);
      if (!mounted) return;
      setState(() {
        _status = switch (result.permission) {
          ReminderPermission.granted =>
            result.scheduledCount > 0
                ? strings.reminderSavedScheduled
                : strings.reminderPermissionGranted,
          ReminderPermission.denied => strings.reminderPermissionDenied,
          ReminderPermission.unsupported =>
            strings.reminderPermissionUnsupported(
              widget.service.availabilityMessage,
            ),
        };
      });
    } on ReminderSchedulingException catch (error) {
      if (mounted) {
        setState(() {
          _status = strings.reminderSchedulingFailed(error.toString());
        });
      }
    } on ReminderPersistenceException catch (error) {
      if (mounted) {
        setState(() {
          _status = strings.reminderPersistenceFailed(error.toString());
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _status = strings.retryNotificationPermissionFailed(error.toString());
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.reviewRemindersTitle),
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
            return Center(child: Text(strings.reviewRemindersLoadFailed));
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
              if (reminders.any(
                (item) =>
                    widget.service.needsScheduling(widget.profileId, item),
              ))
                TextButton(
                  onPressed: _retryPermission,
                  child: Text(strings.retryNotificationPermission),
                ),
              for (final reminder in reminders)
                Card(
                  child: ListTile(
                    title: Text(
                      '${reminder.time.hour.toString().padLeft(2, '0')}:${reminder.time.minute.toString().padLeft(2, '0')}',
                    ),
                    subtitle: Text(
                      reminder.scope is GlobalReminderScope
                          ? strings.allDecksScope
                          : strings.deckReminderScope(
                              (reminder.scope as DeckSpecificReminderScope)
                                  .deckId
                                  .toString(),
                              reminder.cardTriggerThreshold.threshold,
                            ),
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
                label: Text(strings.addDeckReminder),
              ),
              OutlinedButton.icon(
                onPressed: () => _addOrEdit(global: true),
                icon: const Icon(Icons.public),
                label: Text(strings.addAllDecksReminder),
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
        labelText: AppLocalizations.of(context)!.minimumDueCards,
        helperText: AppLocalizations.of(context)!.reminderThresholdHelp,
        errorText: _error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(AppLocalizations.of(context)!.cancel),
      ),
      FilledButton(
        onPressed: () {
          final value = int.tryParse(_threshold.text);
          if (value == null || value < 0) {
            setState(
              () =>
                  _error = AppLocalizations.of(context)!
                      .reminderThresholdInvalid,
            );
            return;
          }
          Navigator.pop(context, value);
        },
        child: Text(AppLocalizations.of(context)!.save),
      ),
    ],
  );
}
