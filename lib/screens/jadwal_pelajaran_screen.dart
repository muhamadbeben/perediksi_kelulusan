import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/jadwal_pelajaran_service.dart';
import '../models/jadwal_pelajaran_model.dart';
import '../widgets/custom_textfield.dart';

class JadwalPelajaranScreen extends StatefulWidget {
  const JadwalPelajaranScreen({super.key});

  @override
  State<JadwalPelajaranScreen> createState() => _JadwalPelajaranScreenState();
}

class _JadwalPelajaranScreenState extends State<JadwalPelajaranScreen> with SingleTickerProviderStateMixin {
  final JadwalPelajaranService _service = JadwalPelajaranService();
  late TabController _tabController;
  String _selectedKelas = 'Kelas 1A';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: JadwalPelajaranModel.hariList.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = Provider.of<AuthService>(context).currentUser?.role;
    final isAdmin = role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Pelajaran'),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FormJadwalScreen())),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: DropdownButtonFormField<String>(
                  value: _selectedKelas,
                  dropdownColor: const Color(0xFF2E7D32),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.white30)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.white30)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    prefixIcon: const Icon(Icons.class_rounded, color: Colors.white70, size: 18),
                    fillColor: Colors.white.withOpacity(0.15),
                    filled: true,
                  ),
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                  items: ['Kelas 1A', 'Kelas 1B', 'Kelas 2A', 'Kelas 2B', 'Kelas 3A', 'Kelas 3B', 'Kelas 4A', 'Kelas 4B', 'Kelas 5A', 'Kelas 5B', 'Kelas 6A', 'Kelas 6B']
                      .map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                  onChanged: (v) => setState(() => _selectedKelas = v!),
                ),
              ),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                tabs: JadwalPelajaranModel.hariList.map((h) => Tab(text: h)).toList(),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: JadwalPelajaranModel.hariList.map((hari) => _buildJadwalHari(hari, isAdmin)).toList(),
      ),
    );
  }

  Widget _buildJadwalHari(String hari, bool isAdmin) {
    return StreamBuilder<List<JadwalPelajaranModel>>(
      stream: _service.streamJadwalByKelas(_selectedKelas),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const LoadingWidget();

        final jadwalList = (snapshot.data ?? []).where((j) => j.hari == hari).toList()
          ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));

        if (jadwalList.isEmpty) {
          return EmptyStateWidget(
            message: 'Tidak ada jadwal untuk\nhari $hari - $_selectedKelas',
            icon: Icons.schedule_outlined,
            actionLabel: isAdmin ? 'Tambah Jadwal' : null,
            onAction: isAdmin ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FormJadwalScreen(defaultKelas: _selectedKelas, defaultHari: hari))) : null,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: jadwalList.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final jadwal = jadwalList[index];
            return _JadwalCard(
              jadwal: jadwal,
              isAdmin: isAdmin,
              onEdit: isAdmin ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FormJadwalScreen(jadwal: jadwal))) : null,
              onDelete: isAdmin ? () => _confirmHapus(context, jadwal) : null,
            );
          },
        );
      },
    );
  }

  void _confirmHapus(BuildContext context, JadwalPelajaranModel jadwal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jadwal'),
        content: Text('Hapus jadwal ${jadwal.mataPelajaran} - ${jadwal.hari}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _service.hapusJadwal(jadwal.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _JadwalCard extends StatelessWidget {
  final JadwalPelajaranModel jadwal;
  final bool isAdmin;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _JadwalCard({required this.jadwal, required this.isAdmin, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final colors = [Colors.blue, Colors.purple, Colors.teal, Colors.orange, Colors.red, Colors.green];
    final color = colors[jadwal.mataPelajaran.length % colors.length];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 60,
              alignment: Alignment.center,
              child: Column(
                children: [
                  Text(jadwal.jamMulai, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Container(width: 20, height: 1, color: Colors.grey[400], margin: const EdgeInsets.symmetric(vertical: 2)),
                  Text(jadwal.jamSelesai, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
            ),
            Container(width: 3, height: 60, margin: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(jadwal.mataPelajaran, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person_rounded, size: 12, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(jadwal.guruNama, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(Icons.room_rounded, size: 12, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(jadwal.ruangan, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            if (isAdmin)
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') onEdit?.call();
                  if (v == 'delete') onDelete?.call();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit')])),
                  const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 18, color: Colors.red), SizedBox(width: 8), Text('Hapus', style: TextStyle(color: Colors.red))])),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _FormJadwalScreen extends StatefulWidget {
  final JadwalPelajaranModel? jadwal;
  final String? defaultKelas;
  final String? defaultHari;

  const _FormJadwalScreen({this.jadwal, this.defaultKelas, this.defaultHari});

  @override
  State<_FormJadwalScreen> createState() => _FormJadwalScreenState();
}

class _FormJadwalScreenState extends State<_FormJadwalScreen> {
  final JadwalPelajaranService _service = JadwalPelajaranService();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  String _kelas = 'Kelas 1A';
  String _mataPelajaran = JadwalPelajaranModel.mataPelajaranList.first;
  String _hari = 'Senin';
  String _ruangan = 'Kelas';
  final _guruNamaController = TextEditingController();
  TimeOfDay _jamMulai = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _jamSelesai = const TimeOfDay(hour: 8, minute: 0);
  String _semester = 'Ganjil';
  String _tahunAjaran = '2024/2025';

  @override
  void initState() {
    super.initState();
    _kelas = widget.defaultKelas ?? 'Kelas 1A';
    _hari = widget.defaultHari ?? 'Senin';
    if (widget.jadwal != null) {
      final j = widget.jadwal!;
      _kelas = j.kelas;
      _mataPelajaran = j.mataPelajaran;
      _hari = j.hari;
      _ruangan = j.ruangan;
      _guruNamaController.text = j.guruNama;
      _semester = j.semester;
      _tahunAjaran = j.tahunAjaran;
      final mulaiParts = j.jamMulai.split(':');
      _jamMulai = TimeOfDay(hour: int.parse(mulaiParts[0]), minute: int.parse(mulaiParts[1]));
      final selesaiParts = j.jamSelesai.split(':');
      _jamSelesai = TimeOfDay(hour: int.parse(selesaiParts[0]), minute: int.parse(selesaiParts[1]));
    }
  }

  @override
  void dispose() {
    _guruNamaController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final jamMulaiStr = _formatTime(_jamMulai);
    final jamSelesaiStr = _formatTime(_jamSelesai);

    // Cek konflik jadwal
    final konflik = await _service.cekKonflikJadwal(
      kelas: _kelas,
      hari: _hari,
      jamMulai: jamMulaiStr,
      jamSelesai: jamSelesaiStr,
      excludeId: widget.jadwal?.id,
    );

    if (konflik && mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jadwal bentrok dengan jadwal yang sudah ada!'), backgroundColor: Colors.red));
      return;
    }

    final authService = Provider.of<AuthService>(context, listen: false);
    final jadwal = JadwalPelajaranModel(
      id: widget.jadwal?.id ?? '',
      kelas: _kelas,
      mataPelajaran: _mataPelajaran,
      guruId: authService.currentUser?.uid ?? '',
      guruNama: _guruNamaController.text.trim(),
      hari: _hari,
      jamMulai: jamMulaiStr,
      jamSelesai: jamSelesaiStr,
      ruangan: _ruangan,
      tahunAjaran: _tahunAjaran,
      semester: _semester,
      isAktif: true,
      createdAt: widget.jadwal?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      if (widget.jadwal == null) {
        await _service.tambahJadwal(jadwal);
      } else {
        await _service.updateJadwal(jadwal);
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jadwal berhasil disimpan'), backgroundColor: Colors.green));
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
      appBar: AppBar(title: Text(widget.jadwal == null ? 'Tambah Jadwal' : 'Edit Jadwal')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            CustomDropdownField<String>(label: 'Kelas', value: _kelas, items: ['Kelas 1A', 'Kelas 1B', 'Kelas 2A', 'Kelas 2B', 'Kelas 3A', 'Kelas 3B', 'Kelas 4A', 'Kelas 4B', 'Kelas 5A', 'Kelas 5B', 'Kelas 6A', 'Kelas 6B'].map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(), onChanged: (v) => setState(() => _kelas = v!), prefixIcon: Icons.class_rounded),
            const SizedBox(height: 12),
            CustomDropdownField<String>(label: 'Mata Pelajaran', value: _mataPelajaran, items: JadwalPelajaranModel.mataPelajaranList.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(), onChanged: (v) => setState(() => _mataPelajaran = v!), prefixIcon: Icons.book_rounded),
            const SizedBox(height: 12),
            CustomTextField(label: 'Nama Guru', controller: _guruNamaController, prefixIcon: Icons.person_rounded, textCapitalization: TextCapitalization.words, validator: (v) => v?.isEmpty == true ? 'Nama guru wajib diisi' : null),
            const SizedBox(height: 12),
            CustomDropdownField<String>(label: 'Hari', value: _hari, items: JadwalPelajaranModel.hariList.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(), onChanged: (v) => setState(() => _hari = v!), prefixIcon: Icons.calendar_today_rounded),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    label: 'Jam Mulai',
                    controller: TextEditingController(text: _formatTime(_jamMulai)),
                    prefixIcon: Icons.access_time_rounded,
                    readOnly: true,
                    onTap: () async {
                      final t = await showTimePicker(context: context, initialTime: _jamMulai);
                      if (t != null) setState(() => _jamMulai = t);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomTextField(
                    label: 'Jam Selesai',
                    controller: TextEditingController(text: _formatTime(_jamSelesai)),
                    prefixIcon: Icons.access_time_filled_rounded,
                    readOnly: true,
                    onTap: () async {
                      final t = await showTimePicker(context: context, initialTime: _jamSelesai);
                      if (t != null) setState(() => _jamSelesai = t);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            CustomTextField(label: 'Ruangan', controller: TextEditingController(text: _ruangan), prefixIcon: Icons.room_rounded, onChanged: (v) => _ruangan = v),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _simpan,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('SIMPAN JADWAL', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
