import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyDIv3fPuAjzDZYRRDuqfDihtbj6JOsIclI',
      appId: '1:771870404980:android:b20df342983ac7fdbdbc21',
      messagingSenderId: '771870404980', // Corrected
      projectId: 'lifelinkplus-338f0',
      storageBucket: 'lifelinkplus-338f0.firebasestorage.app',
    );
  }
}
