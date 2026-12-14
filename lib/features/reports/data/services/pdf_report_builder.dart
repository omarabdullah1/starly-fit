import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/report_data.dart';

/// Generates an executive A4 PDF report for the PT Director / Fitness Manager.
abstract final class PdfReportBuilder {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static Future<Uint8List> build(
    DirectorReportData data, {
    bool loadGoogleFonts = true,
  }) async {
    pw.Font? regular;
    pw.Font? bold;
    if (loadGoogleFonts) {
      try {
        regular = await PdfGoogleFonts.cairoRegular();
        bold = await PdfGoogleFonts.cairoBold();
      } catch (_) {
        // Fallback to built-in Helvetica when offline or in headless tests.
      }
    }

    final theme = (regular != null && bold != null)
        ? pw.ThemeData.withFont(base: regular, bold: bold)
        : pw.ThemeData.base();

    final doc = pw.Document(theme: theme);
    final monthLabel = '${_monthNames[data.filter.month - 1]} ${data.filter.year}';
    final sections = data.filter.sections;
    final pct = data.totalTarget <= 0
        ? 0.0
        : (data.totalAchieved / data.totalTarget * 100);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (ctx) => _header(monthLabel, data),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'GYMICS · Starly Fit   |   Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (ctx) => [
          _summaryStrip(data, pct),
          pw.SizedBox(height: 16),
          if (sections.contains(ReportSection.salesAndTargets)) ...[
            _sectionTitle('1. Sales & Targets Breakdown'),
            pw.SizedBox(height: 6),
            _branchesSalesTable(data.branches),
            pw.SizedBox(height: 10),
            _coachSalesTable(data.coaches),
            pw.SizedBox(height: 16),
          ],
          if (sections.contains(ReportSection.coachesAndAttendance)) ...[
            _sectionTitle('2. Coaches, Attendance, Leaves & Breaks'),
            pw.SizedBox(height: 6),
            _attendanceTable(data.coaches),
            pw.SizedBox(height: 16),
          ],
          if (sections.contains(ReportSection.completedSessions)) ...[
            _sectionTitle('3. Completed Training Sessions'),
            pw.SizedBox(height: 6),
            _sessionsTable(data.coaches),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _header(String monthLabel, DirectorReportData data) {
    final ts =
        '${data.generatedAt.year}-${data.generatedAt.month.toString().padLeft(2, '0')}-${data.generatedAt.day.toString().padLeft(2, '0')} '
        '${data.generatedAt.hour.toString().padLeft(2, '0')}:${data.generatedAt.minute.toString().padLeft(2, '0')}';
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.amber700, width: 2),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'GYMICS · PERFORMANCE REPORT',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey900,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                '$monthLabel   |   ${data.scopeLabel}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'By: ${data.generatedBy}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
              pw.Text(
                'Generated: $ts',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _summaryStrip(DirectorReportData data, double pct) {
    pw.Widget box(String label, String value) => pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(4),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey900,
              ),
            ),
          ],
        ),
      ),
    );

    return pw.Row(
      children: [
        box('Target', '${data.totalTarget.toStringAsFixed(0)} EGP'),
        pw.SizedBox(width: 6),
        box(
          'Achieved',
          '${data.totalAchieved.toStringAsFixed(0)} EGP (${pct.toStringAsFixed(0)}%)',
        ),
        pw.SizedBox(width: 6),
        box('Cash / InstaPay', '${data.totalCash.toStringAsFixed(0)} / ${data.totalInstapay.toStringAsFixed(0)}'),
        pw.SizedBox(width: 6),
        box('Active Coaches', '${data.totalCoaches}'),
        pw.SizedBox(width: 6),
        box('Done Sessions', '${data.totalCompletedSessions}'),
      ],
    );
  }

  static pw.Widget _sectionTitle(String text) => pw.Text(
    text,
    style: pw.TextStyle(
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.grey900,
    ),
  );

  static pw.Widget _branchesSalesTable(List<BranchReportSummary> branches) {
    if (branches.isEmpty) {
      return pw.Text('No branch data for this period.', style: const pw.TextStyle(fontSize: 9));
    }
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey800),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellAlignment: pw.Alignment.centerLeft,
      headers: const ['Branch', 'Target', 'Achieved', '%', 'Cash', 'InstaPay', 'Remaining'],
      data: [
        for (final b in branches)
          [
            b.branchName,
            b.targetAmount.toStringAsFixed(0),
            b.achievedAmount.toStringAsFixed(0),
            '${b.achievementPct.toStringAsFixed(0)}%',
            '${b.cashTotal.toStringAsFixed(0)} (${b.cashCount})',
            '${b.instapayTotal.toStringAsFixed(0)} (${b.instapayCount})',
            b.remainingAmount.toStringAsFixed(0),
          ],
      ],
    );
  }

  static pw.Widget _coachSalesTable(List<CoachReportRow> coaches) {
    if (coaches.isEmpty) {
      return pw.Text('No coach data for this period.', style: const pw.TextStyle(fontSize: 9));
    }
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey700),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      headers: const ['Coach', 'Branch', 'Target', 'Achieved', '%', 'Cash', 'InstaPay'],
      data: [
        for (final c in coaches)
          [
            c.name,
            c.branchName,
            c.targetAmount.toStringAsFixed(0),
            c.achievedAmount.toStringAsFixed(0),
            '${c.achievementPct.toStringAsFixed(0)}%',
            c.cashTotal.toStringAsFixed(0),
            c.instapayTotal.toStringAsFixed(0),
          ],
      ],
    );
  }

  static pw.Widget _attendanceTable(List<CoachReportRow> coaches) {
    if (coaches.isEmpty) {
      return pw.Text('No coach attendance records.', style: const pw.TextStyle(fontSize: 9));
    }
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey800),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      headers: const ['Coach', 'Role', 'Branch', 'Status', 'Off / Leave Days', 'Breaks'],
      data: [
        for (final c in coaches)
          [
            c.name,
            c.roleLabel,
            c.branchName,
            c.active ? 'Active' : 'Pending/Off',
            '${c.offAndLeaveDays}',
            '${c.breaksCount} (${c.breakMinutes}m)',
          ],
      ],
    );
  }

  static pw.Widget _sessionsTable(List<CoachReportRow> coaches) {
    if (coaches.isEmpty) {
      return pw.Text('No completed sessions.', style: const pw.TextStyle(fontSize: 9));
    }
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey800),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      headers: const ['Coach', 'Branch', 'Completed', '1 : 1', 'Group', 'Attended Members'],
      data: [
        for (final c in coaches)
          [
            c.name,
            c.branchName,
            '${c.completedSessions}',
            '${c.oneToOneSessions}',
            '${c.groupSessions}',
            '${c.attendedSlots}',
          ],
      ],
    );
  }
}
