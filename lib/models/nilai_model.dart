import 'package:cloud_firestore/cloud_firestore.dart';

class NilaiModel {
  final String id;
  final String santriId;
  final String santriNama;
  final String mataPelajaran;
  final String semester;
  final String tahunAjaran;
  final String kelas;
  final double nilaiHarian;
  final double nilaiUTS;
  final double nilaiUAS;
  final double nilaiAkhir;
  final double nilaiKehadiran; // persentase kehadiran
  final String kategoriNilai; // A, B, C, D, E
  final String guruId;
  final String guruNama;
  final DateTime createdAt;
  final DateTime updatedAt;

  NilaiModel({
    required this.id,
    required this.santriId,
    required this.santriNama,
    required this.mataPelajaran,
    required this.semester,
    required this.tahunAjaran,
    required this.kelas,
    required this.nilaiHarian,
    required this.nilaiUTS,
    required this.nilaiUAS,
    required this.nilaiAkhir,
    required this.nilaiKehadiran,
    required this.kategoriNilai,
    required this.guruId,
    required this.guruNama,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NilaiModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NilaiModel(
      id: doc.id,
      santriId: data['santriId'] ?? '',
      santriNama: data['santriNama'] ?? '',
      mataPelajaran: data['mataPelajaran'] ?? '',
      semester: data['semester'] ?? '',
      tahunAjaran: data['tahunAjaran'] ?? '',
      kelas: data['kelas'] ?? '',
      nilaiHarian: (data['nilaiHarian'] ?? 0).toDouble(),
      nilaiUTS: (data['nilaiUTS'] ?? 0).toDouble(),
      nilaiUAS: (data['nilaiUAS'] ?? 0).toDouble(),
      nilaiAkhir: (data['nilaiAkhir'] ?? 0).toDouble(),
      nilaiKehadiran: (data['nilaiKehadiran'] ?? 0).toDouble(),
      kategoriNilai: data['kategoriNilai'] ?? 'C',
      guruId: data['guruId'] ?? '',
      guruNama: data['guruNama'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'santriId': santriId,
      'santriNama': santriNama,
      'mataPelajaran': mataPelajaran,
      'semester': semester,
      'tahunAjaran': tahunAjaran,
      'kelas': kelas,
      'nilaiHarian': nilaiHarian,
      'nilaiUTS': nilaiUTS,
      'nilaiUAS': nilaiUAS,
      'nilaiAkhir': nilaiAkhir,
      'nilaiKehadiran': nilaiKehadiran,
      'kategoriNilai': kategoriNilai,
      'guruId': guruId,
      'guruNama': guruNama,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static double hitungNilaiAkhir({
    required double nilaiHarian,
    required double nilaiUTS,
    required double nilaiUAS,
  }) {
    return (nilaiHarian * 0.3) + (nilaiUTS * 0.3) + (nilaiUAS * 0.4);
  }

  static String tentukanKategori(double nilai) {
    if (nilai >= 90) return 'A';
    if (nilai >= 80) return 'B';
    if (nilai >= 70) return 'C';
    if (nilai >= 60) return 'D';
    return 'E';
  }

  NilaiModel copyWith({
    String? id,
    String? santriId,
    String? santriNama,
    String? mataPelajaran,
    String? semester,
    String? tahunAjaran,
    String? kelas,
    double? nilaiHarian,
    double? nilaiUTS,
    double? nilaiUAS,
    double? nilaiAkhir,
    double? nilaiKehadiran,
    String? kategoriNilai,
    String? guruId,
    String? guruNama,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NilaiModel(
      id: id ?? this.id,
      santriId: santriId ?? this.santriId,
      santriNama: santriNama ?? this.santriNama,
      mataPelajaran: mataPelajaran ?? this.mataPelajaran,
      semester: semester ?? this.semester,
      tahunAjaran: tahunAjaran ?? this.tahunAjaran,
      kelas: kelas ?? this.kelas,
      nilaiHarian: nilaiHarian ?? this.nilaiHarian,
      nilaiUTS: nilaiUTS ?? this.nilaiUTS,
      nilaiUAS: nilaiUAS ?? this.nilaiUAS,
      nilaiAkhir: nilaiAkhir ?? this.nilaiAkhir,
      nilaiKehadiran: nilaiKehadiran ?? this.nilaiKehadiran,
      kategoriNilai: kategoriNilai ?? this.kategoriNilai,
      guruId: guruId ?? this.guruId,
      guruNama: guruNama ?? this.guruNama,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
