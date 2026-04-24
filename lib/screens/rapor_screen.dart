import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/rapor_service.dart';
import '../services/santri_service.dart';
import '../services/rapor_pdf_service.dart';
import '../models/rapor_model.dart';
import '../models/santri_model.dart';
import '../widgets/custom_textfield.dart';

class RaporScreen extends StatefulWidget {
  const RaporScreen({super.key});

  @override
  State<RaporScreen> createState() => _RaporScreenState();
}

class _RaporScreenState extends State<RaporScreen> {
  final RaporService _raporService = RaporService();
  final SantriService _santriService = SantriService();
  final RaporPdfService _pdfService = RaporPdfService();

  String _selectedKelas = SantriService.daftarKelas.first;
  String _selectedSemester = 'Ganjil';
  String _selectedTahunAjaran = '2024/2025';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final role = Provider.of<AuthService>(context).currentUser?.role;
    final isGuruOrAdmin = role == UserRole.guru || role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapor Santri'),
        actions: [
          if (isGuruOrAdmin)
            IconButton(
              icon: const Icon(Icons.add_circle_rounded),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FormGenerateRapor(defaultKelas: _selectedKelas, defaultSemester: _selectedSemester, defaultTahunAjaran: _selectedTahunAjaran))),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildRaporList(isGuruOrAdmin)),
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
                  decoration: InputDecoration(labelText: 'Kelas', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                  items: SantriService.daftarKelas.map((k) => DropdownMenuItem(value: k, child: Text(k, style: const TextStyle(fontSize: 12)))).toList(),
                  onChanged: (v) => setState(() => _selectedKelas = v!),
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
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedTahunAjaran,
                  decoration: InputDecoration(labelText: 'Tahun', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                  items: ['2024/2025', '2023/2024'].map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 12)))).toList(),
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

  Widget _buildRaporList(bool isGuruOrAdmin) {
    return StreamBuilder<List<RaporModel>>(
      stream: _raporService.streamRaporByKelas(_selectedKelas, _selectedSemester, _selectedTahunAjaran),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const LoadingWidget(message: 'Memuat data rapor...');

        var list = snapshot.data ?? [];
        if (_searchQuery.isNotEmpty) {
          list = list.where((r) => r.santriNama.toLowerCase().contains(_searchQuery)).toList();
        }

        if (list.isEmpty) {
          return EmptyStateWidget(
            message: 'Belum ada rapor untuk\n$_selectedKelas - Semester $_selectedSemester',
            icon: Icons.assignment_outlined,
            actionLabel: isGuruOrAdmin ? 'Generate Rapor' : null,
            onAction: isGuruOrAdmin ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FormGenerateRapor(defaultKelas: _selectedKelas, defaultSemester: _selectedSemester, defaultTahunAjaran: _selectedTahunAjaran))) : null,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final rapor = list[index];
            return _RaporCard(
              rapor: rapor,
              isGuruOrAdmin: isGuruOrAdmin,
              onDownloadPdf: () => _downloadPdf(rapor),
              onTandatangani: isGuruOrAdmin && !rapor.sudahDitandatangani ? () => _tandatangani(rapor) : null,
            );
          },
        );
      },
    );
  }

  Future<void> _downloadPdf(RaporModel rapor) async {
    try {
      final santri = await _santriService.getSantriById(rapor.santriId);
      if (santri == null) return;
      await _pdfService.generateRaporPdf(rapor: rapor, santri: santri);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF rapor berhasil dibuat'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal generate PDF: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _tandatangani(RaporModel rapor) async {
    await _raporService.tandatanganiRapor(rapor.id);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rapor berhasil ditandatangani'), backgroundColor: Colors.green));
  }
}

class _RaporCard extends StatelessWidget {
  final RaporModel rapor;
  final bool isGuruOrAdmin;
  final VoidCallback onDownloadPdf;
  final VoidCallback? onTandatangani;

  const _RaporCard({required this.rapor, required this.isGuruOrAdmin, required this.onDownloadPdf, this.onTandatangani});

  @override
  Widget build(BuildContext context) {
    final predikatColor = rapor.rataRata >= 80 ? Colors.green : rapor.rataRata >= 70 ? Colors.orange : Colors.red;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: predikatColor.withOpacity(0.15),
                  child: Text(rapor.rataRata >= 90 ? 'A' : rapor.rataRata >= 80 ? 'B' : rapor.rataRata >= 70 ? 'C' : 'D',
                      style: TextStyle(fontWeight: FontWeight.bold, color: predikatColor)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rapor.santriNama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('NIS: ${rapor.nis} | Peringkat: ${rapor.peringkat}/${rapor.totalSiswa}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(rapor.rataRata.toStringAsFixed(2), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: predikatColor)),
                    StatusBadge(
                      label: rapor.sudahDitandatangani ? '✓ Ditandatangani' : 'Belum TTD',
                      color: rapor.sudahDitandatangani ? Colors.green : Colors.grey,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDownloadPdf,
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                    label: const Text('Download PDF', style: TextStyle(fontSize: 12)),
                  ),
                ),
                if (onTandatangani != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onTandatangani,
                      icon: const Icon(Icons.draw_rounded, size: 16),
                      label: const Text('Tandatangani', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormGenerateRapor extends StatefulWidget {
  final String defaultKelas;
  final String defaultSemester;
  final String defaultTahunAjaran;

  const _FormGenerateRapor({required this.defaultKelas, required this.defaultSemester, required this.defaultTahunAjaran});

  @override
  State<_FormGenerateRapor> createState() => _FormGenerateRaporState();
}

class _FormGenerateRaporState extends State<_FormGenerateRapor> {
  final RaporService _raporService = RaporService();
  final SantriService _santriService = SantriService();
  bool _isLoading = false;
  SantriModel? _selectedSantri;
  final _peringkatController = TextEditingController();
  final _totalController = TextEditingController();
  final _keteranganController = TextEditingController();

  @override
  void dispose() {
    _peringkatController.dispose();
    _totalController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_selectedSantri == null) return;
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      await _raporService.generateRapor(
        santriId: _selectedSantri!.id,
        santriNama: _selectedSantri!.nama,
        nis: _selectedSantri!.nis,
        kelas: widget.defaultKelas,
        semester: widget.defaultSemester,
        tahunAjaran: widget.defaultTahunAjaran,
        waliKelasId: auth.currentUser?.uid ?? '',
        waliKelasNama: auth.currentUser?.nama ?? '',
        peringkat: int.tryParse(_peringkatController.text) ?? 1,
        totalSiswa: int.tryParse(_totalController.text) ?? 30,
        keterangan: _keteranganController.text,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rapor berhasil digenerate'), backgroundColor: Colors.green));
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
      appBar: AppBar(title: const Text('Generate Rapor')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          StreamBuilder<List<SantriModel>>(
            stream: _santriService.streamSantriByKelas(widget.defaultKelas),
            builder: (context, snapshot) {
              final santriList = snapshot.data ?? [];
              return CustomDropdownField<SantriModel>(
                label: 'Pilih Santri',
                value: _selectedSantri,
                items: santriList.map((s) => DropdownMenuItem(value: s, child: Text(s.nama))).toList(),
                onChanged: (v) => setState(() => _selectedSantri = v),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: CustomTextField(label: 'Peringkat', controller: _peringkatController, keyboardType: TextInputType.number, prefixIcon: Icons.leaderboard_rounded)),
              const SizedBox(width: 12),
              Expanded(child: CustomTextField(label: 'Total Siswa', controller: _totalController, keyboardType: TextInputType.number, prefixIcon: Icons.group_rounded)),
            ],
          ),
          const SizedBox(height: 12),
          CustomTextField(label: 'Keterangan Wali Kelas', controller: _keteranganController, maxLines: 3, prefixIcon: Icons.comment_rounded),
          const SizedBox(height: 28),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _generate,
              child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('GENERATE RAPOR', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
