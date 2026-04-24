import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/prediksi_model.dart';
import '../models/santri_model.dart';
import '../services/nilai_service.dart';
import '../services/decision_tree_service.dart';

class PrediksiService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NilaiService _nilaiService = NilaiService();
  final DecisionTreeService _decisionTree = DecisionTreeService();

  // Jalankan prediksi untuk satu santri
  Future<PrediksiModel> jalankanPrediksi({
    required SantriModel santri,
    required String semester,
    required String tahunAjaran,
    required String dibuatOleh,
    required int jumlahPelanggaran,
    required String statusEkonomi,
    required int durasiMenghafal,
    required double nilaiKepribadian,
  }) async {
    // Ambil data nilai santri
    final rataRata = await _nilaiService.getRataRataNilai(
      santri.id, semester, tahunAjaran,
    );

    final features = DecisionTreeFeatures(
      rataRataNilai: rataRata['rataRata'] ?? 0,
      nilaiAgama: rataRata['nilaiAgama'] ?? 0,
      nilaiUmum: rataRata['nilaiUmum'] ?? 0,
      nilaiAkhlak: rataRata['nilaiAkhlak'] ?? 0,
      persentaseKehadiran: rataRata['kehadiran'] ?? 0,
      jumlahPelanggaran: jumlahPelanggaran,
      nilaiKepribadian: nilaiKepribadian,
      statusEkonomi: statusEkonomi,
      durasiMenghafal: durasiMenghafal,
      nilaiTahfidz: rataRata['nilaiTahfidz'] ?? 0,
    );

    final result = _decisionTree.predict(features);

    final prediksiModel = PrediksiModel(
      id: '',
      santriId: santri.id,
      santriNama: santri.nama,
      kelas: santri.kelas,
      semester: semester,
      tahunAjaran: tahunAjaran,
      rataRataNilai: features.rataRataNilai,
      nilaiAgama: features.nilaiAgama,
      nilaiUmum: features.nilaiUmum,
      nilaiAkhlak: features.nilaiAkhlak,
      persentaseKehadiran: features.persentaseKehadiran,
      jumlahPelanggaran: features.jumlahPelanggaran,
      nilaiKepribadian: features.nilaiKepribadian,
      statusEkonomi: features.statusEkonomi,
      durasiMenghafal: features.durasiMenghafal,
      nilaiTahfidz: features.nilaiTahfidz,
      hasilPrediksi: result.hasilPrediksi,
      probabilitasLulus: result.probabilitasLulus,
      akurasi: result.akurasi,
      alasanPrediksi: result.alasanPrediksi,
      rekomendasiPerbaikan: result.rekomendasiPerbaikan,
      pathDecisionTree: result.pathDecisionTree,
      tanggalPrediksi: DateTime.now(),
      dibuatOleh: dibuatOleh,
      createdAt: DateTime.now(),
    );

    // Simpan ke Firestore
    final docRef = await _db
        .collection(FirebaseConfig.prediksiCollection)
        .add(prediksiModel.toFirestore());

    return PrediksiModel(
      id: docRef.id,
      santriId: prediksiModel.santriId,
      santriNama: prediksiModel.santriNama,
      kelas: prediksiModel.kelas,
      semester: prediksiModel.semester,
      tahunAjaran: prediksiModel.tahunAjaran,
      rataRataNilai: prediksiModel.rataRataNilai,
      nilaiAgama: prediksiModel.nilaiAgama,
      nilaiUmum: prediksiModel.nilaiUmum,
      nilaiAkhlak: prediksiModel.nilaiAkhlak,
      persentaseKehadiran: prediksiModel.persentaseKehadiran,
      jumlahPelanggaran: prediksiModel.jumlahPelanggaran,
      nilaiKepribadian: prediksiModel.nilaiKepribadian,
      statusEkonomi: prediksiModel.statusEkonomi,
      durasiMenghafal: prediksiModel.durasiMenghafal,
      nilaiTahfidz: prediksiModel.nilaiTahfidz,
      hasilPrediksi: prediksiModel.hasilPrediksi,
      probabilitasLulus: prediksiModel.probabilitasLulus,
      akurasi: prediksiModel.akurasi,
      alasanPrediksi: prediksiModel.alasanPrediksi,
      rekomendasiPerbaikan: prediksiModel.rekomendasiPerbaikan,
      pathDecisionTree: prediksiModel.pathDecisionTree,
      tanggalPrediksi: prediksiModel.tanggalPrediksi,
      dibuatOleh: prediksiModel.dibuatOleh,
      createdAt: prediksiModel.createdAt,
    );
  }

  // Ambil semua prediksi
  Stream<List<PrediksiModel>> streamAllPrediksi() {
    return _db
        .collection(FirebaseConfig.prediksiCollection)
        .orderBy('tanggalPrediksi', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => PrediksiModel.fromFirestore(d)).toList());
  }

  // Ambil prediksi by santriId
  Stream<List<PrediksiModel>> streamPrediksiByBySantri(String santriId) {
    return _db
        .collection(FirebaseConfig.prediksiCollection)
        .where('santriId', isEqualTo: santriId)
        .orderBy('tanggalPrediksi', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => PrediksiModel.fromFirestore(d)).toList());
  }

  // Statistik prediksi
  Future<Map<String, int>> getStatistikPrediksi(String tahunAjaran) async {
    final snapshot = await _db
        .collection(FirebaseConfig.prediksiCollection)
        .where('tahunAjaran', isEqualTo: tahunAjaran)
        .get();

    int lulus = 0, tidakLulus = 0, perluPerhatian = 0;
    for (final doc in snapshot.docs) {
      final hasil = doc.data()['hasilPrediksi'];
      if (hasil == 'lulus') lulus++;
      else if (hasil == 'tidakLulus') tidakLulus++;
      else perluPerhatian++;
    }

    return {'lulus': lulus, 'tidakLulus': tidakLulus, 'perluPerhatian': perluPerhatian};
  }

  // Hapus prediksi
  Future<void> hapusPrediksi(String id) async {
    await _db.collection(FirebaseConfig.prediksiCollection).doc(id).delete();
  }
}
