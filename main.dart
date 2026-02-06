import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'splash_screen.dart';
// Note: Yahan se Welcome aur Home ke imports hata diye hain kyunki wo Splash mein use ho rahe hain

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase Initialize
  await Supabase.initialize(
    url: 'https://xptyhuoamnwwktjbtbkd.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhwdHlodW9hbW53d2t0amJ0YmtkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc4NTU4MzAsImV4cCI6MjA4MzQzMTgzMH0.lZdmqzOqaJMgQUxmIiEBauYOf3FG7tduuDMbqb0VPFY',
  );

  // Check if it's the first time
  final prefs = await SharedPreferences.getInstance();
  final bool isFirstTime = prefs.getBool('isFirstTime') ?? true;

  runApp(MyApp(isFirstTime: isFirstTime));
}

class MyApp extends StatelessWidget {
  final bool isFirstTime;
  const MyApp({super.key, required this.isFirstTime});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PixSpark',
      // Sirf SplashScreen ko load karein, wo khud decide karega kahan jana hai
      home: SplashScreen(isFirstTime: isFirstTime),
    );
  }
}
