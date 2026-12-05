import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ui/components/breakdown_table.dart' show BreakdownRow;

/// What goes on a draft survey report. Everything is text already formatted
/// by the screen, so the paper shows exactly the figures the officer saw.
class SurveyReport {
  final String shipName, imo, surveyTitle; // "Initial draft survey"
  final DateTime when;
  final String port, voyage, chiefOfficer, surveyor; // optional, may be empty
  final String density; // as typed
  final List<(String, String)> deductibles; // name, mt
  final String resultLabel, resultValue, resultCaption;
  final List<BreakdownRow> working;
  final String appVersion;
  const SurveyReport({
    required this.shipName, this.imo = '', required this.surveyTitle, required this.when,
    this.port = '', this.voyage = '', this.chiefOfficer = '', this.surveyor = '',
    required this.density, required this.deductibles, required this.resultLabel, required this.resultValue,
    this.resultCaption = '', required this.working, required this.appVersion,
  });
}

const surveyReportNote = 'A cross-check by TrimStab. The class-approved loading computer and the ship\'s approved booklets remain the official tools.';

String _date(DateTime t) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String two(int v) => v.toString().padLeft(2, '0');
  return '${t.day} ${m[t.month - 1]} ${t.year}, ${two(t.hour)}:${two(t.minute)}';
}

/// The report as PDF bytes (A4). [fonts]: regular, semi-bold and mono TTF data;
/// when null the app's own IBM Plex fonts are loaded.
Future<Uint8List> buildSurveyPdf(SurveyReport r, {({ByteData regular, ByteData bold, ByteData mono})? fonts}) async {
  final f = fonts ??
      (
        regular: await rootBundle.load('assets/fonts/IBMPlexSans-Regular.ttf'),
        bold: await rootBundle.load('assets/fonts/IBMPlexSans-SemiBold.ttf'),
        mono: await rootBundle.load('assets/fonts/IBMPlexMono-Regular.ttf'),
      );
  final regular = pw.Font.ttf(f.regular), bold = pw.Font.ttf(f.bold), mono = pw.Font.ttf(f.mono);
  const teal = PdfColor.fromInt(0xFF00695C), ink = PdfColor.fromInt(0xFF0B1220), muted = PdfColor.fromInt(0xFF3D4A5C), rule = PdfColor.fromInt(0xFFD5DBE3), band = PdfColor.fromInt(0xFFF2F4F7);
  final base = pw.TextStyle(font: regular, fontSize: 10, color: ink);
  final small = base.copyWith(fontSize: 8.5, color: muted);
  final strong = base.copyWith(font: bold);
  final num = base.copyWith(font: mono);

  pw.Widget pair(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 2),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(width: 92, child: pw.Text(k, style: small)),
          pw.Expanded(child: pw.Text(v.isEmpty ? '-' : v, style: base)),
        ]),
      );

  pw.Widget line(BreakdownRow row) {
    if (row.heading) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(top: 7),
        padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 6),
        color: band,
        child: pw.Row(children: [pw.Text(row.label, style: strong.copyWith(fontSize: 9.5, color: teal))]),
      );
    }
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5, horizontal: 6),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.4))),
      child: pw.Row(children: [
        pw.Expanded(child: pw.Text(row.label, style: row.strong ? strong : base)),
        pw.Text(row.value, style: row.strong ? strong.copyWith(fontSize: 10.5) : num),
        pw.SizedBox(width: 34, child: pw.Padding(padding: const pw.EdgeInsets.only(left: 5), child: pw.Text(row.unit, style: small))),
      ]),
    );
  }

  pw.Widget sign(String role, String name) => pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(height: 34),
          pw.Container(height: 0.6, color: ink),
          pw.SizedBox(height: 3),
          pw.Text(role, style: strong.copyWith(fontSize: 9)),
          pw.Text(name.isEmpty ? 'Name, signature, date' : name, style: small),
        ]),
      );

  final doc = pw.Document(title: '${r.surveyTitle}, ${r.shipName}', author: 'TrimStab', creator: 'TrimStab ${r.appVersion}');
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(46, 40, 46, 40),
    header: (c) => pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 6),
      margin: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: teal, width: 1.2))),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Expanded(child: pw.Text(r.surveyTitle, style: strong.copyWith(fontSize: c.pageNumber == 1 ? 17 : 11, color: teal))),
        pw.Text(r.shipName, style: strong.copyWith(fontSize: 11)),
      ]),
    ),
    footer: (c) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Expanded(child: pw.Text(surveyReportNote, style: small.copyWith(fontSize: 7.5))),
        pw.SizedBox(width: 12),
        pw.Text('TrimStab ${r.appVersion}   Page ${c.pageNumber} of ${c.pagesCount}', style: small.copyWith(fontSize: 7.5)),
      ]),
    ),
    build: (c) => [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pair('Ship', r.shipName), pair('IMO number', r.imo), pair('Port and berth', r.port), pair('Voyage', r.voyage)])),
        pw.SizedBox(width: 18),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pair('Date and time', _date(r.when)), pair('Dock water density', r.density.isEmpty ? '' : '${r.density} t/m³'), pair('Chief Officer', r.chiefOfficer), pair('Surveyor', r.surveyor)])),
      ]),
      pw.SizedBox(height: 10),
      pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: teal, width: 1), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text(r.resultLabel, style: small), if (r.resultCaption.isNotEmpty) pw.Text(r.resultCaption, style: small.copyWith(fontSize: 8))])),
          pw.Text(r.resultValue, style: num.copyWith(fontSize: 22)),
          pw.Padding(padding: const pw.EdgeInsets.only(left: 5, bottom: 3), child: pw.Text('mt', style: base)),
        ]),
      ),
      line(const BreakdownRow.heading('Deductibles')),
      for (final (name, v) in r.deductibles) line(BreakdownRow(name, v, 'mt')),
      for (final row in r.working) line(row),
      pw.SizedBox(height: 14),
      pw.Row(children: [sign('Chief Officer', r.chiefOfficer), pw.SizedBox(width: 30), sign('Surveyor', r.surveyor), pw.SizedBox(width: 30), sign('Master', '')]),
    ],
  ));
  return doc.save();
}

/// A file name that is safe on Windows and Android.
String surveyReportFileName(SurveyReport r) {
  String safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  String two(int v) => v.toString().padLeft(2, '0');
  final t = r.when;
  return '${safe(r.shipName)}_${safe(r.surveyTitle)}_${t.year}-${two(t.month)}-${two(t.day)}_${two(t.hour)}${two(t.minute)}.pdf';
}

/// Saves the report under Documents/TrimStab/Reports (Windows) or the app's
/// own files folder (Android) and returns the file.
Future<File> saveSurveyPdf(SurveyReport r, Uint8List bytes) async {
  final docs = Platform.isAndroid ? (await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory()) : await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}${Platform.pathSeparator}TrimStab${Platform.pathSeparator}Reports');
  await dir.create(recursive: true);
  final f = File('${dir.path}${Platform.pathSeparator}${surveyReportFileName(r)}');
  await f.writeAsBytes(bytes, flush: true);
  return f;
}
