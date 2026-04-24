import 'package:cloud_firestore/cloud_firestore.dart';

class SantriModel {
  final String id;
  final String nis;
  final String nama;
  final String jenisKelamin;
  final String tempatLahir;
  final DateTime tanggalLahir;
  final String alamat;
  final String namaWali;
  final String teleponWali;
  final String emailWali;
  final String kelas;
  final String tahunMasuk;
  final String status; // aktif, lulus, keluar
  final String fotoUrl;
  final String userId; // referensi ke user account
  final String waliUserId; // referensi ke akun wali
  final DateTime createdAt;
  final DateTime updatedAt;

  SantriModel({
    required this.id,
    required this.nis,
    required this.nama,
    required this.jenisKelamin,
    required this.tempatLahir,
    required this.tanggalLahir,
    required this.alamat,
    required this.namaWali,
    required this.teleponWali,
    required this.emailWali,
    required this.kelas,
    required this.tahunMasuk,
    required this.status,
    this.fotoUrl = '',
    required this.userId,
    required this.waliUserId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SantriModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SantriModel(
      id: doc.id,
      nis: data['nis'] ?? '',
      nama: data['nama'] ?? '',
      jenisKelamin: data['jenisKelamin'] ?? '',
      tempatLahir: data['tempatLahir'] ?? '',
      tanggalLahir: (data['tanggalLahir'] as Timestamp).toDate(),
      alamat: data['alamat'] ?? '',
      namaWali: data['namaWali'] ?? '',
      teleponWali: data['teleponWali'] ?? '',
      emailWali: data['emailWali'] ?? '',
      kelas: data['kelas'] ?? '',
      tahunMasuk: data['tahunMasuk'] ?? '',
      status: data['status'] ?? 'aktif',
      fotoUrl: data['fotoUrl'] ?? '',
      userId: data['userId'] ?? '',
      waliUserId: data['waliUserId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'nis': nis,
      'nama': nama,
      'jenisKelamin': jenisKelamin,
      'tempatLahir': tempatLahir,
      'tanggalLahir': Timestamp.fromDate(tanggalLahir),
      'alamat': alamat,
      'namaWali': namaWali,
      'teleponWali': teleponWali,
      'emailWali': emailWali,
      'kelas': kelas,
      'tahunMasuk': tahunMasuk,
      'status': status,
      'fotoUrl': fotoUrl,
      'userId': userId,
      'waliUserId': waliUserId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  SantriModel copyWith({
    String? id,
    String? nis,
    String? nama,
    String? jenisKelamin,
    String? tempatLahir,
    DateTime? tanggalLahir,
    String? alamat,
    String? namaWali,
    String? teleponWali,
    String? emailWali,
    String? kelas,
    String? tahunMasuk,
    String? status,
    String? fotoUrl,
    String? userId,
    String? waliUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SantriModel(
      id: id ?? this.id,
      nis: nis ?? this.nis,
      nama: nama ?? this.nama,
      jenisKelamin: jenisKelamin ?? this.jenisKelamin,
      tempatLahir: tempatLahir ?? this.tempatLahir,
      tanggalLahir: tanggalLahir ?? this.tanggalLahir,
      alamat: alamat ?? this.alamat,
      namaWali: namaWali ?? this.namaWali,
      teleponWali: teleponWali ?? this.teleponWali,
      emailWali: emailWali ?? this.emailWali,
      kelas: kelas ?? this.kelas,
      tahunMasuk: tahunMasuk ?? this.tahunMasuk,
      status: status ?? this.status,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      userId: userId ?? this.userId,
      waliUserId: waliUserId ?? this.waliUserId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  int get usia {
    final now = DateTime.now();
    int age = now.year - tanggalLahir.year;
    if (now.month < tanggalLahir.month ||
        (now.month == tanggalLahir.month && now.day < tanggalLahir.day)) {
      age--;
    }
    return age;
  }
}
