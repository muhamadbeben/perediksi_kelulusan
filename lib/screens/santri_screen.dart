import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/santri_service.dart';
import '../models/santri_model.dart';
import '../widgets/custom_textfield.dart';

class SantriScreen extends StatefulWidget {
  const SantriScreen({super.key});

  @override
  State<SantriScreen> createState() => _SantriScreenState();
}

class _SantriScreenState extends State<SantriScreen> with SingleTickerProviderStateMixin {
  final SantriService _santriService = SantriService();
  late TabController _tabController;
  String _searchQuery = '';
  String _filterKelas = 'Semua';
  String _filterStatus = 'Semua';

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
    final role = Provider.of<AuthService>(context).currentUser?.role;
    final isAdmin = role == UserRole.admin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Santri'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _showFilterDialog,
          ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.person_add_rounded),
              onPressed: () => _showFormSantri(context),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Aktif'),
            Tab(text: 'Lulus'),
            Tab(text: 'Keluar'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSantriList('aktif', isAdmin),
                _buildSantriList('lulus', isAdmin),
                _buildSantriList('keluar', isAdmin),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Cari nama atau NIS santri...',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF1B5E20)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _searchQuery = ''))
              : null,
          filled: true,
          fillColor: Colors.grey[100],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildSantriList(String status, bool isAdmin) {
    return StreamBuilder<List<SantriModel>>(
      stream: _santriService.streamAllSantri(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Memuat data santri...');
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        var santriList = (snapshot.data ?? []).where((s) => s.status == status).toList();

        // Filter pencarian
        if (_searchQuery.isNotEmpty) {
          santriList = santriList.where((s) =>
              s.nama.toLowerCase().contains(_searchQuery) ||
              s.nis.contains(_searchQuery)).toList();
        }

        // Filter kelas
        if (_filterKelas != 'Semua') {
          santriList = santriList.where((s) => s.kelas == _filterKelas).toList();
        }

        if (santriList.isEmpty) {
          return EmptyStateWidget(
            message: 'Tidak ada santri ${status == 'aktif' ? 'aktif' : status}',
            icon: Icons.people_outline,
            actionLabel: isAdmin ? 'Tambah Santri' : null,
            onAction: isAdmin ? () => _showFormSantri(context) : null,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: santriList.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final santri = santriList[index];
            return _SantriCard(
              santri: santri,
              isAdmin: isAdmin,
              onTap: () => _showDetailSantri(context, santri),
              onEdit: isAdmin ? () => _showFormSantri(context, santri: santri) : null,
              onDelete: isAdmin ? () => _confirmHapus(context, santri) : null,
            );
          },
        );
      },
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Filter Data', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              const Text('Kelas:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['Semua', ...SantriService.daftarKelas].map((k) {
                  final selected = _filterKelas == k;
                  return FilterChip(
                    label: Text(k, style: TextStyle(fontSize: 11, color: selected ? Colors.white : Colors.black87)),
                    selected: selected,
                    onSelected: (_) {
                      setModalState(() {});
                      setState(() => _filterKelas = k);
                    },
                    selectedColor: const Color(0xFF1B5E20),
                    checkmarkColor: Colors.white,
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Terapkan Filter'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetailSantri(BuildContext context, SantriModel santri) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFF1B5E20),
                        child: Text(
                          santri.nama.isNotEmpty ? santri.nama[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(santri.nama, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text(santri.nis, style: TextStyle(color: Colors.grey[600])),
                      const SizedBox(height: 8),
                      StatusBadge(
                        label: santri.status.toUpperCase(),
                        color: santri.status == 'aktif' ? Colors.green : santri.status == 'lulus' ? Colors.blue : Colors.red,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                _detailRow(Icons.class_rounded, 'Kelas', santri.kelas),
                _detailRow(Icons.calendar_today, 'Tahun Masuk', santri.tahunMasuk),
                _detailRow(Icons.cake_rounded, 'Tanggal Lahir', DateFormat('dd MMMM yyyy', 'id').format(santri.tanggalLahir)),
                _detailRow(Icons.location_on_rounded, 'Tempat Lahir', santri.tempatLahir),
                _detailRow(Icons.home_rounded, 'Alamat', santri.alamat),
                const Divider(),
                const SizedBox(height: 12),
                const Text('Data Wali', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                _detailRow(Icons.person_rounded, 'Nama Wali', santri.namaWali),
                _detailRow(Icons.phone_rounded, 'Telepon', santri.teleponWali),
                _detailRow(Icons.email_rounded, 'Email', santri.emailWali),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF1B5E20)),
          const SizedBox(width: 10),
          SizedBox(width: 100, child: Text('$label:', style: TextStyle(color: Colors.grey[600], fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
        ],
      ),
    );
  }

  void _showFormSantri(BuildContext context, {SantriModel? santri}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _FormSantriScreen(santri: santri)));
  }

  void _confirmHapus(BuildContext context, SantriModel santri) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Santri'),
        content: Text('Apakah Anda yakin ingin menghapus data santri "${santri.nama}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _santriService.hapusSantri(santri.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Data santri ${santri.nama} berhasil dihapus'), backgroundColor: Colors.green),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _SantriCard extends StatelessWidget {
  final SantriModel santri;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _SantriCard({required this.santri, required this.isAdmin, required this.onTap, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF1B5E20).withOpacity(0.15),
                child: Text(
                  santri.nama.isNotEmpty ? santri.nama[0].toUpperCase() : '?',
                  style: const TextStyle(color: Color(0xFF1B5E20), fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(santri.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('NIS: ${santri.nis}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    Row(
                      children: [
                        Icon(Icons.class_rounded, size: 12, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(santri.kelas, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        const SizedBox(width: 12),
                        Icon(Icons.wc_rounded, size: 12, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text(santri.jenisKelamin, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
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
                )
              else
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormSantriScreen extends StatefulWidget {
  final SantriModel? santri;
  const _FormSantriScreen({this.santri});

  @override
  State<_FormSantriScreen> createState() => _FormSantriScreenState();
}

class _FormSantriScreenState extends State<_FormSantriScreen> {
  final _formKey = GlobalKey<FormState>();
  final SantriService _service = SantriService();
  bool _isLoading = false;

  final _nisController = TextEditingController();
  final _namaController = TextEditingController();
  final _tempatLahirController = TextEditingController();
  final _alamatController = TextEditingController();
  final _namaWaliController = TextEditingController();
  final _teleponWaliController = TextEditingController();
  final _emailWaliController = TextEditingController();

  String _jenisKelamin = 'Laki-laki';
  String _kelas = SantriService.daftarKelas.first;
  String _status = 'aktif';
  String _tahunMasuk = DateTime.now().year.toString();
  DateTime _tanggalLahir = DateTime(2010, 1, 1);

  @override
  void initState() {
    super.initState();
    if (widget.santri != null) {
      final s = widget.santri!;
      _nisController.text = s.nis;
      _namaController.text = s.nama;
      _tempatLahirController.text = s.tempatLahir;
      _alamatController.text = s.alamat;
      _namaWaliController.text = s.namaWali;
      _teleponWaliController.text = s.teleponWali;
      _emailWaliController.text = s.emailWali;
      _jenisKelamin = s.jenisKelamin;
      _kelas = s.kelas;
      _status = s.status;
      _tahunMasuk = s.tahunMasuk;
      _tanggalLahir = s.tanggalLahir;
    }
  }

  @override
  void dispose() {
    _nisController.dispose();
    _namaController.dispose();
    _tempatLahirController.dispose();
    _alamatController.dispose();
    _namaWaliController.dispose();
    _teleponWaliController.dispose();
    _emailWaliController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.firebaseUser?.uid ?? '';

    final santri = SantriModel(
      id: widget.santri?.id ?? '',
      nis: _nisController.text.trim(),
      nama: _namaController.text.trim(),
      jenisKelamin: _jenisKelamin,
      tempatLahir: _tempatLahirController.text.trim(),
      tanggalLahir: _tanggalLahir,
      alamat: _alamatController.text.trim(),
      namaWali: _namaWaliController.text.trim(),
      teleponWali: _teleponWaliController.text.trim(),
      emailWali: _emailWaliController.text.trim(),
      kelas: _kelas,
      tahunMasuk: _tahunMasuk,
      status: _status,
      userId: widget.santri?.userId ?? userId,
      waliUserId: widget.santri?.waliUserId ?? '',
      createdAt: widget.santri?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      if (widget.santri == null) {
        await _service.tambahSantri(santri);
      } else {
        await _service.updateSantri(santri);
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Data santri berhasil ${widget.santri == null ? 'ditambahkan' : 'diperbarui'}'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.santri == null ? 'Tambah Santri' : 'Edit Santri')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _sectionTitle('Data Pribadi'),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'NIS (Nomor Induk Santri)',
              controller: _nisController,
              prefixIcon: Icons.badge_rounded,
              validator: (v) => v?.isEmpty == true ? 'NIS tidak boleh kosong' : null,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Nama Lengkap',
              controller: _namaController,
              prefixIcon: Icons.person_rounded,
              textCapitalization: TextCapitalization.words,
              validator: (v) => v?.isEmpty == true ? 'Nama tidak boleh kosong' : null,
            ),
            const SizedBox(height: 12),
            CustomDropdownField<String>(
              label: 'Jenis Kelamin',
              value: _jenisKelamin,
              prefixIcon: Icons.wc_rounded,
              items: ['Laki-laki', 'Perempuan'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => _jenisKelamin = v!),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Tempat Lahir',
              controller: _tempatLahirController,
              prefixIcon: Icons.location_city_rounded,
              validator: (v) => v?.isEmpty == true ? 'Tempat lahir tidak boleh kosong' : null,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Tanggal Lahir',
              controller: TextEditingController(text: DateFormat('dd/MM/yyyy').format(_tanggalLahir)),
              prefixIcon: Icons.calendar_today_rounded,
              readOnly: true,
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _tanggalLahir,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (date != null) setState(() => _tanggalLahir = date);
              },
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Alamat Lengkap',
              controller: _alamatController,
              prefixIcon: Icons.home_rounded,
              maxLines: 3,
              validator: (v) => v?.isEmpty == true ? 'Alamat tidak boleh kosong' : null,
            ),
            const SizedBox(height: 20),
            _sectionTitle('Data Akademik'),
            const SizedBox(height: 12),
            CustomDropdownField<String>(
              label: 'Kelas',
              value: _kelas,
              prefixIcon: Icons.class_rounded,
              items: SantriService.daftarKelas.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => _kelas = v!),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Tahun Masuk',
              controller: TextEditingController(text: _tahunMasuk),
              prefixIcon: Icons.calendar_month_rounded,
              keyboardType: TextInputType.number,
              onChanged: (v) => _tahunMasuk = v,
            ),
            const SizedBox(height: 12),
            CustomDropdownField<String>(
              label: 'Status',
              value: _status,
              prefixIcon: Icons.info_rounded,
              items: [
                const DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                const DropdownMenuItem(value: 'lulus', child: Text('Lulus')),
                const DropdownMenuItem(value: 'keluar', child: Text('Keluar')),
              ],
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 20),
            _sectionTitle('Data Wali Santri'),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Nama Wali',
              controller: _namaWaliController,
              prefixIcon: Icons.family_restroom_rounded,
              textCapitalization: TextCapitalization.words,
              validator: (v) => v?.isEmpty == true ? 'Nama wali tidak boleh kosong' : null,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Nomor Telepon Wali',
              controller: _teleponWaliController,
              prefixIcon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
              validator: (v) => v?.isEmpty == true ? 'Nomor telepon tidak boleh kosong' : null,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              label: 'Email Wali',
              controller: _emailWaliController,
              prefixIcon: Icons.email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v?.isEmpty == true) return 'Email wali tidak boleh kosong';
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v!)) return 'Format email tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _simpan,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.santri == null ? 'SIMPAN DATA SANTRI' : 'PERBARUI DATA SANTRI',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      children: [
        Container(width: 4, height: 20, decoration: BoxDecoration(color: const Color(0xFF1B5E20), borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
      ],
    );
  }
}
