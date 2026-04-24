import 'package:cloud_firestore/cloud_firestore.dart';

class RaporModel {
  final String id;
  final String santriId;
  final String santriNama;
  final String nis;
  final String kelas;
  final String semester;
  final String tahunAjaran;
  final Map<String, double> nilaiMapel; // mataPelajaran -> nilai
  final double rataRata;
  final int peringkat;
  final int totalSiswa;
  final String keterangan;
  final String waliKelasId;
  final String waliKelasNama;
  final DateTime tanggalTerbit;
  final bool sudahDitandatangani;
  final DateTime createdAt;
  final DateTime updatedAt;

  RaporModel({
    required this.id,
    required this.santriId,
    required this.santriNama,
    required this.nis,
    required this.kelas,
    required this.semester,
    required this.tahunAjaran,
    required this.nilaiMapel,
    required this.rataRata,
    required this.peringkat,
    required this.totalSiswa,
    required this.keterangan,
    required this.waliKelasId,
    required this.waliKelasNama,
    required this.tanggalTerbit,
    required this.sudahDitandatangani,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RaporModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RaporModel(
      id: doc.id,
      santriId: data['santriId'] ?? '',
      santriNama: data['santriNama'] ?? '',
      nis: data['nis'] ?? '',
      kelas: data['kelas'] ?? '',
      semester: data['semester'] ?? '',
      tahunAjaran: data['tahunAjaran'] ?? '',
      nilaiMapel: Map<String, double>.from(
        (data['nilaiMapel'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
      ),
      rataRata: (data['rataRata'] ?? 0).toDouble(),
      peringkat: data['peringkat'] ?? 0,
      totalSiswa: data['totalSiswa'] ?? 0,
      keterangan: data['keterangan'] ?? '',
      waliKelasId: data['waliKelasId'] ?? '',
      waliKelasNama: data['waliKelasNama'] ?? '',
      tanggalTerbit: (data['tanggalTerbit'] as Timestamp).toDate(),
      sudahDitandatangani: data['sudahDitandatangani'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'santriId': santriId,
      'santriNama': santriNama,
      'nis': nis,
      'kelas': kelas,
      'semester': semester,
      'tahunAjaran': tahunAjaran,
      'nilaiMapel': nilaiMapel,
      'rataRata': rataRata,
      'peringkat': peringkat,
      'totalSiswa': totalSiswa,
      'keterangan': keterangan,
      'waliKelasId': waliKelasId,
      'waliKelasNama': waliKelasNama,
      'tanggalTerbit': Timestamp.fromDate(tanggalTerbit),
      'sudahDitandatangani': sudahDitandatangani,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
