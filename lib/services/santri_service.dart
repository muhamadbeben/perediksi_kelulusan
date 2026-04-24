import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/firebase_config.dart';
import '../models/santri_model.dart';

class SantriService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Ambil semua santri
  Stream<List<SantriModel>> streamAllSantri() {
    return _db
        .collection(FirebaseConfig.santriCollection)
        .orderBy('nama')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => SantriModel.fromFirestore(doc)).toList());
  }

  // Ambil santri berdasarkan kelas
  Stream<List<SantriModel>> streamSantriByKelas(String kelas) {
    return _db
        .collection(FirebaseConfig.santriCollection)
        .where('kelas', isEqualTo: kelas)
        .where('status', isEqualTo: 'aktif')
        .orderBy('nama')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => SantriModel.fromFirestore(doc)).toList());
  }

  // Ambil santri by ID
  Future<SantriModel?> getSantriById(String id) async {
    final doc = await _db.collection(FirebaseConfig.santriCollection).doc(id).get();
    if (doc.exists) return SantriModel.fromFirestore(doc);
    return null;
  }

  // Ambil santri by userId
  Future<SantriModel?> getSantriByUserId(String userId) async {
    final snapshot = await _db
        .collection(FirebaseConfig.santriCollection)
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty) {
      return SantriModel.fromFirestore(snapshot.docs.first);
    }
    return null;
  }

  // Tambah santri baru
  Future<String> tambahSantri(SantriModel santri) async {
    final docRef = await _db
        .collection(FirebaseConfig.santriCollection)
        .add(santri.toFirestore());
    return docRef.id;
  }

  // Update data santri
  Future<void> updateSantri(SantriModel santri) async {
    await _db
        .collection(FirebaseConfig.santriCollection)
        .doc(santri.id)
        .update({
      ...santri.toFirestore(),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // Hapus santri
  Future<void> hapusSantri(String id) async {
    await _db.collection(FirebaseConfig.santriCollection).doc(id).delete();
  }

  // Cari santri berdasarkan nama atau NIS
  Future<List<SantriModel>> cariSantri(String query) async {
    final byNama = await _db
        .collection(FirebaseConfig.santriCollection)
        .where('nama', isGreaterThanOrEqualTo: query)
        .where('nama', isLessThanOrEqualTo: '$query\uf8ff')
        .get();

    final byNis = await _db
        .collection(FirebaseConfig.santriCollection)
        .where('nis', isEqualTo: query)
        .get();

    final Set<String> ids = {};
    final List<SantriModel> result = [];

    for (final doc in [...byNama.docs, ...byNis.docs]) {
      if (!ids.contains(doc.id)) {
        ids.add(doc.id);
        result.add(SantriModel.fromFirestore(doc));
      }
    }
    return result;
  }

  // Statistik santri
  Future<Map<String, int>> getStatistikSantri() async {
    final snapshot = await _db.collection(FirebaseConfig.santriCollection).get();
    int aktif = 0, lulus = 0, keluar = 0;
    for (final doc in snapshot.docs) {
      final status = doc.data()['status'] ?? 'aktif';
      if (status == 'aktif') aktif++;
      else if (status == 'lulus') lulus++;
      else keluar++;
    }
    return {'aktif': aktif, 'lulus': lulus, 'keluar': keluar, 'total': snapshot.docs.length};
  }

  // Daftar kelas
  static const List<String> daftarKelas = [
    'Kelas 1A', 'Kelas 1B',
    'Kelas 2A', 'Kelas 2B',
    'Kelas 3A', 'Kelas 3B',
    'Kelas 4A', 'Kelas 4B',
    'Kelas 5A', 'Kelas 5B',
    'Kelas 6A', 'Kelas 6B',
  ];
}
