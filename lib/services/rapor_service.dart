import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/rapor_model.dart';
import '../models/nilai_model.dart';
import '../services/nilai_service.dart';

class RaporService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NilaiService _nilaiService = NilaiService();

  // Generate rapor dari nilai yang sudah diinput
  Future<RaporModel> generateRapor({
    required String santriId,
    required String santriNama,
    required String nis,
    required String kelas,
    required String semester,
    required String tahunAjaran,
    required String waliKelasId,
    required String waliKelasNama,
    required int peringkat,
    required int totalSiswa,
    required String keterangan,
  }) async {
    // Ambil semua nilai santri untuk semester ini
    final snapshot = await _db
        .collection(FirebaseConfig.nilaiCollection)
        .where('santriId', isEqualTo: santriId)
        .where('semester', isEqualTo: semester)
        .where('tahunAjaran', isEqualTo: tahunAjaran)
        .get();

    final nilaiList = snapshot.docs.map((d) => NilaiModel.fromFirestore(d)).toList();

    // Buat map nilai per mata pelajaran
    final Map<String, double> nilaiMapel = {};
    double totalNilai = 0;

    for (final n in nilaiList) {
      nilaiMapel[n.mataPelajaran] = n.nilaiAkhir;
      totalNilai += n.nilaiAkhir;
    }

    final rataRata = nilaiList.isNotEmpty ? totalNilai / nilaiList.length : 0.0;

    final rapor = RaporModel(
      id: '',
      santriId: santriId,
      santriNama: santriNama,
      nis: nis,
      kelas: kelas,
      semester: semester,
      tahunAjaran: tahunAjaran,
      nilaiMapel: nilaiMapel,
      rataRata: rataRata,
      peringkat: peringkat,
      totalSiswa: totalSiswa,
      keterangan: keterangan,
      waliKelasId: waliKelasId,
      waliKelasNama: waliKelasNama,
      tanggalTerbit: DateTime.now(),
      sudahDitandatangani: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final docRef = await _db.collection(FirebaseConfig.raporCollection).add(rapor.toFirestore());

    return RaporModel(
      id: docRef.id,
      santriId: rapor.santriId,
      santriNama: rapor.santriNama,
      nis: rapor.nis,
      kelas: rapor.kelas,
      semester: rapor.semester,
      tahunAjaran: rapor.tahunAjaran,
      nilaiMapel: rapor.nilaiMapel,
      rataRata: rapor.rataRata,
      peringkat: rapor.peringkat,
      totalSiswa: rapor.totalSiswa,
      keterangan: rapor.keterangan,
      waliKelasId: rapor.waliKelasId,
      waliKelasNama: rapor.waliKelasNama,
      tanggalTerbit: rapor.tanggalTerbit,
      sudahDitandatangani: rapor.sudahDitandatangani,
      createdAt: rapor.createdAt,
      updatedAt: rapor.updatedAt,
    );
  }

  // Stream semua rapor
  Stream<List<RaporModel>> streamAllRapor() {
    return _db
        .collection(FirebaseConfig.raporCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => RaporModel.fromFirestore(d)).toList());
  }

  // Stream rapor by santriId
  Stream<List<RaporModel>> streamRaporBySantri(String santriId) {
    return _db
        .collection(FirebaseConfig.raporCollection)
        .where('santriId', isEqualTo: santriId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => RaporModel.fromFirestore(d)).toList());
  }

  // Stream rapor by kelas
  Stream<List<RaporModel>> streamRaporByKelas(String kelas, String semester, String tahunAjaran) {
    return _db
        .collection(FirebaseConfig.raporCollection)
        .where('kelas', isEqualTo: kelas)
        .where('semester', isEqualTo: semester)
        .where('tahunAjaran', isEqualTo: tahunAjaran)
        .snapshots()
        .map((s) => s.docs.map((d) => RaporModel.fromFirestore(d)).toList());
  }

  // Tandatangani rapor
  Future<void> tandatanganiRapor(String raporId) async {
    await _db.collection(FirebaseConfig.raporCollection).doc(raporId).update({
      'sudahDitandatangani': true,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // Hapus rapor
  Future<void> hapusRapor(String id) async {
    await _db.collection(FirebaseConfig.raporCollection).doc(id).delete();
  }

  // Update rapor
  Future<void> updateRapor(RaporModel rapor) async {
    await _db.collection(FirebaseConfig.raporCollection).doc(rapor.id).update({
      ...rapor.toFirestore(),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }
}
