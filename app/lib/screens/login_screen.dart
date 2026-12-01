import 'package:flutter/material.dart';
import '../api_service.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'registro_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _matriculaCtrl = TextEditingController();
  bool _cargando = false;

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final usuario = await ApiService.obtenerUsuario(_matriculaCtrl.text.trim());
      await Sesion.guardar(usuario.matricula);
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomeScreen(usuario: usuario)));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  void dispose() {
    _matriculaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoDegradado(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.35), width: 2),
                      ),
                      child: const Icon(Icons.event_available_rounded,
                          size: 52, color: Colors.white),
                    ),
                    const SizedBox(height: 18),
                    const Text('Citas UniCaribe',
                        style: TextStyle(
                            color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Universidad del Caribe',
                        style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 15)),
                    const SizedBox(height: 28),
                    TarjetaSuave(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const Text('Inicia sesión',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Paleta.texto)),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _matriculaCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 9,
                              decoration: const InputDecoration(
                                  labelText: 'Matrícula',
                                  prefixIcon: Icon(Icons.badge_outlined)),
                              validator: (v) {
                                final t = (v ?? '').trim();
                                if (t.isEmpty) return 'Ingresa tu matrícula';
                                if (!RegExp(r'^\d{8,9}$').hasMatch(t)) {
                                  return 'Debe tener 8 o 9 dígitos';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: FilledButton(
                                onPressed: _cargando ? null : _entrar,
                                child: _cargando
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2, color: Colors.white))
                                    : const Text('Entrar'),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => const RegistroScreen())),
                              child: const Text('¿Primera vez? Regístrate'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
