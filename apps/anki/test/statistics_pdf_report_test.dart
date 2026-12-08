/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';

import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/statistics_pdf_report.dart';
import 'package:anki_app/statistics_print_report.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphsResponse,
        GraphsResponse_Added,
        GraphsResponse_CardCounts,
        GraphsResponse_CardCounts_Counts;
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'generates valid PDF bytes with localized report and graph data',
    () async {
      final html = statisticsPrintReportHtml(
        title: 'Statistics',
        strings: AppLocalizationsEn(),
        report: GraphsResponse(
          added: GraphsResponse_Added(added: {0: 42}),
          cardCounts: GraphsResponse_CardCounts(
            excludingInactive: GraphsResponse_CardCounts_Counts(
              newCards: 7,
              mature: 9,
            ),
          ),
        ),
        preferences: GraphPreferences(cardCountsSeparateInactive: true),
        search: '',
        days: 31,
      );

      final bytes = await statisticsPdfReportBytes(html);
      final source = latin1.decode(bytes, allowInvalid: true);
      final cmaps = RegExp(r'begincmap[\s\S]*?endcmap')
          .allMatches(source)
          .map((match) => match.group(0)!)
          .join('\n');
      expect(source, startsWith('%PDF-'));
      expect(source, contains('%%EOF'));
      expect(source, contains('/Subtype/Type0'));
      // Embedded-font PDF text uses glyph IDs. Its ToUnicode map retains the
      // report's localized labels and numeric data for copy/search operations.
      expect(cmaps, contains('<0043>')); // Card counts / Cards added
      expect(cmaps, contains('<004E>')); // New cards
      expect(cmaps, contains('<0034>')); // 42
      expect(cmaps, contains('<0032>')); // 42
      expect(cmaps, contains('<0037>')); // 7
    },
  );

  test('embeds a Unicode font for localized report labels', () async {
    final bytes = await statisticsPdfReportBytes('''
      <h1>الإحصائيات</h1>
      <section><h2>بطاقات جديدة</h2><table>
        <tr><td>اليوم</td><td>٤٢</td></tr>
      </table></section>
    ''');
    final source = latin1.decode(bytes, allowInvalid: true);
    final cmaps = RegExp(r'begincmap[\s\S]*?endcmap')
        .allMatches(source)
        .map((match) => match.group(0)!)
        .join('\n');

    expect(source, startsWith('%PDF-'));
    expect(source, contains('/Subtype/Type0'));
    expect(source, contains('/FontFile2'));
    expect(cmaps, contains('<0627>'));
    expect(source, contains('%%EOF'));
  });

  test('renders CJK and Indic report labels and search values', () async {
    final bytes = await statisticsPdfReportBytes('''
      <h1>Statistics</h1>
      <section><h2>カード数</h2><table>
        <tr><td>検索</td><td>学習用</td></tr>
        <tr><td>हिंदी বাংলা தமிழ் ภาษาไทย</td><td>٧</td></tr>
      </table></section>
    ''');
    final source = latin1.decode(bytes, allowInvalid: true);
    final cmaps = RegExp(r'begincmap[\s\S]*?endcmap')
        .allMatches(source)
        .map((match) => match.group(0)!)
        .join('\n');

    expect(source, startsWith('%PDF-'));
    expect(source, contains('/Subtype/Type0'));
    expect(cmaps, contains('<30AB>')); // カ
    expect(cmaps, contains('<691C>')); // 検
    expect(cmaps, contains('<0939>')); // ह
    expect(cmaps, contains('<09AC>')); // ব
    expect(cmaps, contains('<0BA4>')); // த
    expect(cmaps, contains('<0E20>')); // ภ
    expect(bytes.length, lessThan(1024 * 1024));
    expect(source, contains('%%EOF'));
  });
}
