#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Reproduce the Unit 48 AnkiDroid source index without network access."""
import argparse
import hashlib
import re
import xml.etree.ElementTree as ET
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/UNIT48_INVENTORY.tsv'
HEADER = 'kind source occurrence identifier label area android ios linux macos windows web persistence related_test'.split()
# First matching rule wins. Areas point to investigation paths, never infer parity.
RULES = [
    ('action_export_stats', 'stats', 'partial'),
    ('action_model_browser_open|managenotetypes', 'unmapped', 'unknown'),
    ('/browser/search/', 'browser', 'partial'),
    ('reviewermenusettings', 'bindings', 'partial'),
    ('/previewer/cardviewer', 'preview', 'partial'),
    ('manage_space|managespace|databaseerrordialog', 'recovery', 'unknown'),
    ('deckpickermenucontentprovider|deckpickercontextmenu', 'decks', 'partial'),
    ('controlssettingsfragment|pref_controls_screen|preferences_controls|reviewer_controls|previewer_controls', 'bindings', 'partial'),
    ('nav_browser', 'browser', 'partial'),
    ('drawing_?fragment|audiorecording|audiovideo', 'editor', 'unknown'),
    ('whiteboard|eraser|stylus', 'ink', 'model'),
    ('nav_stats', 'stats', 'partial'),
    ('nav_settings', 'display', 'partial'),
    ('nav_help|support_ankidroid', 'unmapped', 'unknown'),
    ('card_?template|action_restore_default|action_restore_to_default', 'template', 'partial'),
    ('media_check_menu|action_restore_trash|action_empty_trash', 'media', 'partial'),
    ('action_change_deck|action_change_note_type|action_edit_tags|action_reset_cards_progress', 'batch', 'gap'),
    ('findandreplace|repositioncard|setduedate|forgetcards', 'batch', 'unknown'),
    ('columnselection|sortorder|flagsbottom|cardstatebottom', 'browser', 'partial'),
    ('customstudy|taglimit|tagsdialog', 'decks', 'partial'),
    ('insertfield|fieldselection|renamecardtype', 'template', 'partial'),
    ('ttsvoices|cardinfo', 'review', 'partial'),
    ('bootservice|snoozeservice', 'reminders', 'host'),
    ('find_?replace|reposition_cards', 'batch', 'model'),
    ('action_grade_now|action_export_selected|action_reschedule_cards', 'batch', 'gap'),
    ('action_capitalize|action_scroll_toolbar|action_show_toolbar', 'editor', 'gap'),
    ('card_zoom|image_zoom|answer_button_size|keep_screen_on', 'display', 'gap'),
    ('custom_?button|user_action|reviewer_controls|previewer_controls', 'bindings', 'partial'),
    ('developer_options|trigger_crash', 'diagnostics', 'unknown'),
    ('backup_?limits|automatic_backups|backups_to_keep', 'retention', 'gap'),
    ('day_offset|learn_cutoff|time_limit', 'study', 'unknown'),
    ('widget|shortcut|intenthandler|deeplink|flashcardsprovider', 'system', 'host'),
    ('reminder|notification', 'reminders', 'host'),
    ('syncworker|syncmediaworker|automatic_sync|custom_sync_certificate', 'sync', 'gap'),
    (r"(?<!a)sync|account|login", 'sync', 'server'),
    ('backup|restore', 'backup', 'partial'),
    ('shared_?deck', 'catalog', 'partial'),
    ('import|export', 'files', 'partial'),
    ('occlusion|image_?crop', 'masks', 'partial'),
    ('template|note_?type', 'template', 'partial'),
    ('note_?editor|multimedia', 'editor', 'partial'),
    ('previewer|preview_?many', 'preview', 'partial'),
    ('browser', 'browser', 'partial'),
    ('statistic|graphs', 'stats', 'partial'),
    ('media_?check|check_media', 'media', 'partial'),
    ('empty_?cards', 'empty', 'partial'),
    ('settingsfragment|switchprofiles', 'display', 'partial'),
    ('pref_language_key|appearance|accessibility|locale', 'display', 'partial'),
    ('reviewer|viewercommand|vieweraction|cardviewer|congrats', 'review', 'partial'),
    ('filtered|deckoptions|deck_options', 'options', 'partial'),
    ('deck|study_?options|navigation|bottom_nav|tags_dialog|search', 'decks', 'partial'),
]
PLATFORMS = {
    'server': ['private'] * 5 + ['snapshot'],
    'system': ['host'] + ['unknown'] * 5,
    'reminders': ['scheduled', 'conditional', 'foreground', 'conditional', 'foreground', 'foreground'],
}


# Explicitly paired test files are pointers to related checks, not equivalence.
TESTS = {
    'test/java/com/ichi2/anki/DeckPickerTest.kt': 'deck_picker_screen',
    'test/java/com/ichi2/anki/ReviewerTest.kt': 'reviewer_screen',
    'test/java/com/ichi2/anki/CardBrowserTest.kt': 'card_browser_screen',
    'test/java/com/ichi2/anki/WhiteboardDefaultForegroundColorTest.kt': 'root:whiteboard_pen_color',
}
STATE = {
    'review': 'collection', 'decks': 'collection', 'stats': 'collection',
    'template': 'collection', 'options': 'collection', 'masks': 'collection+media',
    'editor': 'collection+media', 'media': 'collection+media', 'ink': 'session-model',
    'bindings': 'device-preferences', 'display': 'device-preferences',
    'backup': 'profile-backup', 'reminders': 'profile+host', 'preview': 'session',
    'browser': 'collection+preferences', 'sync': 'native-keychain/web-session',
}


def row(kind, path, number, key, label='-'):
    text = (key + ' ' + path.replace('/preferences/', '/')).lower()
    area, status = next(((a, s) for r, a, s in RULES if re.search(r, text)),
                        ('unmapped', 'unknown'))
    if kind == 'preference' and key in ('@string/deck_for_new_cards_key', '@string/paste_png_key'):
        area, status = 'editor', 'unknown'
    elif kind == 'preference' and Path(path).stem in ('preferences_general', 'preferences_advanced', 'preference_headers') and area not in ('bindings', 'sync', 'system', 'reminders', 'retention'):
        area, status = 'unmapped', 'unknown'
    states = PLATFORMS.get(area, PLATFORMS.get(status, [status] * 6))
    if status == 'gap':
        states = ['gap'] * 6
    storage = STATE.get(area, 'unverified')
    test = 'unverified'
    if kind == 'source':
        states = ['index'] * 6
    elif kind == 'test-source':
        test = TESTS.get(path, 'unverified')
        states = ['unverified'] * 6
    elif key.endswith('action_export_stats'):
        test = 'statistics_screen'
        states = ['partial'] * 5 + ['gap']
    elif key.endswith('CREATE_SUBDECK') or key.endswith('DELETE_DECK'):
        test = 'deck_picker_screen'
        storage = 'collection'
    elif key.endswith('action_find_replace'):
        test = 'root:browser_find_replace_plan'
        storage = 'plan-only'
    elif key.endswith('action_reposition_cards'):
        test = 'root:browser_reposition_plan'
        storage = 'plan-only'
    elif area == 'ink':
        test = 'root:whiteboard_drawing_history'
    if status in ('gap', 'unknown') or kind == 'test-source' and test == 'unverified':
        storage = 'unverified'
    if kind == 'preference' and key in ('@string/deck_for_new_cards_key', '@string/paste_png_key'):
        storage = 'upstream-collection'
    if (key == '@string/sync_account_key' or key.endswith('RESTORE_FROM_ANKIWEB')
            or key in ('RemoveAccountFragment', 'LoginFragment', 'LoggedInFragment') or '/account/' in path or key.endswith('AccountActivity')
            or key.endswith('SyncFromExistingAccount')):
        area, storage, test = 'official', 'none', 'unverified'
        states = ['excluded'] * 6
    return [kind, path, str(number), key or '-', label or '-', area, *states, storage, test]


def attr(element, name):
    return next((v for k, v in element.attrib.items() if k.split('}')[-1] == name), '')


def entries(src):
    activities = {attr(node, 'name').split('.')[-1]
                  for manifest in src.glob('*/AndroidManifest.xml')
                  for node in ET.parse(manifest).iter('activity')}
    for p in sorted(src.rglob('*')):
        if not p.is_file():
            continue
        path = p.relative_to(src).as_posix()
        variant = path.split('/')[0]
        if p.suffix in ('.kt', '.java'):
            digest = hashlib.sha256(p.read_bytes()).hexdigest()
            if variant in ('test', 'androidTest', 'testFixtures', 'benchmark'):
                yield row('test-source', path, 1, p.stem, digest)
                continue
            yield row('source', path, 1, p.stem, digest)
            lines = p.read_text(encoding='utf-8').splitlines()
            enum_name = None
            for number, line in enumerate(lines, 1):
                enum = re.match(r'^( *)(?:\w+ +)*enum class (\w+)', line)
                if enum:
                    enum_name = enum[2]
                    indent = len(enum[1])
                elif enum_name and line.strip() and len(line) - len(line.lstrip()) <= indent and line.strip().startswith('}'):
                    enum_name = None
                if enum_name and p.stem not in ('ViewerCommand', 'ViewerAction', 'WhiteboardAction', 'PreviewerAction'):
                    item = re.match('^' + ' ' * (indent + 4) + r'([A-Z]\w*)\s*(?=[,;(]|$)', line)
                    if item:
                        label = re.search(r'R\.string\.\w+|TR\.\w+', line)
                        yield row('enum-candidate', path, number, enum_name + '.' + item[1],
                                  label[0] if label else line.strip())
                    if line.strip().startswith(';') or line.rstrip().endswith(';'):
                        enum_name = None
                if re.search(r'\bset(?:SingleChoice|MultiChoice)?Items\(', line):
                    yield row('dialog-builder', path, number, p.stem, line.strip())
                decl = re.search(r'^\s*(?:\w+\s+)*(?:class|object)\s+(\w+)', line)
                if decl:
                    name = decl[1]
                    header = ' '.join(lines[number-1:number+8]).split('{')[0]
                    base = re.sub(r'^\s*(?:<[^>]*>)?\s*(?:\([^()]*\))?\s*', '',
                                  header[decl.end():])
                    if (name in activities or name.endswith(('Activity', 'Fragment', 'Dialog', 'Page', 'Screen'))
                            or re.search(r'^(?:extends|:)\s*\w*(?:Activity|Fragment)\b', base)):
                        yield row('page', path, number, name)
                    if (name.endswith(("Worker", "Receiver", "Service", "Alarm")) or
                            re.search(r"^(?:extends|:)\s*\w*(?:Worker|Receiver|Service)\b", base)):
                        yield row('background', path, number, name)
                if p.stem == 'WidgetAlarm' and line.startswith('fun '):
                    yield row('background', path, number, p.stem, line.strip())
                if line.strip() == 'ImportEntry(':
                    title, _, file_type = [v.strip().rstrip(',') for v in lines[number:number+3]]
                    yield row('import-choice', path, number, file_type, title)
                choice = re.search(r'options\.add\((?:makeBold\()?(?:res\.getString\()?([.\w]+)', line)
                if choice:
                    yield row('choice', path, number, choice[1])
                for option in re.finditer(r'add\(DeckPickerContextMenu\.DeckPickerContextMenuOption\.(\w+)', line):
                    yield row('option', path, f'{number}.{option.start()+1}', option[1])
                if re.search(r'\b\w*menu\s*\??\.\s*add(?:SubMenu)?\(', line, re.I):
                    yield row('menu-builder', path, number, p.stem, line.strip())
                elif (number > 1 and re.search(r'\b\w*menu\s*$', lines[number-2], re.I)
                      and re.match(r'\s*\??\.\s*add(?:SubMenu)?\(', line)):
                    yield row('menu-builder', path, number, p.stem, line.strip())
                if p.stem in ('ViewerCommand', 'ViewerAction', 'WhiteboardAction', 'PreviewerAction'):
                    action = re.match(r'^    ([A-Z][A-Z_0-9]*)\s*(?=[,;(]|$)', line)
                    if action:
                        yield row('command', path, number, action[1])
                for item in re.finditer(r'\bR\.id\.(action_\w+|user_action_\w+)', line):
                    yield row('action-reference', path, f'{number}.{item.start()+1}', item[1])
        elif p.suffix == '.xml' and variant in ('main', 'amazon', 'play'):
            manifest = p.name == 'AndroidManifest.xml'
            menu = p.parent.name.startswith('menu')
            pref = (p.parent.name.startswith('xml') and (p.name.startswith('preference')
                    or ET.parse(p).getroot().tag.endswith('PreferenceScreen')))
            if not (manifest or menu or pref):
                continue
            for i, node in enumerate(ET.parse(p).getroot().iter(), 1):
                tag = node.tag.split('}')[-1]
                if menu and tag == 'item':
                    yield row('menu', path, i, attr(node, 'id'), attr(node, 'title'))
                elif pref:
                    yield row('preference', path, i, attr(node, 'key'), attr(node, 'title') or tag)
                elif manifest and tag in ('activity', 'activity-alias', 'service', 'receiver',
                                          'provider', 'application', 'action', 'uses-permission'):
                    yield row('manifest', path, i, attr(node, 'name'), tag)


def generate(src):
    rows = []
    for module in sorted(src.glob('*/src')):
        if module.parent.name not in ("AnkiDroid","anki-common","api","common","compat","libanki","vbpd","widgets"):
            continue
        for record in entries(module):
            record[1] = module.parent.name + '/src/' + record[1]
            rows.append(record)
    return ''.join('\t'.join(' '.join(cell.split()) for cell in cells) + '\n'
                   for cells in [HEADER, *rows])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--upstream', type=Path, required=True, help='Anki-Android repository root')
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    src = args.upstream / 'AnkiDroid/src'
    if not (src / 'main/AndroidManifest.xml').is_file():
        parser.error('missing AnkiDroid/src/main/AndroidManifest.xml')
    data = generate(args.upstream).encode()
    digest = hashlib.sha256(data).hexdigest()
    print(Counter(line.split('\t')[0] for line in data.decode().splitlines()[1:]), digest)
    if args.check:
        if OUT.read_bytes() != data:
            raise SystemExit('inventory differs from upstream or rules')
    else:
        OUT.write_bytes(data)


if __name__ == '__main__':
    main()
