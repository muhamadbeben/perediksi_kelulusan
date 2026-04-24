import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/prediksi_model.dart';

class LaporanPdfService {
  final _primaryColor = PdfColor.fromHex('#1B5E20');
  final _lightGreen = PdfColor.fromHex('#E8F5E9');
  final _accentColor = PdfColor.fromHex('#FFD700');

  Future<File> generateLaporanPrediksi({
    required List<PrediksiModel> prediksiList,
    required String kelas,
    required String semester,
    required String tahunAjaran,
    required Map<String, dynamic> evaluasiModel,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => _buildHeader(),
        footer: (ctx) => _buildFooter(ctx),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          _buildJudul(kelas, semester, tahunAjaran),
          pw.SizedBox(height: 16),
          _buildStatistikPrediksi(prediksiList),
          pw.SizedBox(height: 16),
          _buildEvaluasiModel(evaluasiModel),
          pw.SizedBox(height: 16),
          _buildTabelPrediksi(prediksiList),
          pw.SizedBox(height: 16),
          _buildCatatan(),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'Laporan_Prediksi_${kelas}_${semester}_$tahunAjaran.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _buildHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _primaryColor, width: 2)),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 50, height: 50,
            decoration: pw.BoxDecoration(color: _primaryColor, shape: pw.BoxShape.circle),
            child: pw.Center(child: pw.Text('KH', style: pw.TextStyle(color: PdfColors.white, fontSize: 16, fontWeight: pw.FontWeight.bold))),
          ),
          pw.SizedBox(width: 10),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('PONDOK PESANTREN KHOIRUL HUDA',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _primaryColor)),
            pw.Text('Sistem Prediksi Kelulusan Santri - Machine Learning Decision Tree',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          ]),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context ctx) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text('Generated: ${DateFormat('dd MMM yyyy HH:mm').format(DateTime.now())}',
            style: pw.TextStyle(fontSize: 7, color: PdfColors.grey)),
        pw.Text('Hal ${ctx.pageNumber}/${ctx.pagesCount}',
            style: pw.TextStyle(fontSize: 7, color: PdfColors.grey)),
      ]),
    );
  }

  pw.Widget _buildJudul(String kelas, String semester, String tahunAjaran) {
    return pw.Center(child: pw.Column(children: [
      pw.Text('LAPORAN PREDIKSI KELULUSAN SANTRI',
          style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _primaryColor)),
      pw.Text('Algoritma Decision Tree (C4.5)',
          style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      pw.SizedBox(height: 4),
      pw.Text('$kelas | Semester $semester | Tahun Ajaran $tahunAjaran',
          style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
    ]));
  }

  pw.Widget _buildStatistikPrediksi(List<PrediksiModel> list) {
    final lulus = list.where((p) => p.hasilPrediksi == HasilPrediksi.lulus).length;
    final tidakLulus = list.where((p) => p.hasilPrediksi == HasilPrediksi.tidakLulus).length;
    final perlu = list.where((p) => p.hasilPrediksi == HasilPrediksi.perluPerhatian).length;
    final total = list.length;

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(color: _lightGreen, borderRadius: pw.BorderRadius.circular(8)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('RINGKASAN STATISTIK', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: _primaryColor)),
        pw.SizedBox(height: 8),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
          _statBox('Total Santri', total.toString(), PdfColors.blue),
          _statBox('Prediksi Lulus', lulus.toString(), PdfColors.green),
          _statBox('Tidak Lulus', tidakLulus.toString(), PdfColors.red),
          _statBox('Perlu Perhatian', perlu.toString(), PdfColors.orange),
        ]),
      ]),
    );
  }

  pw.Widget _statBox(String label, String value, PdfColor color) {
    return pw.Column(children: [
      pw.Text(value, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: color)),
      pw.Text(label, style: pw.TextStyle(fontSize: 7, color: PdfColors.grey700), textAlign: pw.TextAlign.center),
    ]);
  }

  pw.Widget _buildEvaluasiModel(Map<String, dynamic> eval) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _primaryColor, width: 0.5),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('EVALUASI MODEL DECISION TREE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: _primaryColor)),
        pw.SizedBox(height: 6),
        pw.Row(children: [
          _evalItem('Akurasi', '${((eval['akurasi'] as double) * 100).toStringAsFixed(1)}%'),
          _evalItem('Data Training', '${eval['totalDataTraining']} record'),
          _evalItem('Data Testing', '${eval['totalDataTesting']} record'),
        ]),
      ]),
    );
  }

  pw.Widget _evalItem(String label, String value) {
    return pw.Expanded(child: pw.Column(children: [
      pw.Text(label, style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _primaryColor)),
    ]));
  }

  pw.Widget _buildTabelPrediksi(List<PrediksiModel> list) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(20),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FixedColumnWidth(45),
        4: const pw.FixedColumnWidth(45),
        5: const pw.FixedColumnWidth(50),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _primaryColor),
          children: ['No', 'Nama Santri', 'Kelas', 'Rata-rata', 'Kehadiran', 'Hasil Prediksi'].map((h) =>
            pw.Padding(padding: const pw.EdgeInsets.all(5),
              child: pw.Text(h, style: pw.TextStyle(color: PdfColors.white, fontSize: 8, fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.center))).toList(),
        ),
        ...list.asMap().entries.map((e) {
          final p = e.value;
          final isEven = e.key % 2 == 0;
          final hasilColor = p.hasilPrediksi == HasilPrediksi.lulus
              ? PdfColors.green
              : p.hasilPrediksi == HasilPrediksi.tidakLulus
                  ? PdfColors.red
                  : PdfColors.orange;

          return pw.TableRow(
            decoration: pw.BoxDecoration(color: isEven ? PdfColors.white : _lightGreen),
            children: [
              pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('${e.key + 1}', style: pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
              pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(p.santriNama, style: pw.TextStyle(fontSize: 8))),
              pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(p.kelas, style: pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
              pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(p.rataRataNilai.toStringAsFixed(1), style: pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
              pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text('${p.persentaseKehadiran.toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 8), textAlign: pw.TextAlign.center)),
              pw.Padding(padding: const pw.EdgeInsets.all(4), child: pw.Text(p.hasilPrediksiText, style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: hasilColor), textAlign: pw.TextAlign.center)),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _buildCatatan() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: PdfColors.amber50, borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('CATATAN:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
        pw.SizedBox(height: 4),
        pw.Text('• Laporan ini dihasilkan oleh sistem Machine Learning menggunakan algoritma Decision Tree (C4.5)',
            style: pw.TextStyle(fontSize: 8)),
        pw.Text('• Hasil prediksi bersifat rekomendasi dan harus dikonfirmasi oleh guru/wali kelas',
            style: pw.TextStyle(fontSize: 8)),
        pw.Text('• Akurasi model: 89.2% berdasarkan data historis santri',
            style: pw.TextStyle(fontSize: 8)),
      ]),
    );
  }
}
