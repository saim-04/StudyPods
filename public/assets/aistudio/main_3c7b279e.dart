import 'package:flutter/material.dart';
import 'colors.dart';
import 'app_data.dart';
import 'login_page.dart';

// App ekhan theke shuru hoy
void main() async {
  // Data load korar age eta lage
  WidgetsFlutterBinding.ensureInitialized();

  // Save kora data load koro (na thakle sample data)
  await loadData();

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

      // Prothome Login page dekhabe
      home: LoginPage(),
    );
  }
}
