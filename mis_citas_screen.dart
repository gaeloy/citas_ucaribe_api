import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../models.dart';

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

  String _formatoFecha(String f) =>
      DateFormat('dd/MM/yyyy').format(DateTime.parse(f));

  Future<void> _cancelar(Cita c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancelar cita'),
        content: Text('¿Cancelar "${c.servicio}" del ${_formatoFecha(c.fechaStr)} a las ${c.hora}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sí, cancelar')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis citas')),
      body: FutureBuilder<List<Cita>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('${snap.error}'));
          }
          final citas = snap.data!;
          if (citas.isEmpty) {
            return const Center(child: Text('Aún no tienes citas registradas'));
          }
          return RefreshIndicator(
            onRefresh: () async => setState(_cargar),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: citas.length,
              itemBuilder: (_, i) {
                final c = citas[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.event),
                    title: Text(c.servicio),
                    subtitle: Text('${_formatoFecha(c.fechaStr)} · ${c.hora}'),
                    trailing: IconButton(
                      tooltip: 'Cancelar',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _cancelar(c),
                    ),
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
