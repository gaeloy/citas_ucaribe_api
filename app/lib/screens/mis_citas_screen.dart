import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../models.dart';
import '../theme.dart';

class MisCitasScreen extends StatefulWidget {
  final Usuario usuario;
  const MisCitasScreen({super.key, required this.usuario});

  @override
  State<MisCitasScreen> createState() => _MisCitasScreenState();
}

class _MisCitasScreenState extends State<MisCitasScreen> {
  late Future<List<Cita>> _futuro;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _futuro = ApiService.misCitas(widget.usuario.matricula);
  }

  String _formatoFecha(String f) => DateFormat('dd/MM/yyyy').format(DateTime.parse(f));

  Servicio? _servicioDe(String nombre) {
    for (final s in servicios) {
      if (s.nombre == nombre) return s;
    }
    return null;
  }

  Future<void> _cancelar(Cita c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancelar cita'),
        content:
            Text('¿Cancelar "${c.servicio}" del ${_formatoFecha(c.fechaStr)} a las ${c.hora}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Paleta.lleno.fuerte),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService.cancelarCita(c.id, widget.usuario.matricula);
      if (!mounted) return;
      setState(_cargar);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    }
  }

  Widget _vacio(IconData icono, String texto) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 72, color: Paleta.primario.withOpacity(0.35)),
            const SizedBox(height: 12),
            Text(texto, style: const TextStyle(color: Paleta.textoSuave, fontSize: 16)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraDegradada('Mis citas'),
      body: FutureBuilder<List<Cita>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _vacio(Icons.cloud_off_rounded, '${snap.error}');
          }
          final citas = snap.data!;
          if (citas.isEmpty) {
            return _vacio(Icons.event_busy_rounded, 'Aún no tienes citas registradas');
          }
          return RefreshIndicator(
            onRefresh: () async => setState(_cargar),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: citas.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final c = citas[i];
                final fecha = DateTime.parse(c.fechaStr);
                final s = _servicioDe(c.servicio);
                final color = s?.color ?? Paleta.primario;
                final fondo = s?.fondo ?? const Color(0xFFE5E7FF);
                return TarjetaSuave(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 62,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: fondo,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Text(DateFormat('MMM', 'es').format(fecha).toUpperCase(),
                                style: TextStyle(
                                    color: color, fontSize: 12, fontWeight: FontWeight.w700)),
                            Text('${fecha.day}',
                                style: TextStyle(
                                    color: color, fontSize: 26, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.servicio,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: Paleta.texto)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.schedule_rounded,
                                    size: 16, color: Paleta.textoSuave),
                                const SizedBox(width: 4),
                                Text('${c.hora} h',
                                    style: const TextStyle(color: Paleta.textoSuave)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cancelar',
                        icon: Icon(Icons.delete_outline_rounded, color: Paleta.lleno.fuerte),
                        onPressed: () => _cancelar(c),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
