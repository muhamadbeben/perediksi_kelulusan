import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/jadwal_pelajaran_model.dart';

class JadwalPelajaranService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream semua jadwal
  Stream<List<JadwalPelajaranModel>> streamAllJadwal() {
    return _db
        .collection(FirebaseConfig.jadwalCollection)
        .where('isAktif', isEqualTo: true)
        .orderBy('hari')
        .snapshots()
        .map((s) => s.docs.map((d) => JadwalPelajaranModel.fromFirestore(d)).toList());
  }

  // Stream jadwal by kelas
  Stream<List<JadwalPelajaranModel>> streamJadwalByKelas(String kelas) {
    return _db
        .collection(FirebaseConfig.jadwalCollection)
        .where('kelas', isEqualTo: kelas)
        .where('isAktif', isEqualTo: true)
        .snapshots()
        .map((s) => s.docs.map((d) => JadwalPelajaranModel.fromFirestore(d)).toList());
  }

  // Stream jadwal by guru
  Stream<List<JadwalPelajaranModel>> streamJadwalByGuru(String guruId) {
    return _db
        .collection(FirebaseConfig.jadwalCollection)
        .where('guruId', isEqualTo: guruId)
        .where('isAktif', isEqualTo: true)
        .snapshots()
        .map((s) => s.docs.map((d) => JadwalPelajaranModel.fromFirestore(d)).toList());
  }

  // Tambah jadwal
  Future<String> tambahJadwal(JadwalPelajaranModel jadwal) async {
    final docRef = await _db.collection(FirebaseConfig.jadwalCollection).add(jadwal.toFirestore());
    return docRef.id;
  }

  // Update jadwal
  Future<void> updateJadwal(JadwalPelajaranModel jadwal) async {
    await _db.collection(FirebaseConfig.jadwalCollection).doc(jadwal.id).update({
      ...jadwal.toFirestore(),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // Hapus jadwal (set isAktif = false)
  Future<void> hapusJadwal(String id) async {
    await _db.collection(FirebaseConfig.jadwalCollection).doc(id).update({
      'isAktif': false,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // Cek konflik jadwal
  Future<bool> cekKonflikJadwal({
    required String kelas,
    required String hari,
    required String jamMulai,
    required String jamSelesai,
    String? excludeId,
  }) async {
    final snapshot = await _db
        .collection(FirebaseConfig.jadwalCollection)
        .where('kelas', isEqualTo: kelas)
        .where('hari', isEqualTo: hari)
        .where('isAktif', isEqualTo: true)
        .get();

    for (final doc in snapshot.docs) {
      if (excludeId != null && doc.id == excludeId) continue;
      final data = doc.data();
      final existingMulai = data['jamMulai'] as String;
      final existingSelesai = data['jamSelesai'] as String;

      // Cek overlap waktu
      if (_isOverlap(jamMulai, jamSelesai, existingMulai, existingSelesai)) {
        return true;
      }
    }
    return false;
  }

  bool _isOverlap(String start1, String end1, String start2, String end2) {
    final s1 = _timeToMinutes(start1);
    final e1 = _timeToMinutes(end1);
    final s2 = _timeToMinutes(start2);
    final e2 = _timeToMinutes(end2);
    return s1 < e2 && e1 > s2;
  }

  int _timeToMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  // Jadwal hari ini
  Future<List<JadwalPelajaranModel>> getJadwalHariIni(String kelas) async {
    final hariList = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
    final hariIni = hariList[DateTime.now().weekday - 1];

    final snapshot = await _db
        .collection(FirebaseConfig.jadwalCollection)
        .where('kelas', isEqualTo: kelas)
        .where('hari', isEqualTo: hariIni)
        .where('isAktif', isEqualTo: true)
        .get();

    return snapshot.docs.map((d) => JadwalPelajaranModel.fromFirestore(d)).toList()
      ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));
  }
}
