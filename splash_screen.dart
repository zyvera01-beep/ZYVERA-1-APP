import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'welcome_screen.dart'; // WelcomeScreen import lazmi karein

class SplashScreen extends StatefulWidget {
  final bool isFirstTime; // main.dart se data lene ke liye
  const SplashScreen({super.key, required this.isFirstTime});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    // 3 second ka delay
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        // Yahan logic check hoga: Welcome Screen ya Home Screen?
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                widget.isFirstTime ? const WelcomeScreen() : const HomeScreen(),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117), // Dark Theme
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Standard size logo
            Image.asset(
              'assets/images/logo.png',
              height: 180,
              fit: BoxFit.contain,
              errorBuilder: (c, e, s) => const Icon(
                Icons.flash_on,
                size: 100,
                color: Colors.cyanAccent,
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              "PixSpark",
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 50),
            // Loading Animation
            const CircularProgressIndicator(
              color: Colors.cyanAccent,
              strokeWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
}
