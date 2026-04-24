import 'package:cloud_firestore/cloud_firestore.dart';

class JadwalPelajaranModel {
  final String id;
  final String kelas;
  final String mataPelajaran;
  final String guruId;
  final String guruNama;
  final String hari; // Senin, Selasa, dst
  final String jamMulai; // format HH:mm
  final String jamSelesai;
  final String ruangan;
  final String tahunAjaran;
  final String semester;
  final bool isAktif;
  final DateTime createdAt;
  final DateTime updatedAt;

  JadwalPelajaranModel({
    required this.id,
    required this.kelas,
    required this.mataPelajaran,
    required this.guruId,
    required this.guruNama,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.ruangan,
    required this.tahunAjaran,
    required this.semester,
    required this.isAktif,
    required this.createdAt,
    required this.updatedAt,
  });

  factory JadwalPelajaranModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return JadwalPelajaranModel(
      id: doc.id,
      kelas: data['kelas'] ?? '',
      mataPelajaran: data['mataPelajaran'] ?? '',
      guruId: data['guruId'] ?? '',
      guruNama: data['guruNama'] ?? '',
      hari: data['hari'] ?? '',
      jamMulai: data['jamMulai'] ?? '',
      jamSelesai: data['jamSelesai'] ?? '',
      ruangan: data['ruangan'] ?? '',
      tahunAjaran: data['tahunAjaran'] ?? '',
      semester: data['semester'] ?? '',
      isAktif: data['isAktif'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'kelas': kelas,
      'mataPelajaran': mataPelajaran,
      'guruId': guruId,
      'guruNama': guruNama,
      'hari': hari,
      'jamMulai': jamMulai,
      'jamSelesai': jamSelesai,
      'ruangan': ruangan,
      'tahunAjaran': tahunAjaran,
      'semester': semester,
      'isAktif': isAktif,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static const List<String> hariList = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'
  ];

  static const List<String> mataPelajaranList = [
    'Al-Quran & Tahfidz',
    'Fiqih',
    'Akidah Akhlak',
    'Sejarah Kebudayaan Islam',
    'Bahasa Arab',
    'Matematika',
    'Bahasa Indonesia',
    'Bahasa Inggris',
    'IPA',
    'IPS',
    'PKn',
    'Seni Budaya',
    'Penjaskes',
    'Kitab Kuning',
    'Nahwu Sharaf',
    'Tasawuf',
  ];
}
