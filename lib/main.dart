import 'package:flutter/material.dart';

import 'screens/home_page.dart';

void main() {
  runApp(const SnapSpendApp());
}

class SnapSpendApp extends StatelessWidget {
  const SnapSpendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SnapSpend Lite',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
