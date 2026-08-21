import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:looli/providers/player_provider.dart';
import 'package:looli/screens/auth/auth_gate.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    ChangeNotifierProvider(
      create: (_) => PlayerProvider(),
      child: const LooliApp(),
    ),
  );
}

class LooliApp extends StatelessWidget {
  const LooliApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Looli',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF39FF14),
          brightness: Brightness.dark,
        ),
      ),
      home: const AuthGate(),
    );
  }
}
