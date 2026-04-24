import 'package:cloud_firestore/cloud_firestore.dart';


class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  FirebaseFirestore get db => _db;

  // Ambil semua dokumen dari koleksi
  Future<List<Map<String, dynamic>>> getCollection(String collection) async {
    try {
      final snapshot = await _db.collection(collection).get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      throw Exception('Gagal mengambil data dari $collection: $e');
    }
  }

  // Ambil dokumen berdasarkan ID
  Future<Map<String, dynamic>?> getDocument(String collection, String docId) async {
    try {
      final doc = await _db.collection(collection).doc(docId).get();
      if (doc.exists) {
        final data = doc.data()!;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      throw Exception('Gagal mengambil dokumen: $e');
    }
  }

  // Tambah dokumen baru
  Future<String> addDocument(String collection, Map<String, dynamic> data) async {
    try {
      final docRef = await _db.collection(collection).add(data);
      return docRef.id;
    } catch (e) {
      throw Exception('Gagal menambah dokumen: $e');
    }
  }

  // Update dokumen
  Future<void> updateDocument(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _db.collection(collection).doc(docId).update(data);
    } catch (e) {
      throw Exception('Gagal mengupdate dokumen: $e');
    }
  }

  // Hapus dokumen
  Future<void> deleteDocument(String collection, String docId) async {
    try {
      await _db.collection(collection).doc(docId).delete();
    } catch (e) {
      throw Exception('Gagal menghapus dokumen: $e');
    }
  }

  // Stream koleksi real-time
  Stream<QuerySnapshot> streamCollection(
    String collection, {
    List<List<dynamic>>? whereConditions,
    String? orderBy,
    bool descending = false,
    int? limit,
  }) {
    Query query = _db.collection(collection);

    if (whereConditions != null) {
      for (final condition in whereConditions) {
        if (condition.length == 3) {
          query = query.where(
            condition[0] as String,
            isEqualTo: condition[1] == '==' ? condition[2] : null,
          );
        }
      }
    }

    if (orderBy != null) {
      query = query.orderBy(orderBy, descending: descending);
    }

    if (limit != null) {
      query = query.limit(limit);
    }

    return query.snapshots();
  }

  // Query dengan filter
  Future<List<Map<String, dynamic>>> queryCollection(
    String collection, {
    String? field,
    dynamic value,
    String? orderBy,
    bool descending = false,
  }) async {
    try {
      Query query = _db.collection(collection);

      if (field != null && value != null) {
        query = query.where(field, isEqualTo: value);
      }

      if (orderBy != null) {
        query = query.orderBy(orderBy, descending: descending);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      throw Exception('Gagal query dokumen: $e');
    }
  }

  // Batch write
  Future<void> batchWrite(List<Map<String, dynamic>> operations) async {
    final batch = _db.batch();
    for (final op in operations) {
      final collection = op['collection'] as String;
      final docId = op['docId'] as String?;
      final data = op['data'] as Map<String, dynamic>;
      final type = op['type'] as String; // add, update, delete

      DocumentReference ref = docId != null
          ? _db.collection(collection).doc(docId)
          : _db.collection(collection).doc();

      switch (type) {
        case 'set':
          batch.set(ref, data);
          break;
        case 'update':
          batch.update(ref, data);
          break;
        case 'delete':
          batch.delete(ref);
          break;
      }
    }
    await batch.commit();
  }

  // Cek apakah dokumen ada
  Future<bool> documentExists(String collection, String docId) async {
    final doc = await _db.collection(collection).doc(docId).get();
    return doc.exists;
  }

  // Hitung total dokumen
  Future<int> countDocuments(String collection, {String? field, dynamic value}) async {
    Query query = _db.collection(collection);
    if (field != null && value != null) {
      query = query.where(field, isEqualTo: value);
    }
    final snapshot = await query.count().get();
    return snapshot.count ?? 0;
  }
}
