import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/nilai_model.dart';

class NilaiService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream semua nilai
  Stream<List<NilaiModel>> streamAllNilai() {
    return _db
        .collection(FirebaseConfig.nilaiCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => NilaiModel.fromFirestore(d)).toList());
  }

  // Stream nilai by santriId
  Stream<List<NilaiModel>> streamNilaiBySantri(String santriId) {
    return _db
        .collection(FirebaseConfig.nilaiCollection)
        .where('santriId', isEqualTo: santriId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => NilaiModel.fromFirestore(d)).toList());
  }

  // Stream nilai by kelas dan semester
  Stream<List<NilaiModel>> streamNilaiByKelas(String kelas, String semester, String tahunAjaran) {
    return _db
        .collection(FirebaseConfig.nilaiCollection)
        .where('kelas', isEqualTo: kelas)
        .where('semester', isEqualTo: semester)
        .where('tahunAjaran', isEqualTo: tahunAjaran)
        .snapshots()
        .map((s) => s.docs.map((d) => NilaiModel.fromFirestore(d)).toList());
  }

  // Ambil nilai by santri, mapel, semester
  Future<NilaiModel?> getNilaiBySantriAndMapel({
    required String santriId,
    required String mataPelajaran,
    required String semester,
    required String tahunAjaran,
  }) async {
    final snapshot = await _db
        .collection(FirebaseConfig.nilaiCollection)
        .where('santriId', isEqualTo: santriId)
        .where('mataPelajaran', isEqualTo: mataPelajaran)
        .where('semester', isEqualTo: semester)
        .where('tahunAjaran', isEqualTo: tahunAjaran)
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty) return NilaiModel.fromFirestore(snapshot.docs.first);
    return null;
  }

  // Tambah nilai
  Future<String> tambahNilai(NilaiModel nilai) async {
    final docRef = await _db.collection(FirebaseConfig.nilaiCollection).add(nilai.toFirestore());
    return docRef.id;
  }

  // Update nilai
  Future<void> updateNilai(NilaiModel nilai) async {
    await _db.collection(FirebaseConfig.nilaiCollection).doc(nilai.id).update({
      ...nilai.toFirestore(),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // Hapus nilai
  Future<void> hapusNilai(String id) async {
    await _db.collection(FirebaseConfig.nilaiCollection).doc(id).delete();
  }

  // Hitung rata-rata nilai seorang santri
  Future<Map<String, double>> getRataRataNilai(String santriId, String semester, String tahunAjaran) async {
    final snapshot = await _db
        .collection(FirebaseConfig.nilaiCollection)
        .where('santriId', isEqualTo: santriId)
        .where('semester', isEqualTo: semester)
        .where('tahunAjaran', isEqualTo: tahunAjaran)
        .get();

    if (snapshot.docs.isEmpty) return {};

    final nilaiList = snapshot.docs.map((d) => NilaiModel.fromFirestore(d)).toList();

    double totalNilai = 0;
    double totalAgama = 0;
    double totalUmum = 0;
    double totalAkhlak = 0;
    double totalKehadiran = 0;
    double totalTahfidz = 0;
    int countAgama = 0;
    int countUmum = 0;
    int countAkhlak = 0;
    int countTahfidz = 0;

    for (final n in nilaiList) {
      totalNilai += n.nilaiAkhir;
      totalKehadiran += n.nilaiKehadiran;

      if (_isMateriAgama(n.mataPelajaran)) {
        totalAgama += n.nilaiAkhir;
        countAgama++;
      } else if (n.mataPelajaran.contains('Tahfidz') || n.mataPelajaran.contains('Quran')) {
        totalTahfidz += n.nilaiAkhir;
        countTahfidz++;
      } else if (n.mataPelajaran.contains('Akhlak')) {
        totalAkhlak += n.nilaiAkhir;
        countAkhlak++;
      } else {
        totalUmum += n.nilaiAkhir;
        countUmum++;
      }
    }

    return {
      'rataRata': totalNilai / nilaiList.length,
      'nilaiAgama': countAgama > 0 ? totalAgama / countAgama : 0,
      'nilaiUmum': countUmum > 0 ? totalUmum / countUmum : 0,
      'nilaiAkhlak': countAkhlak > 0 ? totalAkhlak / countAkhlak : 0,
      'nilaiTahfidz': countTahfidz > 0 ? totalTahfidz / countTahfidz : 0,
      'kehadiran': totalKehadiran / nilaiList.length,
    };
  }

  bool _isMateriAgama(String mapel) {
    return ['Fiqih', 'Akidah Akhlak', 'Sejarah Kebudayaan Islam', 'Bahasa Arab',
            'Kitab Kuning', 'Nahwu Sharaf', 'Tasawuf'].contains(mapel);
  }
}
