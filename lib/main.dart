import 'package:flutter/material.dart';
import 'pages/login_page.dart';

void main() {
  runApp(const NovuSurgeApp());
}

class NovuSurgeApp extends StatelessWidget {
  const NovuSurgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NovuSurge',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const LoginPage(), // ✅ LOGIN FIRST
    );
  }
}
