import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum UserRole { admin, guru, waliSantri, santri }

class UserModel {
  final String uid;
  final String email;
  final String nama;
  final UserRole role;
  final String? santriId;
  final String? guruId;
  final bool isAktif;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.email,
    required this.nama,
    required this.role,
    this.santriId,
    this.guruId,
    required this.isAktif,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      nama: data['nama'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == data['role'],
        orElse: () => UserRole.santri,
      ),
      santriId: data['santriId'],
      guruId: data['guruId'],
      isAktif: data['isAktif'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'nama': nama,
      'role': role.name,
      'santriId': santriId,
      'guruId': guruId,
      'isAktif': isAktif,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  String get roleText {
    switch (role) {
      case UserRole.admin: return 'Admin';
      case UserRole.guru: return 'Guru';
      case UserRole.waliSantri: return 'Wali Santri';
      case UserRole.santri: return 'Santri';
    }
  }
}

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _firebaseUser;
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  User? get firebaseUser => _firebaseUser;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _firebaseUser != null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  AuthService() {
    _auth.authStateChanges().listen((user) async {
      _firebaseUser = user;
      if (user != null) {
        await _loadUserData(user.uid);
      } else {
        _currentUser = null;
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = UserModel.fromFirestore(doc);
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  Future<bool> login({required String email, required String password}) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        await _loadUserData(credential.user!.uid);

        // ✅ Cek apakah akun aktif
        if (_currentUser != null && !_currentUser!.isAktif) {
          await _auth.signOut();
          _currentUser = null;
          _errorMessage = 'Akun Anda telah dinonaktifkan. Hubungi admin.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        // ✅ Cek apakah data user ada di Firestore
        if (_currentUser == null) {
          await _auth.signOut();
          _errorMessage = 'Data akun tidak ditemukan. Hubungi admin.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        _isLoading = false;
        notifyListeners();
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      switch (e.code) {
        case 'user-not-found':
          _errorMessage = 'Email tidak ditemukan';
          break;
        case 'wrong-password':
          _errorMessage = 'Password salah';
          break;
        // ✅ Tambahan: Firebase versi baru menggabungkan error ini
        case 'invalid-credential':
          _errorMessage = 'Email atau password salah';
          break;
        case 'user-disabled':
          _errorMessage = 'Akun dinonaktifkan oleh admin';
          break;
        case 'invalid-email':
          _errorMessage = 'Format email tidak valid';
          break;
        // ✅ Tambahan: error koneksi dan rate limit
        case 'network-request-failed':
          _errorMessage = 'Tidak ada koneksi internet. Periksa jaringan Anda.';
          break;
        case 'too-many-requests':
          _errorMessage = 'Terlalu banyak percobaan login. Coba lagi beberapa saat.';
          break;
        case 'operation-not-allowed':
          _errorMessage = 'Login dengan email/password tidak diizinkan.';
          break;
        default:
          _errorMessage = 'Terjadi kesalahan: ${e.message}';
      }
      notifyListeners();
      return false;
    } catch (e) {
      // ✅ Tambahan: tangkap error umum selain FirebaseAuthException
      _isLoading = false;
      _errorMessage = 'Terjadi kesalahan tidak terduga. Coba lagi.';
      debugPrint('Login error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerUser({
    required String email,
    required String password,
    required String nama,
    required UserRole role,
    String? santriId,
    String? guruId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        final user = UserModel(
          uid: credential.user!.uid,
          email: email,
          nama: nama,
          role: role,
          santriId: santriId,
          guruId: guruId,
          isAktif: true,
          createdAt: DateTime.now(),
        );

        await _firestore
            .collection('users')
            .doc(credential.user!.uid)
            .set(user.toFirestore());

        _isLoading = false;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal mengirim email reset password';
      notifyListeners();
      return false;
    }
  }

  Future<List<UserModel>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<bool> updateUserStatus(String uid, bool isAktif) async {
    try {
      await _firestore.collection('users').doc(uid).update({'isAktif': isAktif});
      return true;
    } catch (e) {
      return false;
    }
  }
}