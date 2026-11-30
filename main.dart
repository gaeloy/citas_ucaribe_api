import 'package:flutter/material.dart';
import 'api_service.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() => runApp(const CitasApp());

class CitasApp extends StatelessWidget {
  const CitasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Citas UniCaribe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF00796B),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _revisarSesion();
  }

  Future<void> _revisarSesion() async {
    final matricula = await Sesion.leer();
    Widget destino = const LoginScreen();
    if (matricula != null) {
      try {
        final usuario = await ApiService.obtenerUsuario(matricula);
        destino = HomeScreen(usuario: usuario);
      } catch (_) {
        // sin conexión o usuario inexistente: pedir login
      }
    }
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => destino));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
