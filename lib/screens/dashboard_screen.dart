import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/santri_service.dart';
import '../services/prediksi_service.dart';
import '../widgets/custom_textfield.dart';
import 'santri_screen.dart';
import 'nilai_screen.dart';
import 'rapor_screen.dart';
import 'jadwal_pelajaran_screen.dart';
import 'prediksi_screen.dart';
import 'laporan_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final SantriService _santriService = SantriService();
  final PrediksiService _prediksiService = PrediksiService();

  Map<String, int> _statSantri = {};
  Map<String, int> _statPrediksi = {};
  bool _isLoading = true;
  final String _tahunAjaran = '2024/2025';

  @override
  void initState() {
    super.initState();
    _loadStatistik();
  }

  Future<void> _loadStatistik() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final role = authService.currentUser?.role;

    if (role == UserRole.admin || role == UserRole.guru) {
      final stat = await _santriService.getStatistikSantri();
      final predStat = await _prediksiService.getStatistikPrediksi(_tahunAjaran);
      if (mounted) {
        setState(() {
          _statSantri = stat;
          _statPrediksi = predStat;
          _isLoading = false;
        });
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;
    final role = user?.role ?? UserRole.santri;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(user, role),
          SliverToBoxAdapter(
            child: _isLoading
                ? const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator(color: Color(0xFF1B5E20))))
                : Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGreeting(user),
                        const SizedBox(height: 20),
                        if (role == UserRole.admin || role == UserRole.guru) ...[
                          _buildStatistikSantri(),
                          const SizedBox(height: 20),
                          _buildStatistikPrediksi(),
                          const SizedBox(height: 20),
                        ],
                        _buildMenuGrid(role),
                        const SizedBox(height: 20),
                        if (role == UserRole.admin || role == UserRole.guru)
                          _buildInfoDecisionTree(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(UserModel? user, UserRole role) {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF1B5E20),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF388E3C)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        child: Text(
                          user?.nama.isNotEmpty == true ? user!.nama[0].toUpperCase() : 'U',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.nama ?? 'Pengguna',
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(user?.roleText ?? '-',
                                  style: const TextStyle(color: Colors.white, fontSize: 11)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _showLogoutDialog,
                        icon: const Icon(Icons.logout_rounded, color: Colors.white),
                        tooltip: 'Keluar',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(UserModel? user) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) greeting = '🌅 Selamat Pagi';
    else if (hour < 15) greeting = '☀️ Selamat Siang';
    else if (hour < 18) greeting = '🌤️ Selamat Sore';
    else greeting = '🌙 Selamat Malam';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(greeting, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
        Text('Pondok Pesantren Khoirul Huda',
            style: const TextStyle(color: Color(0xFF1B5E20), fontSize: 18, fontWeight: FontWeight.bold)),
        Text('Tahun Ajaran $_tahunAjaran',
            style: TextStyle(color: Colors.grey[500], fontSize: 12)),
      ],
    );
  }

  Widget _buildStatistikSantri() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Statistik Santri', subtitle: 'Data keseluruhan santri'),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            InfoCard(title: 'Total Santri', value: '${_statSantri['total'] ?? 0}', icon: Icons.people_alt_rounded, color: const Color(0xFF1B5E20)),
            InfoCard(title: 'Santri Aktif', value: '${_statSantri['aktif'] ?? 0}', icon: Icons.check_circle_rounded, color: Colors.blue),
            InfoCard(title: 'Sudah Lulus', value: '${_statSantri['lulus'] ?? 0}', icon: Icons.school_rounded, color: Colors.amber[700]!),
            InfoCard(title: 'Keluar', value: '${_statSantri['keluar'] ?? 0}', icon: Icons.exit_to_app_rounded, color: Colors.red[400]!),
          ],
        ),
      ],
    );
  }

  Widget _buildStatistikPrediksi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Hasil Prediksi Kelulusan', subtitle: 'Berdasarkan algoritma Decision Tree'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF1B5E20).withOpacity(0.05), const Color(0xFF4CAF50).withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1B5E20).withOpacity(0.2)),
          ),
          child: Row(
            children: [
              _prediksiStat('${_statPrediksi['lulus'] ?? 0}', 'Prediksi\nLulus', Colors.green),
              _verticalDivider(),
              _prediksiStat('${_statPrediksi['perluPerhatian'] ?? 0}', 'Perlu\nPerhatian', Colors.orange),
              _verticalDivider(),
              _prediksiStat('${_statPrediksi['tidakLulus'] ?? 0}', 'Prediksi\nTidak Lulus', Colors.red),
            ],
          ),
        ),
      ],
    );
  }

  Widget _prediksiStat(String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, height: 60, color: Colors.grey[200]);
  }

  Widget _buildMenuGrid(UserRole role) {
    final menus = _getMenusByRole(role);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Menu Utama', subtitle: 'Pilih menu yang tersedia'),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: menus.length,
          itemBuilder: (context, index) {
            final menu = menus[index];
            return _MenuCard(
              icon: menu['icon'] as IconData,
              label: menu['label'] as String,
              color: menu['color'] as Color,
              onTap: menu['onTap'] as VoidCallback,
            );
          },
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _getMenusByRole(UserRole role) {
    final allMenus = <Map<String, dynamic>>[
      {
        'icon': Icons.people_alt_rounded,
        'label': 'Data Santri',
        'color': const Color(0xFF1B5E20),
        'roles': [UserRole.admin, UserRole.guru],
        'onTap': () => _navigate(const SantriScreen()),
      },
      {
        'icon': Icons.grade_rounded,
        'label': 'Nilai Santri',
        'color': Colors.blue[700],
        'roles': [UserRole.admin, UserRole.guru, UserRole.waliSantri, UserRole.santri],
        'onTap': () => _navigate(const NilaiScreen()),
      },
      {
        'icon': Icons.assignment_rounded,
        'label': 'Rapor',
        'color': Colors.purple[700],
        'roles': [UserRole.admin, UserRole.guru, UserRole.waliSantri, UserRole.santri],
        'onTap': () => _navigate(const RaporScreen()),
      },
      {
        'icon': Icons.schedule_rounded,
        'label': 'Jadwal Pelajaran',
        'color': Colors.teal[700],
        'roles': [UserRole.admin, UserRole.guru, UserRole.santri, UserRole.waliSantri],
        'onTap': () => _navigate(const JadwalPelajaranScreen()),
      },
      {
        'icon': Icons.psychology_rounded,
        'label': 'Prediksi Kelulusan',
        'color': Colors.orange[700],
        'roles': [UserRole.admin, UserRole.guru],
        'onTap': () => _navigate(const PrediksiScreen()),
      },
      {
        'icon': Icons.bar_chart_rounded,
        'label': 'Laporan',
        'color': Colors.red[700],
        'roles': [UserRole.admin, UserRole.guru],
        'onTap': () => _navigate(const LaporanScreen()),
      },
    ];

    return allMenus.where((m) => (m['roles'] as List<UserRole>).contains(role)).map((m) {
      return {
        'icon': m['icon'],
        'label': m['label'],
        'color': m['color'],
        'onTap': m['onTap'],
      };
    }).toList();
  }

  Widget _buildInfoDecisionTree() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.account_tree_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Algoritma Decision Tree', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Model C4.5 dengan akurasi 89.2%\nBerdasarkan 500 data historis santri',
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white54),
        ],
      ),
    );
  }

  void _navigate(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar Aplikasi'),
        content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await Provider.of<AuthService>(context, listen: false).logout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _MenuCard({required this.icon, required this.label, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: (color ?? Colors.green).withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: (color ?? Colors.green).withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color ?? Colors.green, size: 28),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                  maxLines: 2),
            ),
          ],
        ),
      ),
    );
  }
}