# SPDX-License-Identifier: GPL-3.0-or-later
import csv
import unittest
from collections import Counter
from pathlib import Path
from tempfile import TemporaryDirectory

from audit_ankidroid import HEADER, OUT, ROOT, entries


class InventoryTest(unittest.TestCase):
    def test_baseline(self):
        with OUT.open(encoding='utf-8') as stream:
            reader = csv.DictReader(stream, delimiter='\t')
            self.assertEqual(reader.fieldnames, HEADER)
            rows = list(reader)
        self.assertEqual(Counter(r['kind'] for r in rows), {
            'enum-candidate': 513, 'dialog-builder': 17,
            'source': 833, 'test-source': 562, 'action-reference': 380,
            'preference': 289, 'menu': 189, 'page': 175, 'option': 14, 'menu-builder': 8,
            'command': 128, 'manifest': 101, 'background': 21, 'choice': 9, 'import-choice': 3,
        })
        self.assertTrue({'Reviewer', 'IntentHandler'} <= {r['identifier'] for r in rows if r['kind'] == 'page'})
        keys = [r['identifier'] for r in rows if r['kind'] == 'preference'
                and r['identifier'] != '-']
        self.assertEqual((len(keys), len(set(keys))), (250, 237))
        self.assertEqual(len(set((r['source'], r['kind'], r['occurrence'])
                                 for r in rows)), len(rows))
        self.assertTrue(all(None not in r and all(r.values()) for r in rows))
        areas = set()
        for line in OUT.with_name('UNIT48_AUDIT.md').read_text().splitlines():
            if not line.startswith('| ') or line.startswith(('| Area', '| ---')):
                continue
            area, ui, service, test, _ = line.strip('| ').split(' | ')
            areas.add(area)
            for folder, name, suffix in [('lib', ui, ''), ('lib', service, ''),
                                         ('test', test, '_test')]:
                if name != '-':
                    path = ROOT / 'apps/anki' / folder / (name + suffix + '.dart')
                    self.assertTrue(path.is_file(), path)
        self.assertFalse({r['area'] for r in rows} - areas)

    def test_custom_and_duplicate(self):
        with TemporaryDirectory() as folder:
            src = Path(folder)
            xml = src / 'main/res/xml/manage_space.xml'
            xml.parent.mkdir(parents=True)
            xml.write_text('<PreferenceScreen xmlns:app="urn:test"><custom app:key="A"/>'
                           '<custom app:key="A"/></PreferenceScreen>')
            rows = list(entries(src))
            self.assertEqual([r[3] for r in rows], ['-', 'A', 'A'])
            self.assertNotEqual(rows[1][2], rows[2][2])

    def test_programmatic_actions(self):
        with TemporaryDirectory() as folder:
            src = Path(folder)
            page = src / 'main/DeckPicker.kt'
            page.parent.mkdir()
            page.write_text('open class DeckPicker :\n    NavigationDrawerActivity() {\n}')
            menu = page.with_name('DeckPickerMenuContentProvider.kt')
            menu.write_text('add(DeckPickerContextMenu.DeckPickerContextMenuOption.DELETE_DECK)')
            rows = list(entries(src))
            self.assertIn(('page', 'DeckPicker'), [(r[0], r[3]) for r in rows])
            option, = [r for r in rows if r[0] == 'option']
            self.assertEqual(option[5], 'decks')
            self.assertEqual(option[-2:], ['collection', 'deck_picker_screen'])

    def test_explicit_links(self):
        with OUT.open(encoding='utf-8') as stream:
            for r in csv.DictReader(stream, delimiter='\t'):
                name = r['related_test']
                if name == 'unverified':
                    continue
                base = ROOT if name.startswith('root:') else ROOT / 'apps/anki'
                path = base / 'test' / (name.split(':')[-1] + '_test.dart')
                self.assertTrue(path.is_file(), path)

    def test_receivers_and_submenus(self):
        with TemporaryDirectory() as folder:
            src = Path(folder)
            file = src / 'main/AsyncDialogFragment.kt'
            file.parent.mkdir()
            file.write_text('object Alarm : AnkiBroadcastReceiver() {}\n'
                            'menu.addSubMenu(1)\nsubMenu.add(2)\nsubmenu\n ?.add(3)')
            rows = list(entries(src))
            self.assertEqual([r[0] for r in rows],
                             ['source', 'background', 'menu-builder', 'menu-builder', 'menu-builder'])
            self.assertNotIn('sync', [r[5] for r in rows])

    def test_nested_recovery_choices(self):
        with TemporaryDirectory() as folder:
            src = Path(folder)
            file = src / 'main/DatabaseErrorDialog.kt'
            file.parent.mkdir()
            file.write_text('options.add(makeBold(res.getString(R.string.backup_restore)))')
            self.assertEqual(list(entries(src))[-1][3], 'R.string.backup_restore')

    def test_conditional_import(self):
        with TemporaryDirectory() as folder:
            src = Path(folder)
            file = src / 'main/ImportFileSelectionFragment.kt'
            file.parent.mkdir()
            file.write_text('if (options.importTextFile) {\nImportEntry(\n'
                            ' R.string.import_csv,\n LinkAction.IMPORT_CSV_FILE,\n'
                            ' ImportFileType.CSV,\n)\n}')
            self.assertEqual(list(entries(src))[-1][3:5],
                             ['ImportFileType.CSV', 'R.string.import_csv'])

    def test_field_action(self):
        with TemporaryDirectory() as folder:
            file = Path(folder) / 'Menu.kt'
            file.write_text('enum class Action {\n    Rename(2, R.string.rename),\n}')
            self.assertEqual(list(entries(Path(folder)))[-1][3:5],
                             ['Action.Rename', 'R.string.rename'])

    def test_settings_use_feature_area(self):
        with OUT.open(encoding='utf-8') as stream:
            rows = list(csv.DictReader(stream, delimiter='\t'))
        for page, resource in [('CustomSyncServer', 'custom_sync_server'),
                               ('Notifications', 'notifications'), ('Sync', 'sync'),
                               ('BackupLimits', 'backup_limits'), ('Controls', 'controls')]:
            screen, = [r for r in rows if r['kind'] == 'page'
                       and r['identifier'] == page + 'SettingsFragment']
            root, = [r for r in rows if r['source'].endswith('/preferences_' + resource + '.xml')
                     and r['occurrence'] == '1']
            self.assertEqual(screen['area'], root['area'])

    def test_browser_search(self):
        with OUT.open(encoding='utf-8') as stream:
            rows = list(csv.DictReader(stream, delimiter='\t'))
        for page in ('AdvancedSearchFragment', 'StandardSearchFragment', 'DeckPicker'):
            record, = [r for r in rows if r['kind'] == 'page' and r['identifier'] == page]
            self.assertEqual(record['area'], 'decks' if page == 'DeckPicker' else 'browser')

    def test_collection_keys(self):
        with OUT.open(encoding='utf-8') as stream:
            rows = {r['identifier']: r for r in csv.DictReader(stream, delimiter='\t')}
        for name in ('deck_for_new_cards_key', 'paste_png_key'):
            self.assertEqual(rows['@string/' + name]['persistence'], 'upstream-collection')
        self.assertEqual(rows['@string/error_reporting_mode_key']['persistence'], 'unverified')

    def test_specific_actions(self):
        with OUT.open(encoding='utf-8') as stream:
            rows = list(csv.DictReader(stream, delimiter='\t'))
        for action, area in [('action_export_stats', 'stats'),
                             ('action_restore_to_default', 'template'),
                             ('action_restore_trash', 'media'),
                             ('action_model_browser_open', 'unmapped')]:
            matches = [r for r in rows if r['identifier'].endswith(action)]
            self.assertEqual({r['kind'] for r in matches}, {'menu', 'action-reference'})
            self.assertEqual({r['area'] for r in matches}, {area})

    def test_activity_parameter_and_official_service(self):
        with TemporaryDirectory() as folder:
            file = Path(folder) / 'Span.kt'
            file.write_text('class Span(val activity: Activity) : ClickableSpan()')
            self.assertEqual([r[0] for r in entries(Path(folder))], ['source'])
        with OUT.open(encoding='utf-8') as stream:
            accounts = [r for r in csv.DictReader(stream, delimiter='\t')
                        if r['identifier'] in ('@string/sync_account_key', 'RemoveAccountFragment') and r['kind'] in ('page','preference')]
            self.assertEqual(len(accounts), 2)
        for account in accounts:
            self.assertEqual(account['persistence'], 'none')
            self.assertEqual({account[k] for k in HEADER[6:12]}, {'excluded'})
