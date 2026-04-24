import 'package:cloud_firestore/cloud_firestore.dart';

enum HasilPrediksi { lulus, tidakLulus, perluPerhatian }

class PrediksiModel {
  final String id;
  final String santriId;
  final String santriNama;
  final String kelas;
  final String semester;
  final String tahunAjaran;

  // Fitur-fitur untuk Decision Tree
  final double rataRataNilai;
  final double nilaiAgama;
  final double nilaiUmum;
  final double nilaiAkhlak;
  final double persentaseKehadiran;
  final int jumlahPelanggaran;
  final double nilaiKepribadian;
  final String statusEkonomi; // baik, cukup, kurang
  final int durasiMenghafal; // jumlah juz hafalan
  final double nilaiTahfidz;

  // Hasil Prediksi
  final HasilPrediksi hasilPrediksi;
  final double probabilitasLulus;
  final double akurasi;
  final String alasanPrediksi;
  final List<String> rekomendasiPerbaikan;

  // Node Decision Tree yang dilalui
  final List<String> pathDecisionTree;

  final DateTime tanggalPrediksi;
  final String dibuatOleh; // userId yang menjalankan prediksi
  final DateTime createdAt;

  PrediksiModel({
    required this.id,
    required this.santriId,
    required this.santriNama,
    required this.kelas,
    required this.semester,
    required this.tahunAjaran,
    required this.rataRataNilai,
    required this.nilaiAgama,
    required this.nilaiUmum,
    required this.nilaiAkhlak,
    required this.persentaseKehadiran,
    required this.jumlahPelanggaran,
    required this.nilaiKepribadian,
    required this.statusEkonomi,
    required this.durasiMenghafal,
    required this.nilaiTahfidz,
    required this.hasilPrediksi,
    required this.probabilitasLulus,
    required this.akurasi,
    required this.alasanPrediksi,
    required this.rekomendasiPerbaikan,
    required this.pathDecisionTree,
    required this.tanggalPrediksi,
    required this.dibuatOleh,
    required this.createdAt,
  });

  factory PrediksiModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PrediksiModel(
      id: doc.id,
      santriId: data['santriId'] ?? '',
      santriNama: data['santriNama'] ?? '',
      kelas: data['kelas'] ?? '',
      semester: data['semester'] ?? '',
      tahunAjaran: data['tahunAjaran'] ?? '',
      rataRataNilai: (data['rataRataNilai'] ?? 0).toDouble(),
      nilaiAgama: (data['nilaiAgama'] ?? 0).toDouble(),
      nilaiUmum: (data['nilaiUmum'] ?? 0).toDouble(),
      nilaiAkhlak: (data['nilaiAkhlak'] ?? 0).toDouble(),
      persentaseKehadiran: (data['persentaseKehadiran'] ?? 0).toDouble(),
      jumlahPelanggaran: data['jumlahPelanggaran'] ?? 0,
      nilaiKepribadian: (data['nilaiKepribadian'] ?? 0).toDouble(),
      statusEkonomi: data['statusEkonomi'] ?? 'cukup',
      durasiMenghafal: data['durasiMenghafal'] ?? 0,
      nilaiTahfidz: (data['nilaiTahfidz'] ?? 0).toDouble(),
      hasilPrediksi: HasilPrediksi.values.firstWhere(
        (e) => e.name == data['hasilPrediksi'],
        orElse: () => HasilPrediksi.perluPerhatian,
      ),
      probabilitasLulus: (data['probabilitasLulus'] ?? 0).toDouble(),
      akurasi: (data['akurasi'] ?? 0).toDouble(),
      alasanPrediksi: data['alasanPrediksi'] ?? '',
      rekomendasiPerbaikan: List<String>.from(data['rekomendasiPerbaikan'] ?? []),
      pathDecisionTree: List<String>.from(data['pathDecisionTree'] ?? []),
      tanggalPrediksi: (data['tanggalPrediksi'] as Timestamp).toDate(),
      dibuatOleh: data['dibuatOleh'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'santriId': santriId,
      'santriNama': santriNama,
      'kelas': kelas,
      'semester': semester,
      'tahunAjaran': tahunAjaran,
      'rataRataNilai': rataRataNilai,
      'nilaiAgama': nilaiAgama,
      'nilaiUmum': nilaiUmum,
      'nilaiAkhlak': nilaiAkhlak,
      'persentaseKehadiran': persentaseKehadiran,
      'jumlahPelanggaran': jumlahPelanggaran,
      'nilaiKepribadian': nilaiKepribadian,
      'statusEkonomi': statusEkonomi,
      'durasiMenghafal': durasiMenghafal,
      'nilaiTahfidz': nilaiTahfidz,
      'hasilPrediksi': hasilPrediksi.name,
      'probabilitasLulus': probabilitasLulus,
      'akurasi': akurasi,
      'alasanPrediksi': alasanPrediksi,
      'rekomendasiPerbaikan': rekomendasiPerbaikan,
      'pathDecisionTree': pathDecisionTree,
      'tanggalPrediksi': Timestamp.fromDate(tanggalPrediksi),
      'dibuatOleh': dibuatOleh,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  String get hasilPrediksiText {
    switch (hasilPrediksi) {
      case HasilPrediksi.lulus:
        return 'LULUS';
      case HasilPrediksi.tidakLulus:
        return 'TIDAK LULUS';
      case HasilPrediksi.perluPerhatian:
        return 'PERLU PERHATIAN';
    }
  }
}
