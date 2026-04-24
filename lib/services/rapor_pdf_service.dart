import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/rapor_model.dart';
import '../models/santri_model.dart';

class RaporPdfService {
  Future<File> generateRaporPdf({
    required RaporModel rapor,
    required SantriModel santri,
  }) async {
    final pdf = pw.Document();

    final primaryColor = PdfColor.fromHex('#1B5E20');
    final accentColor = PdfColor.fromHex('#FFD700');
    final lightGreen = PdfColor.fromHex('#E8F5E9');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader(primaryColor, accentColor),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildJudulRapor(primaryColor),
          pw.SizedBox(height: 12),
          _buildInfoSantri(santri, rapor, lightGreen, primaryColor),
          pw.SizedBox(height: 16),
          _buildTabelNilai(rapor, primaryColor, lightGreen),
          pw.SizedBox(height: 16),
          _buildSummary(rapor, primaryColor, lightGreen),
          pw.SizedBox(height: 24),
          _buildTandaTangan(rapor, primaryColor),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'Rapor_${santri.nis}_${rapor.semester}_${rapor.tahunAjaran}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _buildHeader(PdfColor primaryColor, PdfColor accentColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: primaryColor, width: 2)),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 60,
            height: 60,
            decoration: pw.BoxDecoration(
              color: primaryColor,
              shape: pw.BoxShape.circle,
            ),
            child: pw.Center(
              child: pw.Text('KH', style: pw.TextStyle(color: PdfColors.white, fontSize: 20, fontWeight: pw.FontWeight.bold)),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('PONDOK PESANTREN KHOIRUL HUDA',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor)),
              pw.Text('Jl. Pesantren No. 1, Khoirul Huda - Indonesia',
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              pw.Text('Telp: (021) 1234-5678 | Email: khoirulhuda@pesantren.id',
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Dokumen ini digenerate secara otomatis',
              style: pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
          pw.Text('Halaman ${context.pageNumber} dari ${context.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
        ],
      ),
    );
  }

  pw.Widget _buildJudulRapor(PdfColor primaryColor) {
    return pw.Center(
      child: pw.Column(
        children: [
          pw.Text('LAPORAN HASIL BELAJAR SANTRI',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: primaryColor)),
          pw.Text('(RAPOR)',
              style: pw.TextStyle(fontSize: 12, color: primaryColor)),
        ],
      ),
    );
  }

  pw.Widget _buildInfoSantri(SantriModel santri, RaporModel rapor, PdfColor lightGreen, PdfColor primaryColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: lightGreen,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: primaryColor, width: 0.5),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _infoRow('Nama Santri', santri.nama),
                _infoRow('NIS', santri.nis),
                _infoRow('Kelas', rapor.kelas),
                _infoRow('Jenis Kelamin', santri.jenisKelamin),
              ],
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _infoRow('Semester', rapor.semester),
                _infoRow('Tahun Ajaran', rapor.tahunAjaran),
                _infoRow('Wali Kelas', rapor.waliKelasNama),
                _infoRow('Tanggal Terbit', DateFormat('dd MMMM yyyy', 'id').format(rapor.tanggalTerbit)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 100, child: pw.Text(label, style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700))),
          pw.Text(': ', style: pw.TextStyle(fontSize: 9)),
          pw.Expanded(child: pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
        ],
      ),
    );
  }

  pw.Widget _buildTabelNilai(RaporModel rapor, PdfColor primaryColor, PdfColor lightGreen) {
    final headers = ['No', 'Mata Pelajaran', 'Nilai', 'Predikat', 'Keterangan'];

    final rows = rapor.nilaiMapel.entries.toList().asMap().entries.map((entry) {
      final idx = entry.key + 1;
      final mapel = entry.value.key;
      final nilai = entry.value.value;
      final predikat = _getPredikat(nilai);
      final ket = nilai >= 70 ? 'Tuntas' : 'Belum Tuntas';

      return [idx.toString(), mapel, nilai.toStringAsFixed(1), predikat, ket];
    }).toList();

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      children: [
        // Header
        pw.TableRow(
          decoration: pw.BoxDecoration(color: primaryColor),
          children: headers.map((h) => pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(h, style: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
                textAlign: pw.TextAlign.center),
          )).toList(),
        ),
        // Data rows
        ...rows.asMap().entries.map((entry) {
          final isEven = entry.key % 2 == 0;
          return pw.TableRow(
            decoration: pw.BoxDecoration(color: isEven ? PdfColors.white : lightGreen),
            children: entry.value.asMap().entries.map((cell) => pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Text(cell.value,
                  style: pw.TextStyle(fontSize: 9),
                  textAlign: cell.key == 0 || cell.key == 2 || cell.key == 3 ? pw.TextAlign.center : pw.TextAlign.left),
            )).toList(),
          );
        }),
      ],
    );
  }

  pw.Widget _buildSummary(RaporModel rapor, PdfColor primaryColor, PdfColor lightGreen) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: lightGreen,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('Rata-rata', rapor.rataRata.toStringAsFixed(2), primaryColor),
          _summaryItem('Peringkat', '${rapor.peringkat} / ${rapor.totalSiswa}', primaryColor),
          _summaryItem('Predikat', _getPredikat(rapor.rataRata), primaryColor),
        ],
      ),
    );
  }

  pw.Widget _summaryItem(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.Text(value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: color)),
      ],
    );
  }

  pw.Widget _buildTandaTangan(RaporModel rapor, PdfColor primaryColor) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        _ttdBox('Mengetahui,\nKepala Pondok Pesantren', primaryColor),
        _ttdBox('Wali Kelas,\n${rapor.waliKelasNama}', primaryColor),
        _ttdBox('Orang Tua/Wali', primaryColor),
      ],
    );
  }

  pw.Widget _ttdBox(String label, PdfColor primaryColor) {
    return pw.Column(
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 9), textAlign: pw.TextAlign.center),
        pw.SizedBox(height: 48),
        pw.Container(width: 100, height: 1, color: primaryColor),
        pw.SizedBox(height: 4),
        pw.Text('(............................)', style: pw.TextStyle(fontSize: 9)),
      ],
    );
  }

  String _getPredikat(double nilai) {
    if (nilai >= 90) return 'A';
    if (nilai >= 80) return 'B';
    if (nilai >= 70) return 'C';
    if (nilai >= 60) return 'D';
    return 'E';
  }
}
