import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';  // Import Firebase Core
import 'package:firebase_auth/firebase_auth.dart';  // Thêm: Import cho User và FirebaseAuth
import 'firebase_options.dart';  // Tự động từ flutterfire configure
import 'screens/login_page.dart';  // Trang login
import 'screens/my_notes_screen.dart';  // Trang notes

void main() async {
  WidgetsFlutterBinding.ensureInitialized();  // Bind trước init Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,  // Config từ flutterfire
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Notes',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const AuthWrapper(),  // Wrapper check auth state
    );
  }
}

// Wrapper check auth state
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),  // Stream theo dõi login state
      builder: (context, snapshot) {
        // Waiting state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),  // Loading spinner
          );
        }
        // Đã login
        if (snapshot.hasData) {
          return const MyNotesScreen();  // Chuyển sang Notes
        }
        // Chưa login
        return const LoginPage();  // Chuyển sang Login
      },
    );
  }
}