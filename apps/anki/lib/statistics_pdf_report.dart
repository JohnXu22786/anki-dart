/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:html/parser.dart' as html_parser;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _fontFallbackCoverage = <String, List<(int, int)>>{
  'assets/fonts/NotoSansSC.ttf': [
    (0x3000, 0x30ff),
    (0x31f0, 0x31ff),
    (0x3400, 0x4dbf),
    (0x4e00, 0x9fff),
    (0xac00, 0xd7af),
    (0xf900, 0xfaff),
    (0xff00, 0xffef),
  ],
  'assets/fonts/NotoSansArabic-Regular.ttf': [(0x0600, 0x08ff)],
  'assets/fonts/NotoSansBengali-Regular.ttf': [(0x0980, 0x09ff)],
  'assets/fonts/NotoSansDevanagari-Regular.ttf': [(0x0900, 0x097f)],
  'assets/fonts/NotoSansEthiopic-Regular.ttf': [(0x1200, 0x137f)],
  'assets/fonts/NotoSansGujarati-Regular.ttf': [(0x0a80, 0x0aff)],
  'assets/fonts/NotoSansGurmukhi-Regular.ttf': [(0x0a00, 0x0a7f)],
  'assets/fonts/NotoSansKannada-Regular.ttf': [(0x0c80, 0x0cff)],
  'assets/fonts/NotoSansKhmer-Regular.ttf': [(0x1780, 0x17ff)],
  'assets/fonts/NotoSansLao-Regular.ttf': [(0x0e80, 0x0eff)],
  'assets/fonts/NotoSansMalayalam-Regular.ttf': [(0x0d00, 0x0d7f)],
  'assets/fonts/NotoSansMyanmar-Regular.ttf': [
    (0x1000, 0x109f),
    (0xa9e0, 0xa9ff),
    (0xaa60, 0xaa7f),
  ],
  'assets/fonts/NotoSansOriya-Regular.ttf': [(0x0b00, 0x0b7f)],
  'assets/fonts/NotoSansTamil-Regular.ttf': [(0x0b80, 0x0bff)],
  'assets/fonts/NotoSansTelugu-Regular.ttf': [(0x0c00, 0x0c7f)],
  'assets/fonts/NotoSansThai-Regular.ttf': [(0x0e00, 0x0e7f)],
};

/// Converts the localized, Core-backed print report into a real PDF document.
/// Chart sections are represented by their labeled values so the report data
/// remains available in a compact, searchable format on every platform.
Future<Uint8List> statisticsPdfReportBytes(String reportHtml) async {
  final regularFont = pw.Font.ttf(
    await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
  );
  final boldFont = pw.Font.ttf(
    await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'),
  );
  final document = html_parser.parse(reportHtml);
  final reportText = document.body?.text ?? '';
  final fallbackFonts = <pw.Font>[];
  for (final entry in _fontFallbackCoverage.entries) {
    if (reportText.runes.any(
      (rune) =>
          entry.value.any((range) => rune >= range.$1 && rune <= range.$2),
    )) {
      fallbackFonts.add(pw.Font.ttf(await rootBundle.load(entry.key)));
    }
  }
  final title = document.querySelector('h1')?.text.trim() ?? 'Statistics';
  final sections = <pw.Widget>[];

  for (final section in document.querySelectorAll('section')) {
    final heading = section.querySelector('h2')?.text.trim();
    if (heading == null || heading.isEmpty) continue;
    final rows = <List<String>>[];
    for (final row in section.querySelectorAll('tr')) {
      final cells = row.children
          .map((cell) => cell.text.trim())
          .toList(growable: false);
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isEmpty) {
      for (final row in section.querySelectorAll('.bar-row')) {
        final label = row.querySelector('.bar-label')?.text.trim();
        final value = row.querySelector('.bar-value')?.text.trim();
        if (label != null && value != null) rows.add([label, value]);
      }
    }
    if (rows.isEmpty) continue;
    sections.addAll([
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 5),
        child: pw.Text(
          heading,
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
        ),
      ),
      pw.Table(
        border: pw.TableBorder(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
          horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
        columnWidths: const {
          0: pw.FlexColumnWidth(3),
          1: pw.FlexColumnWidth(1),
        },
        children: [
          for (final row in rows)
            pw.TableRow(
              children: [
                for (var index = 0; index < 2; index++)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      vertical: 3,
                      horizontal: 4,
                    ),
                    child: pw.Text(index < row.length ? row[index] : ''),
                  ),
              ],
            ),
        ],
      ),
    ]);
  }

  final pdf = pw.Document(
    compress: false,
    title: title,
    theme: pw.ThemeData.withFont(
      base: regularFont,
      bold: boldFont,
      fontFallback: fallbackFonts,
    ),
  );
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      header: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 12),
        child: pw.Text(
          title,
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
      ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('${context.pageNumber} / ${context.pagesCount}'),
      ),
      build: (_) => sections,
    ),
  );
  return Uint8List.fromList(await pdf.save());
}
