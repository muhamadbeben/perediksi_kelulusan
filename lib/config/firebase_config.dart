import 'package:firebase_core/firebase_core.dart';

class FirebaseConfig {
  static const FirebaseOptions firebaseOptions = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'khoirul-huda-pesantren',
    storageBucket: 'khoirul-huda-pesantren.appspot.com',
    authDomain: 'khoirul-huda-pesantren.firebaseapp.com',
  );

  // Koleksi Firestore
  static const String usersCollection = 'users';
  static const String santriCollection = 'santri';
  static const String nilaiCollection = 'nilai';
  static const String prediksiCollection = 'prediksi';
  static const String raporCollection = 'rapor';
  static const String jadwalCollection = 'jadwal_pelajaran';

}
