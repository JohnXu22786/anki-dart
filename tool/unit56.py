#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build a traceable Unit 56 parity gap table from the frozen Unit 48 index."""
import argparse
import csv
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'docs/UNIT48_INVENTORY.tsv'
OUTPUT = ROOT / 'docs/UNIT56_GAPS.tsv'
FIELDS = ['kind', 'source', 'occurrence', 'identifier', 'area', 'feature_path',
          'service_path', 'persistence', 'test_path', 'classification', 'note']

# Evidence pointers are deliberately coarse-grained: they direct inspection but
# do not establish that a particular upstream occurrence is implemented.
EVIDENCE = {
    'ink': ('apps/anki/lib/reviewer_whiteboard.dart', 'apps/anki/lib/reviewer_session_controller.dart', 'session-model', 'apps/anki/test/reviewer_screen_test.dart'),
    'review': ('apps/anki/lib/reviewer_screen.dart', 'apps/anki/lib/reviewer_session_controller.dart', 'collection', 'apps/anki/test/reviewer_screen_test.dart'),
    'bindings': ('apps/anki/lib/reviewer_controls.dart', 'apps/anki/lib/reviewer_input_preferences.dart', 'device-preferences', 'apps/anki/test/reviewer_input_preferences_test.dart'),
    'display': ('apps/anki/lib/global_preferences_screen.dart', 'apps/anki/lib/shared_profile_runtime.dart', 'device-preferences', 'apps/anki/test/shared_preferences_screen_test.dart'),
    'study': ('apps/anki/lib/study_preferences.dart', 'apps/anki/lib/collection_runtime.dart', 'collection-config', 'apps/anki/test/core_collection_saved_config_test.dart'),
    'retention': ('apps/anki/lib/backup_history_screen.dart', 'apps/anki/lib/core_collection_flows.dart', 'profile-backup', 'apps/anki/test/backup_policy_test.dart'),
    'batch': ('apps/anki/lib/card_browser_screen.dart', 'apps/anki/lib/collection_card_browser_controller.dart', 'collection', 'apps/anki/test/collection_card_browser_controller_test.dart'),
    'editor': ('apps/anki/lib/note_editor_screen.dart', 'apps/anki/lib/collection_card_browser_controller.dart', 'collection', 'apps/anki/test/note_editor_screen_test.dart'),
    'preview': ('apps/anki/lib/card_browser_preview_screen.dart', 'apps/anki/lib/card_browser_preview.dart', 'session', 'apps/anki/test/card_browser_preview_screen_test.dart'),
    'browser': ('apps/anki/lib/card_browser_screen.dart', 'apps/anki/lib/collection_card_browser_controller.dart', 'collection+preferences', 'apps/anki/test/card_browser_screen_test.dart'),
    'template': ('apps/anki/lib/card_template_editor_screen.dart', 'apps/anki/lib/collection_card_browser_controller.dart', 'collection', 'apps/anki/test/card_template_editor_screen_test.dart'),
    'masks': ('apps/anki/lib/occlusion_editor.dart', 'apps/anki/lib/collection_card_browser_controller.dart', 'collection+media', 'apps/anki/test/occlusion_editor_test.dart'),
    'system': ('apps/anki/lib/app_router.dart', 'apps/anki/lib/android_home_widgets.dart', 'host-integration', 'apps/anki/test/android_home_widgets_test.dart'),
    'reminders': ('apps/anki/lib/review_reminders_screen.dart', 'apps/anki/lib/review_reminder_service.dart', 'profile+host', 'apps/anki/test/review_reminder_service_test.dart'),
    'sync': ('apps/anki/lib/deck_picker_screen.dart', 'apps/anki/lib/core_collection_flows.dart', 'native-keychain/web-session', 'apps/anki/test/self_hosted_sync_test.dart'),
    'catalog': ('apps/anki/lib/shared_decks.dart', 'apps/anki/lib/import_file.dart', 'none', 'apps/anki/test/shared_decks_handoff_test.dart'),
    'files': ('apps/anki/lib/deck_picker_screen.dart', 'apps/anki/lib/import_file.dart', 'collection+media', 'apps/anki/test/import_file_test.dart'),
    'stats': ('apps/anki/lib/statistics_screen.dart', 'apps/anki/lib/statistics_media_repository.dart', 'collection', 'apps/anki/test/statistics_screen_test.dart'),
    'media': ('apps/anki/lib/media_check_screen.dart', 'apps/anki/lib/statistics_media_repository.dart', 'collection+media', 'apps/anki/test/media_check_screen_test.dart'),
    'empty': ('apps/anki/lib/empty_cards_screen.dart', 'apps/anki/lib/deck_picker_repository.dart', 'collection', 'apps/anki/test/empty_cards_screen_test.dart'),
    'options': ('apps/anki/lib/deck_options_editor.dart', 'apps/anki/lib/deck_picker_repository.dart', 'collection-config', 'apps/anki/test/deck_options_editor_test.dart'),
    'decks': ('apps/anki/lib/deck_picker_screen.dart', 'apps/anki/lib/deck_picker_repository.dart', 'collection', 'apps/anki/test/deck_picker_screen_test.dart'),
    'recovery': ('apps/anki/lib/startup_shell.dart', 'apps/anki/lib/collection_runtime.dart', 'collection', 'apps/anki/test/collection_runtime_test.dart'),
}

def finding(item):
    """Reviewed at 78b0c2df. Do not infer implementation from a file name."""
    key = item['identifier'].split('/')[-1]
    name = key.removesuffix('_command_key').upper()
    if item['kind'] == 'command' and 'PreviewerAction' in item['source']:
        route = {'NEXT': 'next', 'BACK': 'previous', 'MARK': 'mark', 'EDIT': 'edit'}.get(name)
        if route:
            return 'preview', 'wired', f'previewLabels -> _action({route}) when available.'
        if name == 'REPLAY_AUDIO':
            return 'preview', 'partial', 'previewLabels -> _replayFirst plays the first track.'
        if name == 'TOGGLE_BACKSIDE_ONLY':
            return 'preview', 'unreachable-from-settings', '_toggleBackSideOnly has a screen control but no previewLabels entry.'
        if name.startswith('TOGGLE_FLAG_') or name == 'UNSET_FLAG':
            return 'preview', 'partial', 'The flag shortcut opens a picker instead of binding each value directly.'
        return 'preview', 'unverified', 'Inspect previewLabels and _action.'
    if 'WhiteboardAction' in item['source']:
        return 'ink', 'partial', 'ReviewerWhiteboard has its own stroke history, separate from collection undo.'
    if item['kind'] == 'command' or key.endswith('_command_key'):
        if name in 'SHOW_ANSWER ANSWER_AGAIN ANSWER_HARD ANSWER_GOOD ANSWER_EASY UNDO REDO MARK PLAY_MEDIA BURY_CARD SUSPEND_CARD'.split():
            return 'bindings', 'wired', 'controlLabels -> _ReviewerInputBindings._executeCommand. Device controlsKey stores overrides.'
        if name in 'SUSPEND_NOTE CARD_INFO PREVIOUS_CARD_INFO TOGGLE_AUTO_ADVANCE REPLAY_VOICE'.split():
            return 'bindings', 'unreachable-from-settings', 'Handled by _executeCommand but absent from controlLabels.'
        if name in 'TOGGLE_WHITEBOARD TOGGLE_ERASER CLEAR_WHITEBOARD CHANGE_WHITEBOARD_PEN_COLOR'.split():
            return 'ink', 'partial', 'ReviewerWhiteboard toolbar exists. No corresponding _executeCommand route.'
        if name.startswith('TOGGLE_FLAG_') or name in ('UNSET_FLAG', 'RECORD_VOICE', 'SAVE_VOICE'):
            return 'bindings', 'unreachable-from-settings', 'reviewerFlagCommandOperation or handleVoiceCommand runs before the switch. Not in controlLabels.'
        if name.startswith('FLAG_') or name in 'REMOVE_FLAG EDIT TAG PAGE_UP PAGE_DOWN BURY_NOTE SHOW_HINT SHOW_ALL_HINTS ADD_NOTE BROWSE BURY_MENU DECK_OPTIONS DELETE EXIT RESCHEDULE_NOTE RESET_PROGRESS STATISTICS SUSPEND_MENU'.split():
            return 'review', 'missing-binding', 'No corresponding _executeCommand case. Other entry points require separate checks.'
    if key.startswith(('USER_ACTION_', 'user_action_')):
        return 'bindings', 'excluded', 'Arbitrary scripts are outside the safe command set.'
    if key in ('action_grade_now', 'action_reschedule_cards'):
        return 'batch', 'platform-limited', 'previewBatch gates grade and due on Core via batchScheduling. SQLite supports replacement.'
    if key in ('action_save_whiteboard', 'action_toggle_whiteboard', 'action_toggle_stylus', 'action_toggle_eraser', 'action_clear_whiteboard', 'action_change_whiteboard_pen_color', 'action_hide_whiteboard'):
        return 'ink', 'partial', 'ReviewerWhiteboard provides in-session tools. OS file handling requires host verification.'
    if key in ('action_save_search', 'action_list_my_searches'):
        return 'browser', 'wired', 'CardBrowserScreen calls addSavedSearch and loadSavedSearches.'
    if key in ('action_copy_note', 'action_capitalize'):
        return 'editor', 'partial', 'Note editor provides draft duplication and selection case tools. Confirm selection semantics.'
    if key in ('action_find_replace', 'action_restore_trash'):
        if key == 'action_restore_trash':
            return 'media', 'wired', 'restoreMediaTrash delegates to Core or the browser trash adapter.'
        return 'batch', 'wired', 'previewBatch and replaceSelectedText support literal replacement.'
    if key in ('day_offset_preference', 'learn_cutoff_preference', 'time_limit_preference'):
        return 'study', 'partial', 'StudyPreferences.save maps rollover, ahead and limit. Verify scheduler support per profile.'
    if key in ('gestures_preference', 'gestures_corner_touch_preference', 'pref_swipe_sensitivity_key', 'double_tap_timeout_pref_key', 'center_vertically_preference', 'show_topbar_preference', 'show_audio_play_buttons_key'):
        return 'bindings', 'partial', 'ReviewerInputPreferences.preferenceKeys reads the setting. Confirm editing and range separately.'
    if key == 'action_empty_trash':
        return 'media', 'platform-limited', 'emptyMediaTrash dispatches a Core service. Local CollectionMediaTrash only supports move and restore.'
    if key in ('pref_minutes_between_automatic_backups_key', 'pref_daily_backups_to_keep_key', 'pref_weekly_backups_to_keep_key', 'pref_monthly_backups_to_keep_key'):
        return 'retention', 'platform-limited', 'StudyPreferences uses Core limits. Browser snapshots use an hours and days policy.'
    if key in ('card_zoom_preference', 'image_zoom_preference', 'answer_button_size_preference'):
        return 'display', 'partial', 'GlobalPreferencesScreen and ReviewerDisplayPreferences implement scaling. Check upstream ranges separately.'
    return None


def rows():
    with SOURCE.open(encoding='utf-8', newline='') as f:
        source_rows = list(csv.DictReader(f, delimiter='\t'))
    # Keyless preference containers are not preference keys; repeated keys are
    # represented once with all source locations retained in source/occurrence.
    prefs = {}
    for item in source_rows:
        if item['kind'] == 'preference' and item['identifier'] != '-':
            prefs.setdefault(item['identifier'], []).append(item)
    selected = [x for x in source_rows if x['kind'] in ('command', 'menu')]
    for key, occurrences in prefs.items():
        first = dict(occurrences[0])
        first['source'] = ';'.join(x['source'] for x in occurrences)
        first['occurrence'] = ';'.join(x['occurrence'] for x in occurrences)
        selected.append(first)
    for item in selected:
        audit = finding(item)
        area, classification, note = audit or (
            item['area'], 'unverified', 'Area pointer only. No exact behavior verified.')
        if not audit and area == 'official':
            classification = 'platform-limited'
            note = 'Check service access or host permissions. Official account access is excluded.'
        feature, service, persistence, test = EVIDENCE.get(
            area, ('-', '-', 'unverified', '-'))
        for path in (feature, service, test):
            if path != '-' and not (ROOT / path).is_file():
                raise ValueError(f'Missing evidence: {path}')
        yield dict(kind=item['kind'], source=item['source'], occurrence=item['occurrence'],
                       identifier=item['identifier'], area=item['area'], feature_path=feature,
                       service_path=service, persistence=persistence, test_path=test,
                       classification=classification, note=note)

def render():
    data = list(rows())
    if Counter(x['kind'] for x in data) != dict(command=128, menu=189, preference=237):
        raise ValueError('Frozen inventory counts changed')
    seen = set()
    for row in data:
        for source, pos in zip(row['source'].split(';'), row['occurrence'].split(';'), strict=True):
            locator = row['kind'], source, pos, row['identifier']
            if locator in seen:
                raise ValueError(f'Duplicate locator: {locator}')
            seen.add(locator)
    if len(seen) != 567:
        raise ValueError('Expected 250 keyed nodes in addition to commands and menus')
    import io
    out = io.StringIO(newline='')
    writer = csv.DictWriter(out, fieldnames=FIELDS, delimiter='\t', lineterminator='\n')
    writer.writeheader()
    writer.writerows(data)
    return out.getvalue(), data

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    content, data = render()
    counts = Counter(r['kind'] for r in data)
    print(f"Rows: {len(data)} (commands={counts['command']}, menus={counts['menu']}, preferences={counts['preference']})")
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_text(encoding='utf-8') != content:
            raise SystemExit('UNIT56_GAPS.tsv is stale; run python3 tool/unit56.py')
    else:
        OUTPUT.write_text(content, encoding='utf-8')

if __name__ == '__main__':
    main()
