import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/checklist.dart';
import '../data/messes.dart';
import '../models/inspection.dart';
import 'local_store.dart';

/// Builds an A4 landscape PDF (one page in normal cases) that follows the warden's paper form,
/// then opens the Android share sheet (WhatsApp, Gmail, Drive...).
///
/// The PDF is in English. Text typed in Tamil (names, notes) is drawn with a
/// Tamil fallback font when the phone is online.
class PdfExport {
  PdfExport._();

  static Future<void> share(Inspection insp) async {
    final bytes = await build(insp);
    final mess = messById(insp.messId);
    final name = 'MessInspection_${mess.nameEn.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '')}_${insp.date}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: name);
  }

  static Future<pw.ThemeData> _theme() async {
    try {
      final base = await PdfGoogleFonts.notoSansRegular();
      final bold = await PdfGoogleFonts.notoSansBold();
      final tamil = await PdfGoogleFonts.notoSansTamilRegular();
      return pw.ThemeData.withFont(base: base, bold: bold, fontFallback: [tamil]);
    } catch (_) {
      // Offline: fall back to the built-in font (English only).
      return pw.ThemeData.base();
    }
  }

  static Future<Uint8List> build(Inspection insp) async {
    final theme = await _theme();
    final doc = pw.Document(theme: theme, title: 'Mess Inspection ${insp.date}');
    final mess = messById(insp.messId);

    final small = pw.TextStyle(fontSize: 7.5);
    final smallBold = pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold);
    final head = pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold);

    pw.Widget field(String label, String value) => pw.Expanded(
          child: pw.RichText(
            text: pw.TextSpan(children: [
              pw.TextSpan(text: '$label: ', style: smallBold),
              pw.TextSpan(text: value.isEmpty ? '-' : value, style: small),
            ]),
          ),
        );

    pw.Widget passFail(bool? pass) {
      final ok = pass == true;
      return pw.Container(
        width: 34,
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        alignment: pw.Alignment.center,
        decoration: pw.BoxDecoration(
          color: ok ? PdfColor.fromHex('#E3F5EA') : PdfColor.fromHex('#FCE6E5'),
          borderRadius: pw.BorderRadius.circular(3),
        ),
        child: pw.Text(
          ok ? 'PASS' : 'FAIL',
          style: pw.TextStyle(
            fontSize: 7,
            fontWeight: pw.FontWeight.bold,
            color: ok ? PdfColor.fromHex('#1E9E5A') : PdfColor.fromHex('#D64541'),
          ),
        ),
      );
    }

    pw.Widget section(ChecklistSection s) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              color: PdfColor.fromHex('#E8F0EE'),
              padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: pw.Text('${s.no}. ${s.titleEn.toUpperCase()}', style: head),
            ),
            for (final item in s.items)
              pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(4, 3, 0, 3),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.RichText(
                            text: pw.TextSpan(children: [
                              pw.TextSpan(text: '${item.no}. ${item.titleEn}: ', style: smallBold),
                              pw.TextSpan(text: item.detailEn, style: small),
                            ]),
                          ),
                          if ((insp.notes[item.no] ?? '').trim().isNotEmpty)
                            pw.Text('Note: ${insp.notes[item.no]!.trim()}',
                                maxLines: 2,
                                style: pw.TextStyle(
                                    fontSize: 7,
                                    fontStyle: pw.FontStyle.italic,
                                    color: PdfColor.fromHex('#D64541'))),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 6),
                    passFail(insp.answers[item.no]),
                  ],
                ),
              ),
            pw.SizedBox(height: 4),
          ],
        );

    final left = checklist.sublist(0, 3);
    final right = checklist.sublist(3);
    final defects = insp.defects;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(22),
        build: (context) => [
            pw.Center(
              child: pw.Text('ENGINEERING COLLEGE HOSTEL MESS INSPECTION CHECKLIST',
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Center(
              child: pw.Text('One-page comprehensive daily audit form',
                  style: const pw.TextStyle(fontSize: 8.5)),
            ),
            pw.SizedBox(height: 8),
            pw.Row(children: [
              field('Mess Name', mess.nameEn),
              field('Date & Shift', '${shortDate(insp.date)}  AM (Morning)'),
              field('Type', insp.messType == 'contractor'
                  ? 'Contractor'
                  : (insp.messType == 'college' ? 'College' : '-')),
            ]),
            pw.SizedBox(height: 3),
            pw.Row(children: [
              field('Contractor Name', insp.messType == 'contractor' ? insp.contractorName : '-'),
              field('No. Students Fed', insp.studentsFed),
              field('Audit Time', insp.auditTime),
            ]),
            pw.SizedBox(height: 3),
            pw.Row(children: [
              field('Asst. Supervisor', insp.asstSupervisor),
              field('Mess Supervisor', insp.messSupervisor),
              field('Supervisor seen', insp.supervisorSeen ? 'Yes' : 'No'),
            ]),
            pw.Divider(thickness: 0.6),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: pw.Column(children: [for (final s in left) section(s)])),
                pw.SizedBox(width: 14),
                pw.Expanded(child: pw.Column(children: [for (final s in right) section(s)])),
              ],
            ),
            pw.Text('DEFECT & CORRECTIVE ACTION SUMMARY', style: head),
            pw.SizedBox(height: 3),
            pw.TableHelper.fromTextArray(
              headerStyle: smallBold,
              cellStyle: small,
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#E8F0EE')),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              columnWidths: {
                0: const pw.FlexColumnWidth(4),
                1: const pw.FlexColumnWidth(4),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(1.3),
              },
              headers: const [
                'Defect / Non-Compliance Identified',
                'Immediate Corrective Action Taken',
                'Responsible Person',
                'Target Date',
              ],
              data: defects.isEmpty
                  ? [
                      ['None', '-', '-', '-'],
                    ]
                  : [
                      for (var i = 0; i < defects.length; i++)
                        [
                          '${i + 1}. ${defects[i].defect}',
                          defects[i].action.isEmpty ? '-' : defects[i].action,
                          defects[i].responsible.isEmpty ? '-' : defects[i].responsible,
                          defects[i].targetDate.isEmpty ? '-' : shortDate(defects[i].targetDate),
                        ],
                    ],
            ),
            pw.SizedBox(height: 8),
            pw.Row(children: [
              field('Checklist Status', '${insp.passCount} / 14 Pass'),
              field('Overall Rating',
                  insp.rating == 'satisfactory' ? 'Satisfactory' : 'Action Required'),
              field(
                'Inspector',
                '${insp.inspectorName}'
                    '${insp.submittedAt != null ? ' (submitted ${DateFormat('dd/MM/yyyy h:mm a').format(insp.submittedAt!)})' : ''}',
              ),
            ]),
            pw.SizedBox(height: 4),
            pw.Text(
              'Submitted digitally via MessCheck. The inspector confirmed this report in the app; submitted reports cannot be edited.',
              style: pw.TextStyle(fontSize: 6.5, color: PdfColor.fromHex('#66736F')),
            ),
          ],
      ),
    );

    return doc.save();
  }
}
