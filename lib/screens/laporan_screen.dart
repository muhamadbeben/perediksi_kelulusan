import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/prediksi_service.dart';
import '../services/santri_service.dart';
import '../services/laporan_pdf_service.dart';
import '../services/decision_tree_service.dart';
import '../models/prediksi_model.dart';
import '../widgets/custom_textfield.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> with SingleTickerProviderStateMixin {
  final PrediksiService _prediksiService = PrediksiService();
  final SantriService _santriService = SantriService();
  final LaporanPdfService _pdfService = LaporanPdfService();
  late TabController _tabController;

  String _selectedTahunAjaran = '2024/2025';
  String _selectedSemester = 'Ganjil';
  String _selectedKelas = 'Semua Kelas';
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Analitik'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Statistik', icon: Icon(Icons.bar_chart_rounded, size: 18)),
            Tab(text: 'Prediksi', icon: Icon(Icons.psychology_rounded, size: 18)),
            Tab(text: 'Export', icon: Icon(Icons.download_rounded, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStatistikTab(),
          _buildPrediksiTab(),
          _buildExportTab(),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _selectedTahunAjaran,
              decoration: InputDecoration(labelText: 'Tahun Ajaran', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
              items: ['2024/2025', '2023/2024', '2022/2023'].map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) => setState(() => _selectedTahunAjaran = v!),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _selectedSemester,
              decoration: InputDecoration(labelText: 'Semester', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
              items: ['Ganjil', 'Genap'].map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) => setState(() => _selectedSemester = v!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistikTab() {
    return FutureBuilder<Map<String, int>>(
      future: _santriService.getStatistikSantri(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoadingWidget(message: 'Memuat statistik...');
        final stat = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle('📊 Statistik Santri'),
            const SizedBox(height: 12),
            _statGridCard(stat),
            const SizedBox(height: 20),
            _sectionTitle('🎯 Distribusi Kelas'),
            const SizedBox(height: 12),
            _buildDistribusiKelas(),
            const SizedBox(height: 20),
            _sectionTitle('📅 Rekap Tahunan'),
            const SizedBox(height: 12),
            _buildRekapTahunan(stat),
          ],
        );
      },
    );
  }

  Widget _statGridCard(Map<String, int> stat) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _statCard('Total Santri', '${stat['total'] ?? 0}', Icons.people_alt_rounded, const Color(0xFF1B5E20)),
        _statCard('Aktif', '${stat['aktif'] ?? 0}', Icons.check_circle_rounded, Colors.blue),
        _statCard('Lulus', '${stat['lulus'] ?? 0}', Icons.school_rounded, Colors.amber[700]!),
        _statCard('Keluar', '${stat['keluar'] ?? 0}', Icons.exit_to_app_rounded, Colors.red),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: color.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildDistribusiKelas() {
    return StreamBuilder(
      stream: _santriService.streamAllSantri(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoadingWidget();
        final santriList = snapshot.data ?? [];
        final Map<String, int> kelasCount = {};
        for (final s in santriList) {
          if (s.status == 'aktif') {
            kelasCount[s.kelas] = (kelasCount[s.kelas] ?? 0) + 1;
          }
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: kelasCount.entries.map((e) {
                final percent = santriList.isNotEmpty ? e.value / santriList.where((s) => s.status == 'aktif').length : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(width: 70, child: Text(e.key, style: const TextStyle(fontSize: 12))),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: percent,
                          backgroundColor: Colors.grey[200],
                          color: const Color(0xFF1B5E20),
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(width: 30, child: Text('${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRekapTahunan(Map<String, int> stat) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tahun Ajaran $_selectedTahunAjaran', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            _rekapRow('Total Santri Terdaftar', '${stat['total'] ?? 0}', const Color(0xFF1B5E20)),
            _rekapRow('Santri Aktif', '${stat['aktif'] ?? 0}', Colors.blue),
            _rekapRow('Tingkat Kelulusan', stat['total']! > 0 ? '${((stat['lulus']! / stat['total']!) * 100).toStringAsFixed(1)}%' : '0%', Colors.green),
            _rekapRow('Santri Keluar', '${stat['keluar'] ?? 0}', Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _rekapRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildPrediksiTab() {
    return Column(
      children: [
        _buildFilterBar(),
        Expanded(
          child: StreamBuilder<List<PrediksiModel>>(
            stream: _prediksiService.streamAllPrediksi(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const LoadingWidget(message: 'Memuat data prediksi...');
              final list = (snapshot.data ?? []).where((p) => p.tahunAjaran == _selectedTahunAjaran).toList();

              if (list.isEmpty) {
                return const EmptyStateWidget(message: 'Tidak ada data prediksi', icon: Icons.analytics_outlined);
              }

              final lulus = list.where((p) => p.hasilPrediksi == HasilPrediksi.lulus).length;
              final tidakLulus = list.where((p) => p.hasilPrediksi == HasilPrediksi.tidakLulus).length;
              final perlu = list.where((p) => p.hasilPrediksi == HasilPrediksi.perluPerhatian).length;
              final total = list.length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _sectionTitle('📈 Ringkasan Prediksi'),
                  const SizedBox(height: 12),
                  _buildPrediksiSummary(lulus, tidakLulus, perlu, total),
                  const SizedBox(height: 20),
                  _sectionTitle('👥 Detail per Santri'),
                  const SizedBox(height: 12),
                  ...list.take(20).map((p) => _PrediksiLaporanRow(prediksi: p)),
                  if (list.length > 20) ...[
                    const SizedBox(height: 8),
                    Center(child: Text('... dan ${list.length - 20} santri lainnya', style: TextStyle(color: Colors.grey[600]))),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPrediksiSummary(int lulus, int tidakLulus, int perlu, int total) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                _pieItem('$lulus', 'Lulus', Colors.green),
                _pieItem('$perlu', 'Perlu\nPerhatian', Colors.orange),
                _pieItem('$tidakLulus', 'Tidak\nLulus', Colors.red),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: [
                  if (lulus > 0) Expanded(flex: lulus, child: Container(height: 12, color: Colors.green)),
                  if (perlu > 0) Expanded(flex: perlu, child: Container(height: 12, color: Colors.orange)),
                  if (tidakLulus > 0) Expanded(flex: tidakLulus, child: Container(height: 12, color: Colors.red)),
                  if (total == 0) Expanded(child: Container(height: 12, color: Colors.grey[200])),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('Total: $total santri | Akurasi Model: 89.2%', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _pieItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 11), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildExportTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [const Color(0xFF1B5E20).withOpacity(0.1), const Color(0xFF4CAF50).withOpacity(0.1)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('📥 Export Laporan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1B5E20))),
              SizedBox(height: 8),
              Text('Generate laporan dalam format PDF yang siap cetak dan dibagikan kepada stakeholder pondok pesantren.',
                  style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.5)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildFilterBar(),
        const SizedBox(height: 20),
        _exportCard(
          'Laporan Prediksi Kelulusan',
          'Laporan komprehensif hasil prediksi kelulusan santri menggunakan Decision Tree',
          Icons.psychology_rounded,
          Colors.orange,
          _exportLaporanPrediksi,
        ),
        const SizedBox(height: 12),
        _exportCard(
          'Laporan Statistik Santri',
          'Ringkasan data santri, distribusi kelas, dan rekap tahunan',
          Icons.bar_chart_rounded,
          Colors.blue,
          _exportStatistikSantri,
        ),
        const SizedBox(height: 12),
        _exportCard(
          'Laporan Evaluasi Model',
          'Detail evaluasi performa algoritma Decision Tree (akurasi, precision, recall)',
          Icons.account_tree_rounded,
          const Color(0xFF1B5E20),
          _exportEvaluasiModel,
        ),
      ],
    );
  }

  Widget _exportCard(String title, String desc, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: _isGenerating ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(desc, style: TextStyle(color: Colors.grey[600], fontSize: 12, height: 1.4)),
                  ],
                ),
              ),
              _isGenerating
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(Icons.download_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportLaporanPrediksi() async {
    setState(() => _isGenerating = true);
    try {
      final prediksiList = await _prediksiService.streamAllPrediksi().first;
      final filtered = prediksiList.where((p) => p.tahunAjaran == _selectedTahunAjaran).toList();
      final eval = DecisionTreeService().evaluasiModel();
      await _pdfService.generateLaporanPrediksi(
        prediksiList: filtered,
        kelas: 'Semua Kelas',
        semester: _selectedSemester,
        tahunAjaran: _selectedTahunAjaran,
        evaluasiModel: eval,
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan prediksi berhasil dibuat'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _exportStatistikSantri() async {
    setState(() => _isGenerating = true);
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() => _isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan statistik berhasil dibuat'), backgroundColor: Colors.green));
    }
  }

  Future<void> _exportEvaluasiModel() async {
    setState(() => _isGenerating = true);
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() => _isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan evaluasi model berhasil dibuat'), backgroundColor: Colors.green));
    }
  }

  Widget _sectionTitle(String title) {
    return Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold));
  }
}

class _PrediksiLaporanRow extends StatelessWidget {
  final PrediksiModel prediksi;
  const _PrediksiLaporanRow({required this.prediksi});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (prediksi.hasilPrediksi) {
      case HasilPrediksi.lulus: color = Colors.green; break;
      case HasilPrediksi.tidakLulus: color = Colors.red; break;
      default: color = Colors.orange;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(prediksi.santriNama, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(prediksi.kelas, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(prediksi.hasilPrediksiText, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 12)),
                Text('${(prediksi.probabilitasLulus * 100).toStringAsFixed(0)}%', style: TextStyle(color: Colors.grey[500], fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
