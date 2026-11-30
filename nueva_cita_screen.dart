import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../models.dart';
import 'mis_citas_screen.dart';

class NuevaCitaScreen extends StatefulWidget {
  final Usuario usuario;
  final Servicio servicio;
  const NuevaCitaScreen({super.key, required this.usuario, required this.servicio});

  @override
  State<NuevaCitaScreen> createState() => _NuevaCitaScreenState();
}

class _NuevaCitaScreenState extends State<NuevaCitaScreen> {
  DateTime? _fecha;
  String? _horaSeleccionada;
  List<Map<String, dynamic>> _horarios = [];
  bool _cargandoHorarios = false;
  bool _guardando = false;

  String get _fechaStr => DateFormat('yyyy-MM-dd').format(_fecha!);

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _siguienteDiaHabil(hoy),
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: 60)),
      // Condicional: solo lunes a viernes
      selectableDayPredicate: (d) => d.weekday != DateTime.saturday && d.weekday != DateTime.sunday,
    );
    if (elegida == null) return;
    setState(() {
      _fecha = elegida;
      _horaSeleccionada = null;
      _horarios = [];
      _cargandoHorarios = true;
    });
    try {
      final h = await ApiService.disponibilidad(_fechaStr);
      if (!mounted) return;
      setState(() => _horarios = h);
    } on ApiException catch (e) {
      _mensaje(e.mensaje);
    } finally {
      if (mounted) setState(() => _cargandoHorarios = false);
    }
  }

  DateTime _siguienteDiaHabil(DateTime d) {
    while (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _confirmar() async {
    // Validaciones locales
    if (_fecha == null) return _mensaje('Selecciona una fecha');
    if (_horaSeleccionada == null) return _mensaje('Selecciona un horario');

    setState(() => _guardando = true);
    try {
      await ApiService.crearCita(
        matricula: widget.usuario.matricula,
        servicio: widget.servicio.nombre,
        fecha: _fechaStr,
        hora: _horaSeleccionada!,
      );
      if (!mounted) return;
      _mensaje('¡Cita registrada!');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MisCitasScreen(usuario: widget.usuario)),
      );
    } on ApiException catch (e) {
      _mensaje(e.mensaje);
      // Si el horario se ocupó, refrescar disponibilidad
      if (_fecha != null) {
        try {
          final h = await ApiService.disponibilidad(_fechaStr);
          if (mounted) setState(() { _horarios = h; _horaSeleccionada = null; });
        } catch (_) {}
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Agendar cita')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(widget.servicio.icono, color: color.primary),
              title: Text(widget.servicio.nombre),
              subtitle: const Text('Servicio seleccionado'),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_month),
            label: Text(_fecha == null
                ? 'Elegir fecha'
                : DateFormat('dd/MM/yyyy').format(_fecha!)),
            onPressed: _elegirFecha,
          ),
          const SizedBox(height: 16),
          if (_cargandoHorarios)
            const Center(child: CircularProgressIndicator())
          else if (_fecha != null && _horarios.isEmpty)
            const Text('No hay horarios disponibles para este día')
          else if (_horarios.isNotEmpty) ...[
            Text('Horarios (bloques de 15 min)', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _horarios.map((h) {
                final disponible = h['disponible'] as bool;
                final hora = h['hora'] as String;
                return ChoiceChip(
                  label: Text(hora),
                  selected: _horaSeleccionada == hora,
                  onSelected: disponible ? (_) => setState(() => _horaSeleccionada = hora) : null,
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _guardando ? null : _confirmar,
              child: _guardando
                  ? const SizedBox(
                      width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Confirmar cita'),
            ),
          ),
        ],
      ),
    );
  }
}
