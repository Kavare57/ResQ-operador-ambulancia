import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:resq_operador_ambulancia/providers/auth_provider.dart';
import 'package:resq_operador_ambulancia/screens/login_screen.dart';
import 'package:resq_operador_ambulancia/screens/dashboard_screen.dart';
import 'package:resq_operador_ambulancia/screens/splash_screen.dart';
import 'package:resq_operador_ambulancia/screens/profile_screen.dart';

void main() {
  runApp(const MyApp());
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'ResQ - Operador Ambulancia',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepOrange,
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        home: const SplashScreen(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/dashboard': (context) => const DashboardScreen(),
          '/splash': (context) => const SplashScreen(),
          '/profile': (context) => const ProfileScreen(),
        },
      ),
    );
  }
}

