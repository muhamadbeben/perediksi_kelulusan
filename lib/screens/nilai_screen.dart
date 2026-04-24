import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/nilai_service.dart';
import '../services/santri_service.dart';
import '../models/nilai_model.dart';
import '../models/santri_model.dart';
import '../models/jadwal_pelajaran_model.dart';
import '../widgets/custom_textfield.dart';

class NilaiScreen extends StatefulWidget {
  const NilaiScreen({super.key});

  @override
  State<NilaiScreen> createState() => _NilaiScreenState();
}

class _NilaiScreenState extends State<NilaiScreen> {
  final NilaiService _nilaiService = NilaiService();
  final SantriService _santriService = SantriService();

  String _selectedKelas = SantriService.daftarKelas.first;
  String _selectedSemester = 'Ganjil';
  String _selectedTahunAjaran = '2024/2025';
  String _searchQuery = '';

  final List<String> _semesterList = ['Ganjil', 'Genap'];
  final List<String> _tahunAjaranList = ['2024/2025', '2023/2024', '2022/2023'];

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final role = authService.currentUser?.role;
    final isGuruOrAdmin = role == UserRole.guru || role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nilai Santri'),
        actions: [
          if (isGuruOrAdmin)
            IconButton(
              icon: const Icon(Icons.add_circle_rounded),
              onPressed: () => _showFormNilai(context),
              tooltip: 'Input Nilai',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildNilaiContent(isGuruOrAdmin, authService)),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedKelas,
                  decoration: InputDecoration(
                    labelText: 'Kelas',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: SantriService.daftarKelas.map((k) => DropdownMenuItem(value: k, child: Text(k, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) => setState(() => _selectedKelas = v!),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedSemester,
                  decoration: InputDecoration(
                    labelText: 'Semester',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: _semesterList.map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) => setState(() => _selectedSemester = v!),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedTahunAjaran,
                  decoration: InputDecoration(
                    labelText: 'Tahun Ajaran',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: _tahunAjaranList.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) => setState(() => _selectedTahunAjaran = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Cari nama santri...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNilaiContent(bool isGuruOrAdmin, AuthService authService) {
    return StreamBuilder<List<NilaiModel>>(
      stream: _nilaiService.streamNilaiByKelas(_selectedKelas, _selectedSemester, _selectedTahunAjaran),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Memuat data nilai...');
        }

        var nilaiList = snapshot.data ?? [];

        if (_searchQuery.isNotEmpty) {
          nilaiList = nilaiList.where((n) => n.santriNama.toLowerCase().contains(_searchQuery)).toList();
        }

        // Group by santri
        final Map<String, List<NilaiModel>> grouped = {};
        for (final n in nilaiList) {
          grouped[n.santriId] ??= [];
          grouped[n.santriId]!.add(n);
        }

        if (grouped.isEmpty) {
          return EmptyStateWidget(
            message: 'Belum ada data nilai untuk\n$_selectedKelas - Semester $_selectedSemester',
            icon: Icons.grade_outlined,
            actionLabel: isGuruOrAdmin ? 'Input Nilai' : null,
            onAction: isGuruOrAdmin ? () => _showFormNilai(context) : null,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: grouped.entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = grouped.entries.elementAt(index);
            final santriNilai = entry.value;
            final santriNama = santriNilai.first.santriNama;
            final rataRata = santriNilai.map((n) => n.nilaiAkhir).reduce((a, b) => a + b) / santriNilai.length;

            return _NilaiSantriCard(
              santriNama: santriNama,
              nilaiList: santriNilai,
              rataRata: rataRata,
              isGuruOrAdmin: isGuruOrAdmin,
              onEdit: isGuruOrAdmin ? (n) => _showFormNilai(context, nilai: n) : null,
              onDelete: isGuruOrAdmin ? (n) => _confirmHapus(context, n) : null,
            );
          },
        );
      },
    );
  }

  void _showFormNilai(BuildContext context, {NilaiModel? nilai}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _FormNilaiScreen(nilai: nilai, defaultKelas: _selectedKelas, defaultSemester: _selectedSemester, defaultTahunAjaran: _selectedTahunAjaran)));
  }

  void _confirmHapus(BuildContext context, NilaiModel nilai) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Nilai'),
        content: Text('Hapus nilai ${nilai.mataPelajaran} untuk ${nilai.santriNama}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _nilaiService.hapusNilai(nilai.id);
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nilai berhasil dihapus'), backgroundColor: Colors.green));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _NilaiSantriCard extends StatelessWidget {
  final String santriNama;
  final List<NilaiModel> nilaiList;
  final double rataRata;
  final bool isGuruOrAdmin;
  final Function(NilaiModel)? onEdit;
  final Function(NilaiModel)? onDelete;

  const _NilaiSantriCard({required this.santriNama, required this.nilaiList, required this.rataRata, required this.isGuruOrAdmin, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final predikat = NilaiModel.tentukanKategori(rataRata);
    final predikatColor = rataRata >= 80 ? Colors.green : rataRata >= 70 ? Colors.orange : Colors.red;

    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: predikatColor.withOpacity(0.15),
          child: Text(predikat, style: TextStyle(fontWeight: FontWeight.bold, color: predikatColor)),
        ),
        title: Text(santriNama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text('Rata-rata: ${rataRata.toStringAsFixed(1)} | ${nilaiList.length} mata pelajaran', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: predikatColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          child: Text(rataRata.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.bold, color: predikatColor, fontSize: 13)),
        ),
        children: [
          ...nilaiList.map((n) => _NilaiMapelRow(nilai: n, isGuruOrAdmin: isGuruOrAdmin, onEdit: onEdit, onDelete: onDelete)),
        ],
      ),
    );
  }
}

class _NilaiMapelRow extends StatelessWidget {
  final NilaiModel nilai;
  final bool isGuruOrAdmin;
  final Function(NilaiModel)? onEdit;
  final Function(NilaiModel)? onDelete;

  const _NilaiMapelRow({required this.nilai, required this.isGuruOrAdmin, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final color = nilai.nilaiAkhir >= 80 ? Colors.green : nilai.nilaiAkhir >= 70 ? Colors.orange : Colors.red;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nilai.mataPelajaran, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                Row(
                  children: [
                    _nilaiChip('H', nilai.nilaiHarian, Colors.blue),
                    const SizedBox(width: 4),
                    _nilaiChip('UTS', nilai.nilaiUTS, Colors.purple),
                    const SizedBox(width: 4),
                    _nilaiChip('UAS', nilai.nilaiUAS, Colors.teal),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(nilai.nilaiAkhir.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
              Text(nilai.kategoriNilai, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
          if (isGuruOrAdmin)
            PopupMenuButton<String>(
              iconSize: 18,
              onSelected: (v) {
                if (v == 'edit') onEdit?.call(nilai);
                if (v == 'delete') onDelete?.call(nilai);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16), SizedBox(width: 8), Text('Edit')])),
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.red))])),
              ],
            ),
        ],
      ),
    );
  }

  Widget _nilaiChip(String label, double value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text('$label: ${value.toStringAsFixed(0)}', style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _FormNilaiScreen extends StatefulWidget {
  final NilaiModel? nilai;
  final String defaultKelas;
  final String defaultSemester;
  final String defaultTahunAjaran;

  const _FormNilaiScreen({this.nilai, required this.defaultKelas, required this.defaultSemester, required this.defaultTahunAjaran});

  @override
  State<_FormNilaiScreen> createState() => _FormNilaiScreenState();
}

class _FormNilaiScreenState extends State<_FormNilaiScreen> {
  final _formKey = GlobalKey<FormState>();
  final NilaiService _service = NilaiService();
  final SantriService _santriService = SantriService();
  bool _isLoading = false;

  SantriModel? _selectedSantri;
  String _selectedMapel = JadwalPelajaranModel.mataPelajaranList.first;
  double _nilaiHarian = 0;
  double _nilaiUTS = 0;
  double _nilaiUAS = 0;
  double _nilaiKehadiran = 0;
  String _kelas = '';
  String _semester = '';
  String _tahunAjaran = '';

  @override
  void initState() {
    super.initState();
    _kelas = widget.defaultKelas;
    _semester = widget.defaultSemester;
    _tahunAjaran = widget.defaultTahunAjaran;
    if (widget.nilai != null) {
      final n = widget.nilai!;
      _selectedMapel = n.mataPelajaran;
      _nilaiHarian = n.nilaiHarian;
      _nilaiUTS = n.nilaiUTS;
      _nilaiUAS = n.nilaiUAS;
      _nilaiKehadiran = n.nilaiKehadiran;
    }
  }

  double get _nilaiAkhir => NilaiModel.hitungNilaiAkhir(nilaiHarian: _nilaiHarian, nilaiUTS: _nilaiUTS, nilaiUAS: _nilaiUAS);

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSantri == null && widget.nilai == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih santri terlebih dahulu'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isLoading = true);
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser;

    final santriId = widget.nilai?.santriId ?? _selectedSantri!.id;
    final santriNama = widget.nilai?.santriNama ?? _selectedSantri!.nama;

    final nilai = NilaiModel(
      id: widget.nilai?.id ?? '',
      santriId: santriId,
      santriNama: santriNama,
      mataPelajaran: _selectedMapel,
      semester: _semester,
      tahunAjaran: _tahunAjaran,
      kelas: _kelas,
      nilaiHarian: _nilaiHarian,
      nilaiUTS: _nilaiUTS,
      nilaiUAS: _nilaiUAS,
      nilaiAkhir: _nilaiAkhir,
      nilaiKehadiran: _nilaiKehadiran,
      kategoriNilai: NilaiModel.tentukanKategori(_nilaiAkhir),
      guruId: user?.uid ?? '',
      guruNama: user?.nama ?? '',
      createdAt: widget.nilai?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      if (widget.nilai == null) {
        await _service.tambahNilai(nilai);
      } else {
        await _service.updateNilai(nilai);
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nilai berhasil disimpan'), backgroundColor: Colors.green));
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
      appBar: AppBar(title: Text(widget.nilai == null ? 'Input Nilai' : 'Edit Nilai')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.nilai == null) ...[
              const Text('Pilih Santri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1B5E20))),
              const SizedBox(height: 8),
              StreamBuilder<List<SantriModel>>(
                stream: _santriService.streamSantriByKelas(_kelas),
                builder: (context, snapshot) {
                  final santriList = snapshot.data ?? [];
                  return CustomDropdownField<SantriModel>(
                    label: 'Santri',
                    value: _selectedSantri,
                    prefixIcon: Icons.person_rounded,
                    items: santriList.map((s) => DropdownMenuItem(value: s, child: Text(s.nama, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) => setState(() => _selectedSantri = v),
                    validator: (v) => v == null ? 'Pilih santri' : null,
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
            const Text('Mata Pelajaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1B5E20))),
            const SizedBox(height: 8),
            CustomDropdownField<String>(
              label: 'Mata Pelajaran',
              value: _selectedMapel,
              prefixIcon: Icons.book_rounded,
              items: JadwalPelajaranModel.mataPelajaranList.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (v) => setState(() => _selectedMapel = v!),
            ),
            const SizedBox(height: 20),
            const Text('Input Nilai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1B5E20))),
            const SizedBox(height: 12),
            _sliderNilai('Nilai Harian', _nilaiHarian, (v) => setState(() => _nilaiHarian = v), Colors.blue),
            _sliderNilai('Nilai UTS', _nilaiUTS, (v) => setState(() => _nilaiUTS = v), Colors.purple),
            _sliderNilai('Nilai UAS', _nilaiUAS, (v) => setState(() => _nilaiUAS = v), Colors.teal),
            _sliderNilai('Kehadiran (%)', _nilaiKehadiran, (v) => setState(() => _nilaiKehadiran = v), Colors.orange),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [const Color(0xFF1B5E20).withOpacity(0.1), const Color(0xFF4CAF50).withOpacity(0.1)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Nilai Akhir:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Row(
                    children: [
                      Text(_nilaiAkhir.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Color(0xFF1B5E20))),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(8)),
                        child: Text(NilaiModel.tentukanKategori(_nilaiAkhir), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('Formula: (Harian × 30%) + (UTS × 30%) + (UAS × 40%)', style: TextStyle(color: Colors.grey[600], fontSize: 11, fontStyle: FontStyle.italic)),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _simpan,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('SIMPAN NILAI', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _sliderNilai(String label, double value, Function(double) onChanged, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: Text(value.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: color,
            thumbColor: color,
            inactiveTrackColor: color.withOpacity(0.2),
          ),
          child: Slider(value: value, min: 0, max: 100, divisions: 100, onChanged: onChanged),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
