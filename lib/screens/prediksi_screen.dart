import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/prediksi_service.dart';
import '../services/santri_service.dart';
import '../services/decision_tree_service.dart';
import '../models/prediksi_model.dart';
import '../models/santri_model.dart';
import '../widgets/custom_textfield.dart';

class PrediksiScreen extends StatefulWidget {
  const PrediksiScreen({super.key});

  @override
  State<PrediksiScreen> createState() => _PrediksiScreenState();
}

class _PrediksiScreenState extends State<PrediksiScreen> with SingleTickerProviderStateMixin {
  final PrediksiService _prediksiService = PrediksiService();
  late TabController _tabController;
  String _selectedTahunAjaran = '2024/2025';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
        title: const Text('Prediksi Kelulusan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_task_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _FormPrediksiScreen())),
            tooltip: 'Prediksi Baru',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Hasil Prediksi', icon: Icon(Icons.analytics_rounded, size: 18)),
            Tab(text: 'Info Model', icon: Icon(Icons.account_tree_rounded, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHasilPrediksi(),
          _buildInfoModel(),
        ],
      ),
    );
  }

  Widget _buildHasilPrediksi() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: CustomDropdownField<String>(
            label: 'Tahun Ajaran',
            value: _selectedTahunAjaran,
            prefixIcon: Icons.calendar_month_rounded,
            items: ['2024/2025', '2023/2024', '2022/2023'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => _selectedTahunAjaran = v!),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<PrediksiModel>>(
            stream: _prediksiService.streamAllPrediksi(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Memuat data prediksi...');
              }

              final allData = snapshot.data ?? [];
              final filtered = allData.where((p) => p.tahunAjaran == _selectedTahunAjaran).toList();

              if (filtered.isEmpty) {
                return EmptyStateWidget(
                  message: 'Belum ada data prediksi\nuntuk tahun ajaran $_selectedTahunAjaran',
                  icon: Icons.analytics_outlined,
                  actionLabel: 'Jalankan Prediksi',
                  onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _FormPrediksiScreen())),
                );
              }

              return Column(
                children: [
                  _buildSummaryBar(filtered),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        return _PrediksiCard(
                          prediksi: filtered[index],
                          onTap: () => _showDetailPrediksi(context, filtered[index]),
                          onDelete: () => _confirmHapus(context, filtered[index]),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryBar(List<PrediksiModel> list) {
    final lulus = list.where((p) => p.hasilPrediksi == HasilPrediksi.lulus).length;
    final tidakLulus = list.where((p) => p.hasilPrediksi == HasilPrediksi.tidakLulus).length;
    final perlu = list.where((p) => p.hasilPrediksi == HasilPrediksi.perluPerhatian).length;
    final total = list.length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text('Total $_selectedTahunAjaran: $total Santri', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            children: [
              _summaryItem('$lulus', 'Lulus', Colors.greenAccent),
              _summaryItem('$perlu', 'Perlu\nPerhatian', Colors.amberAccent),
              _summaryItem('$tidakLulus', 'Tidak\nLulus', Colors.redAccent),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  children: [
                    if (lulus > 0) Expanded(flex: lulus, child: Container(height: 8, color: Colors.greenAccent)),
                    if (perlu > 0) Expanded(flex: perlu, child: Container(height: 8, color: Colors.amberAccent)),
                    if (tidakLulus > 0) Expanded(flex: tidakLulus, child: Container(height: 8, color: Colors.redAccent)),
                    if (total == 0) Expanded(child: Container(height: 8, color: Colors.white24)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 28, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildInfoModel() {
    final service = DecisionTreeService();
    final eval = service.evaluasiModel();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _infoCard(
          '🤖 Algoritma Decision Tree (C4.5)',
          'Model machine learning yang digunakan untuk memprediksi kelulusan santri berdasarkan berbagai faktor akademik dan non-akademik.',
          const Color(0xFF1B5E20),
        ),
        const SizedBox(height: 16),
        _metricsCard(eval),
        const SizedBox(height: 16),
        _featuresCard(),
        const SizedBox(height: 16),
        _treeStructureCard(),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _infoCard(String title, String desc, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
          const SizedBox(height: 8),
          Text(desc, style: TextStyle(color: Colors.grey[700], fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }

  Widget _metricsCard(Map<String, dynamic> eval) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('📊 Evaluasi Model', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            _metricRow('Akurasi Keseluruhan', '${((eval['akurasi'] as double) * 100).toStringAsFixed(1)}%', Colors.green),
            _metricRow('Data Training', '${eval['totalDataTraining']} record', Colors.blue),
            _metricRow('Data Testing', '${eval['totalDataTesting']} record', Colors.purple),
            const Divider(height: 20),
            const Text('Per Kelas Prediksi:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            _classMetrics('Lulus', eval['precision']['lulus'], eval['recall']['lulus'], eval['f1Score']['lulus'], Colors.green),
            _classMetrics('Perlu Perhatian', eval['precision']['perluPerhatian'], eval['recall']['perluPerhatian'], eval['f1Score']['perluPerhatian'], Colors.orange),
            _classMetrics('Tidak Lulus', eval['precision']['tidakLulus'], eval['recall']['tidakLulus'], eval['f1Score']['tidakLulus'], Colors.red),
          ],
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _classMetrics(String label, double precision, double recall, double f1, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 10, height: 10, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          Text('P: ${(precision * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          const SizedBox(width: 8),
          Text('R: ${(recall * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          const SizedBox(width: 8),
          Text('F1: ${(f1 * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _featuresCard() {
    final features = [
      {'fitur': 'Nilai Agama', 'bobot': '25%', 'icon': '🕌'},
      {'fitur': 'Rata-rata Nilai', 'bobot': '20%', 'icon': '📊'},
      {'fitur': 'Nilai Tahfidz', 'bobot': '15%', 'icon': '📖'},
      {'fitur': 'Kehadiran', 'bobot': '15%', 'icon': '📅'},
      {'fitur': 'Nilai Akhlak', 'bobot': '10%', 'icon': '⭐'},
      {'fitur': 'Pelanggaran', 'bobot': '8%', 'icon': '⚠️'},
      {'fitur': 'Kepribadian', 'bobot': '5%', 'icon': '💪'},
      {'fitur': 'Nilai Umum', 'bobot': '2%', 'icon': '📚'},
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🔧 Fitur & Bobot (Information Gain)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            ...features.map((f) {
              final bobot = double.parse((f['bobot'] as String).replaceAll('%', ''));
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(f['icon'] as String, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(f['fitur'] as String, style: const TextStyle(fontSize: 13))),
                    Text(f['bobot'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 80,
                      child: LinearProgressIndicator(
                        value: bobot / 100,
                        backgroundColor: Colors.grey[200],
                        color: const Color(0xFF1B5E20),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _treeStructureCard() {
  return Card(
    elevation: 2, // Tambahan sedikit shadow agar lebih cantik
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🌳 Struktur Pohon Keputusan', 
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity, // Agar container memenuhi lebar kartu
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100], // Warna background sedikit lebih gelap agar kontras
              borderRadius: BorderRadius.circular(10),
              // PENTING: fontFamily di sini sudah dihapus
            ),
            child: const Text(
              '📍 ROOT: Nilai Agama >= 70?\n'
              '├─ ✗ TIDAK\n'
              '│   ├─ Rata-rata >= 65?\n'
              '│   │   ├─ ✗ Kehadiran >= 75%?\n'
              '│   │   │   ├─ ✗ → TIDAK LULUS\n'
              '│   │   │   └─ ✓ → PERLU PERHATIAN\n'
              '│   │   └─ ✓ Nilai Tahfidz >= 70?\n'
              '│   │       ├─ ✗ → PERLU PERHATIAN\n'
              '│   │       └─ ✓ → tergantung pelanggaran\n'
              '└─ ✓ YA\n'
              '    └─ Rata-rata >= 75?\n'
              '        ├─ ✗ Nilai Akhlak >= 75?\n'
              '        │   └─ → LULUS / PERLU PERHATIAN\n'
              '        └─ ✓ Kehadiran >= 80%?\n'
              '            ├─ ✗ → tergantung pelanggaran\n'
              '            └─ ✓ Nilai Tahfidz >= 75?\n'
              '                ├─ ✗ → LULUS (85%)\n'
              '                └─ ✓ → LULUS (95%)',
              style: TextStyle(
                fontSize: 11, 
                fontFamily: 'monospace', // Tetap di sini agar garis pohon sejajar
                height: 1.5,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  void _showDetailPrediksi(BuildContext context, PrediksiModel prediksi) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _DetailPrediksiScreen(prediksi: prediksi)));
  }

  void _confirmHapus(BuildContext context, PrediksiModel prediksi) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Prediksi'),
        content: Text('Hapus data prediksi untuk ${prediksi.santriNama}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _prediksiService.hapusPrediksi(prediksi.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _PrediksiCard extends StatelessWidget {
  final PrediksiModel prediksi;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _PrediksiCard({required this.prediksi, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    Color hasilColor;
    IconData hasilIcon;
    switch (prediksi.hasilPrediksi) {
      case HasilPrediksi.lulus:
        hasilColor = Colors.green;
        hasilIcon = Icons.check_circle_rounded;
        break;
      case HasilPrediksi.tidakLulus:
        hasilColor = Colors.red;
        hasilIcon = Icons.cancel_rounded;
        break;
      default:
        hasilColor = Colors.orange;
        hasilIcon = Icons.warning_rounded;
    }

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: hasilColor.withOpacity(0.15),
                    child: Icon(hasilIcon, color: hasilColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(prediksi.santriNama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('${prediksi.kelas} | ${prediksi.semester} ${prediksi.tahunAjaran}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusBadge(label: prediksi.hasilPrediksiText, color: hasilColor),
                      const SizedBox(height: 4),
                      Text('${(prediksi.probabilitasLulus * 100).toStringAsFixed(0)}% probabilitas',
                          style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _miniStat(Icons.grade_rounded, 'Rata-rata', '${prediksi.rataRataNilai.toStringAsFixed(1)}', Colors.blue),
                  _miniStat(Icons.event_available_rounded, 'Kehadiran', '${prediksi.persentaseKehadiran.toStringAsFixed(0)}%', Colors.teal),
                  _miniStat(Icons.mosque_rounded, 'Agama', '${prediksi.nilaiAgama.toStringAsFixed(1)}', Colors.green),
                  _miniStat(Icons.menu_book_rounded, 'Tahfidz', '${prediksi.nilaiTahfidz.toStringAsFixed(1)}', Colors.purple),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniStat(IconData icon, String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 14, color: color),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color)),
          Text(label, style: TextStyle(fontSize: 9, color: Colors.grey[500])),
        ],
      ),
    );
  }
}

class _DetailPrediksiScreen extends StatelessWidget {
  final PrediksiModel prediksi;
  const _DetailPrediksiScreen({required this.prediksi});

  @override
  Widget build(BuildContext context) {
    Color hasilColor;
    switch (prediksi.hasilPrediksi) {
      case HasilPrediksi.lulus: hasilColor = Colors.green; break;
      case HasilPrediksi.tidakLulus: hasilColor = Colors.red; break;
      default: hasilColor = Colors.orange;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Prediksi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Hasil Prediksi Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [hasilColor.withOpacity(0.8), hasilColor], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(prediksi.santriNama, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text('${prediksi.kelas} | ${prediksi.semester}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 16),
                Text(prediksi.hasilPrediksiText, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                Text('Probabilitas: ${(prediksi.probabilitasLulus * 100).toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 8),
                Text('Akurasi Model: ${(prediksi.akurasi * 100).toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Nilai Detail
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Data Nilai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 12),
                  _nilaiRow('Rata-rata Nilai', prediksi.rataRataNilai),
                  _nilaiRow('Nilai Agama', prediksi.nilaiAgama),
                  _nilaiRow('Nilai Umum', prediksi.nilaiUmum),
                  _nilaiRow('Nilai Akhlak', prediksi.nilaiAkhlak),
                  _nilaiRow('Nilai Tahfidz', prediksi.nilaiTahfidz),
                  _nilaiRow('Nilai Kepribadian', prediksi.nilaiKepribadian),
                  const Divider(),
                  _infoRow('Kehadiran', '${prediksi.persentaseKehadiran.toStringAsFixed(1)}%'),
                  _infoRow('Pelanggaran', '${prediksi.jumlahPelanggaran} kali'),
                  _infoRow('Hafalan Quran', '${prediksi.durasiMenghafal} juz'),
                  _infoRow('Status Ekonomi', prediksi.statusEkonomi),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Alasan Prediksi
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🔍 Alasan Prediksi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  Text(prediksi.alasanPrediksi, style: TextStyle(color: Colors.grey[700], fontSize: 12, height: 1.6)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Path Decision Tree
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🌳 Jalur Decision Tree', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  ...prediksi.pathDecisionTree.map((step) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(width: 4),
                        Expanded(child: Text(step, style: const TextStyle(fontSize: 12, fontFamily: 'monospace', height: 1.4))),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Rekomendasi
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💡 Rekomendasi Perbaikan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  ...prediksi.rekomendasiPerbaikan.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(r, style: const TextStyle(fontSize: 13, height: 1.4)),
                  )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _nilaiRow(String label, double nilai) {
    final color = nilai >= 80 ? Colors.green : nilai >= 70 ? Colors.orange : Colors.red;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 13))),
          Text(nilai.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: LinearProgressIndicator(
              value: nilai / 100,
              color: color,
              backgroundColor: color.withOpacity(0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }
}

class _FormPrediksiScreen extends StatefulWidget {
  const _FormPrediksiScreen();

  @override
  State<_FormPrediksiScreen> createState() => _FormPrediksiScreenState();
}

class _FormPrediksiScreenState extends State<_FormPrediksiScreen> {
  final SantriService _santriService = SantriService();
  final PrediksiService _prediksiService = PrediksiService();
  bool _isLoading = false;

  SantriModel? _selectedSantri;
  String _semester = 'Ganjil';
  String _tahunAjaran = '2024/2025';
  String _statusEkonomi = 'cukup';
  int _jumlahPelanggaran = 0;
  int _durasiMenghafal = 0;
  double _nilaiKepribadian = 75;

  Future<void> _jalankanPrediksi() async {
    if (_selectedSantri == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih santri terlebih dahulu'), backgroundColor: Colors.orange));
      return;
    }
    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final prediksi = await _prediksiService.jalankanPrediksi(
        santri: _selectedSantri!,
        semester: _semester,
        tahunAjaran: _tahunAjaran,
        dibuatOleh: authService.currentUser?.uid ?? '',
        jumlahPelanggaran: _jumlahPelanggaran,
        statusEkonomi: _statusEkonomi,
        durasiMenghafal: _durasiMenghafal,
        nilaiKepribadian: _nilaiKepribadian,
      );

      if (mounted) {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => _DetailPrediksiScreen(prediksi: prediksi)));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prediksi Baru')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(12)),
            child: const Text('🤖 Sistem akan menganalisis data nilai santri menggunakan algoritma Decision Tree untuk memprediksi kemungkinan kelulusan.',
                style: TextStyle(fontSize: 13, color: Color(0xFF1B5E20), height: 1.5)),
          ),
          const SizedBox(height: 20),
          StreamBuilder<List<SantriModel>>(
            stream: _santriService.streamAllSantri(),
            builder: (context, snapshot) {
              final santriList = (snapshot.data ?? []).where((s) => s.status == 'aktif').toList();
              return CustomDropdownField<SantriModel>(
                label: 'Pilih Santri',
                value: _selectedSantri,
                prefixIcon: Icons.person_rounded,
                items: santriList.map((s) => DropdownMenuItem(value: s, child: Text('${s.nama} - ${s.kelas}'))).toList(),
                onChanged: (v) => setState(() => _selectedSantri = v),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomDropdownField<String>(
                  label: 'Semester',
                  value: _semester,
                  items: ['Ganjil', 'Genap'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _semester = v!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CustomDropdownField<String>(
                  label: 'Tahun Ajaran',
                  value: _tahunAjaran,
                  items: ['2024/2025', '2023/2024'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setState(() => _tahunAjaran = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Data Tambahan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1B5E20))),
          const SizedBox(height: 12),
          CustomDropdownField<String>(
            label: 'Status Ekonomi Keluarga',
            value: _statusEkonomi,
            prefixIcon: Icons.account_balance_wallet_rounded,
            items: [
              const DropdownMenuItem(value: 'baik', child: Text('Baik')),
              const DropdownMenuItem(value: 'cukup', child: Text('Cukup')),
              const DropdownMenuItem(value: 'kurang', child: Text('Kurang')),
            ],
            onChanged: (v) => setState(() => _statusEkonomi = v!),
          ),
          const SizedBox(height: 16),
          _counterField('Jumlah Pelanggaran', _jumlahPelanggaran, (v) => setState(() => _jumlahPelanggaran = v), Icons.warning_amber_rounded, Colors.red),
          const SizedBox(height: 12),
          _counterField('Hafalan Al-Quran (Juz)', _durasiMenghafal, (v) => setState(() => _durasiMenghafal = v), Icons.menu_book_rounded, Colors.green, max: 30),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Nilai Kepribadian:', style: TextStyle(fontWeight: FontWeight.w500)),
              Text(_nilaiKepribadian.toStringAsFixed(0), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1B5E20), fontSize: 16)),
            ],
          ),
          Slider(
            value: _nilaiKepribadian,
            min: 0,
            max: 100,
            divisions: 100,
            activeColor: const Color(0xFF1B5E20),
            onChanged: (v) => setState(() => _nilaiKepribadian = v),
          ),
          const SizedBox(height: 28),
          SizedBox(
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _jalankanPrediksi,
              icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.psychology_rounded),
              label: Text(_isLoading ? 'Memproses...' : 'JALANKAN PREDIKSI', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _counterField(String label, int value, Function(int) onChanged, IconData icon, Color color, {int max = 50}) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        IconButton(onPressed: value > 0 ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
        Container(
          width: 40,
          alignment: Alignment.center,
          child: Text('$value', style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
        ),
        IconButton(onPressed: value < max ? () => onChanged(value + 1) : null, icon: Icon(Icons.add_circle_outline, color: color)),
      ],
    );
  }
}
