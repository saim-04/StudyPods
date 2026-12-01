import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'colors.dart';
import 'app_data.dart';
import 'firebase_options.dart';
import 'home_page.dart';
import 'login_page.dart';

// App ekhan theke shuru hoy
void main() async {
  // Data load korar age eta lage
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialize koro (error holeo app UI jate crash na kore)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await loadData();
  } catch (e) {
    debugPrint('Firebase startup warning: $e');
  }

  runApp(StudyPodsApp());
}

class StudyPodsApp extends StatelessWidget {
  const StudyPodsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyPods',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: primaryColor),

      // Login kora thakle HomePage, na thakle LoginPage
      home: currentUser != null ? HomePage() : LoginPage(),
    );
  }
}
