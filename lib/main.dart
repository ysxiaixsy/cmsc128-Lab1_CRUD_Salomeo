import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'theme.dart';

/// Build with `--dart-define=USE_EMULATORS=true` to run the web app against
/// the local Firebase emulators instead of the real `jp-todo` project. Every
/// account and task then lives on this computer only, so signed-in flows can
/// be tested with throwaway accounts. A normal build never sets it.
const bool kUseEmulators = bool.fromEnvironment('USE_EMULATORS');

/// The project an emulator build pretends to be. Firebase's tools treat any
/// project ID starting with "demo-" as local-only, and the API key is fake.
///
/// Why not jp-todo's real settings: on the web, FlutterFire restores a saved
/// sign-in inside Firebase.initializeApp, before the code below can connect
/// to the emulator. If that happens, connecting fails and FlutterFire ignores
/// the error, so Auth would quietly talk to the REAL project. With these
/// settings, a build that missed the emulator can only reach a project that
/// doesn't exist.
const FirebaseOptions _emulatorOptions = FirebaseOptions(
  apiKey: 'demo-api-key',
  appId: '1:000000000000:web:0000000000000000000000',
  messagingSenderId: '000000000000',
  projectId: 'demo-my-tasks',
  authDomain: 'demo-my-tasks.firebaseapp.com',
);

/// Entry point.
///
/// `async` because Firebase must be set up before the first frame is drawn.
/// If runApp ran first, AuthGate could ask Firebase Auth who is signed in
/// before Firebase existed, and crash.
Future<void> main() async {
  // Flutter reaches native Android code over "platform channels".
  // Firebase.initializeApp uses those channels, and they only exist after the
  // binding is initialized. This line is what makes async work legal in main().
  WidgetsFlutterBinding.ensureInitialized();

  // Reads the project settings from the generated firebase_options.dart
  // (gitignored) and sets up the Firebase SDKs for the `jp-todo` project.
  // No network connection opens yet; Auth and Firestore connect on first use.
  // Firebase Auth does restore any saved session from the phone's storage
  // here, which is how AuthGate knows who is signed in on the very first frame.
  await Firebase.initializeApp(
    options: kUseEmulators
        ? _emulatorOptions
        : DefaultFirebaseOptions.currentPlatform,
  );

  if (kUseEmulators) {
    // Must happen before the first Auth or Firestore call. Ports match the
    // "emulators" section of firebase.json.
    await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8181);
  }

  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Tasks',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Signed out -> sign-in screen; signed in -> that user's task list.
      // See AuthGate.
      home: const AuthGate(),
    );
  }
}
