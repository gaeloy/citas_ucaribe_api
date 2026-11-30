import 'package:flutter/material.dart';
import '../api_service.dart';
import '../models.dart';
import 'login_screen.dart';
import 'mis_citas_screen.dart';
import 'nueva_cita_screen.dart';

class HomeScreen extends StatelessWidget {
  final Usuario usuario;
  const HomeScreen({super.key, required this.usuario});

  Future<void> _cerrarSesion(BuildContext context) async {
    await Sesion.cerrar();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Citas UniCaribe'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => _cerrarSesion(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: color.primaryContainer,
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text('Hola, ${usuario.nombre}'),
                subtitle: Text('Matrícula ${usuario.matricula}'),
              ),
            ),
            const SizedBox(height: 16),
            Text('¿Qué trámite necesitas?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: GridView.builder(
                itemCount: servicios.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.1,
                ),
                itemBuilder: (_, i) {
                  final s = servicios[i];
                  return Card(
                    elevation: 2,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => NuevaCitaScreen(usuario: usuario, servicio: s)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(s.icono, size: 40, color: color.primary),
                            const SizedBox(height: 8),
                            Text(s.nombre,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.list_alt),
                label: const Text('Mis citas'),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => MisCitasScreen(usuario: usuario))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
