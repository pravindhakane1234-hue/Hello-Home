import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/login/login_screen.dart';

void main() {
  runApp(const HelloHomeApp());
}

class HelloHomeApp extends StatefulWidget {
  const HelloHomeApp({super.key});

  static final ValueNotifier<ThemeMode> themeNotifier =
      ValueNotifier(ThemeMode.light);

  @override
  State<HelloHomeApp> createState() => _HelloHomeAppState();
}

class _HelloHomeAppState extends State<HelloHomeApp> {
  @override
  void initState() {
    super.initState();
    HelloHomeApp.themeNotifier.addListener(_onThemeChange);
  }

  @override
  void dispose() {
    HelloHomeApp.themeNotifier.removeListener(_onThemeChange);
    super.dispose();
  }

  void _onThemeChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hello Home',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: HelloHomeApp.themeNotifier.value,
      home: const LoginScreen(),
    );
  }
}
