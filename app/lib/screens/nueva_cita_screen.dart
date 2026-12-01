import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../models.dart';
import '../theme.dart';
import 'mis_citas_screen.dart';

typedef Horarios = List<Map<String, dynamic>>;

const _diasMaximos = 60; // igual que antes: se puede agendar hasta 60 días adelante

String _clave(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String _capitalizar(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// ¿El bloque ya pasó? (comparado con la hora de Cancún)
bool _esPasado(DateTime dia, String hora, DateTime ahoraCun) {
  final p = hora.split(':');
  final inicio = DateTime.utc(dia.year, dia.month, dia.day, int.parse(p[0]), int.parse(p[1]));
  return !inicio.isAfter(ahoraCun);
}

class _Conteo {
  final int libres;
  final int ocupadas;
  const _Conteo(this.libres, this.ocupadas);
  int get total => libres + ocupadas;
  Nivel get nivel => nivelOcupacion(libres, ocupadas);
}

_Conteo _contar(DateTime dia, Iterable<Map<String, dynamic>> horarios) {
  final ahora = ahoraCancun();
  var libres = 0, ocupadas = 0;
  for (final h in horarios) {
    if (h['disponible'] as bool) {
      libres++;
    } else if (!_esPasado(dia, h['hora'] as String, ahora)) {
      ocupadas++; // no disponible y todavía no pasa = ocupado
    }
  }
  return _Conteo(libres, ocupadas);
}

// ============================================================
//  Pantalla: calendario a pantalla completa
// ============================================================
class NuevaCitaScreen extends StatefulWidget {
  final Usuario usuario;
  final Servicio servicio;
  const NuevaCitaScreen({super.key, required this.usuario, required this.servicio});

  @override
  State<NuevaCitaScreen> createState() => _NuevaCitaScreenState();
}

class _NuevaCitaScreenState extends State<NuevaCitaScreen> {
  late DateTime _mes; // primer día del mes mostrado
  final Map<String, Horarios> _cache = {};
  final Set<String> _cargando = {};
  bool _errorMostrado = false;

  DateTime get _hoy {
    final a = ahoraCancun();
    return DateTime.utc(a.year, a.month, a.day);
  }

  @override
  void initState() {
    super.initState();
    _mes = DateTime.utc(_hoy.year, _hoy.month, 1);
    _cargarMes();
  }

  bool _reservable(DateTime d) =>
      d.weekday <= DateTime.friday &&
      !d.isBefore(_hoy) &&
      !d.isAfter(_hoy.add(const Duration(days: _diasMaximos)));

  void _mensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  /// Carga la disponibilidad de cada día hábil del mes (con pocas peticiones a la vez)
  Future<void> _cargarMes() async {
    final fin = DateTime.utc(_mes.year, _mes.month + 1, 0);
    final dias = <DateTime>[];
    for (var d = _mes; !d.isAfter(fin); d = d.add(const Duration(days: 1))) {
      final k = _clave(d);
      if (_reservable(d) && !_cache.containsKey(k) && !_cargando.contains(k)) dias.add(d);
    }
    var i = 0;
    Future<void> trabajador() async {
      while (i < dias.length) {
        final d = dias[i++];
        await _cargarDia(d);
      }
    }

    await Future.wait(List.generate(6, (_) => trabajador()));
  }

  Future<Horarios?> _cargarDia(DateTime d) async {
    final k = _clave(d);
    if (_cache.containsKey(k)) return _cache[k];
    if (mounted) setState(() => _cargando.add(k));
    try {
      final h = await ApiService.disponibilidad(k);
      if (mounted) setState(() => _cache[k] = h);
      return h;
    } on ApiException catch (e) {
      if (!_errorMostrado) {
        _errorMostrado = true;
        _mensaje(e.mensaje);
      }
      return null;
    } finally {
      if (mounted) setState(() => _cargando.remove(k));
    }
  }

  void _cambiarMes(int delta) {
    setState(() => _mes = DateTime.utc(_mes.year, _mes.month + delta, 1));
    _cargarMes();
  }

  bool get _puedeRetroceder => _mes.isAfter(DateTime.utc(_hoy.year, _hoy.month, 1));
  bool get _puedeAvanzar =>
      DateTime.utc(_mes.year, _mes.month + 1, 1)
          .isBefore(_hoy.add(const Duration(days: _diasMaximos + 1)));

  Future<void> _abrirDia(DateTime dia) async {
    final k = _clave(dia);
    if (_cargando.contains(k)) return;
    final horarios = _cache[k] ?? await _cargarDia(dia);
    if (horarios == null || !mounted) return;
    if (horarios.isEmpty) return _mensaje('No hay horarios disponibles para este día');

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _HojaHorarios(
        usuario: widget.usuario,
        servicio: widget.servicio,
        dia: dia,
        horarios: horarios,
        onActualizar: (h) {
          if (mounted) setState(() => _cache[k] = h);
        },
      ),
    );
    if (ok == true && mounted) {
      _mensaje('¡Cita registrada!');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MisCitasScreen(usuario: widget.usuario)),
      );
    }
  }

  List<List<DateTime?>> _semanas() {
    final ultimo = DateTime.utc(_mes.year, _mes.month + 1, 0);
    var lunes = _mes.subtract(Duration(days: _mes.weekday - 1));
    final semanas = <List<DateTime?>>[];
    while (!lunes.isAfter(ultimo)) {
      final fila = List<DateTime?>.generate(5, (i) {
        final d = lunes.add(Duration(days: i));
        return d.month == _mes.month ? d : null;
      });
      if (fila.any((d) => d != null)) semanas.add(fila);
      lunes = lunes.add(const Duration(days: 7));
    }
    return semanas;
  }

  @override
  Widget build(BuildContext context) {
    final semanas = _semanas();
    final titulo = _capitalizar(DateFormat('MMMM yyyy', 'es').format(_mes));
    return Scaffold(
      body: Column(
        children: [
          // ---------- Encabezado ----------
          Container(
            decoration: const BoxDecoration(
              gradient: Paleta.degradado,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: const EdgeInsets.only(bottom: 14),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Icon(widget.servicio.icono, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(widget.servicio.nombre,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Mes anterior',
                        icon: const Icon(Icons.chevron_left_rounded, size: 32),
                        color: Colors.white,
                        disabledColor: Colors.white30,
                        onPressed: _puedeRetroceder ? () => _cambiarMes(-1) : null,
                      ),
                      Expanded(
                        child: Text(titulo,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                      ),
                      IconButton(
                        tooltip: 'Mes siguiente',
                        icon: const Icon(Icons.chevron_right_rounded, size: 32),
                        color: Colors.white,
                        disabledColor: Colors.white30,
                        onPressed: _puedeAvanzar ? () => _cambiarMes(1) : null,
                      ),
                    ],
                  ),
                  Text('Lunes a viernes · 9:00 a 17:00 · Toca un día para ver horarios',
                      style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12)),
                ],
              ),
            ),
          ),

          // ---------- Calendario (ocupa toda la pantalla restante) ----------
          Expanded(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final d in const ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE'])
                          Expanded(
                            child: Center(
                              child: Text(d,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      letterSpacing: 0.6,
                                      color: Paleta.textoSuave)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Column(
                        children: [
                          for (final semana in semanas)
                            Expanded(
                              child: Row(
                                children: [
                                  for (final dia in semana)
                                    Expanded(child: _celda(dia)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _Leyenda(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _celda(DateTime? dia) {
    if (dia == null) return const SizedBox.shrink();
    final k = _clave(dia);
    final habilitado = _reservable(dia);
    final horarios = _cache[k];
    return _CeldaDia(
      dia: dia,
      esHoy: dia == _hoy,
      habilitado: habilitado,
      cargando: habilitado && _cargando.contains(k),
      conteo: habilitado && horarios != null ? _contar(dia, horarios) : null,
      onTap: habilitado ? () => _abrirDia(dia) : null,
    );
  }
}

// ============================================================
//  Celda de un día (color según ocupación)
// ============================================================
class _CeldaDia extends StatelessWidget {
  final DateTime dia;
  final bool esHoy;
  final bool habilitado;
  final bool cargando;
  final _Conteo? conteo;
  final VoidCallback? onTap;
  const _CeldaDia({
    required this.dia,
    required this.esHoy,
    required this.habilitado,
    required this.cargando,
    required this.conteo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nivel = conteo?.nivel;
    final Color fondo;
    final Color fuerte;
    if (!habilitado) {
      fondo = Colors.transparent;
      fuerte = Paleta.cerrado.fuerte.withOpacity(0.55);
    } else if (nivel != null) {
      fondo = nivel.fondo;
      fuerte = nivel.fuerte;
    } else {
      fondo = Colors.white;
      fuerte = Paleta.textoSuave;
    }

    Widget detalle = const SizedBox(height: 14);
    if (habilitado && cargando) {
      detalle = const SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (habilitado && conteo != null && conteo!.total > 0) {
      final c = conteo!;
      detalle = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // barra de ocupación
          Container(
            width: 46,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(3),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (c.ocupadas / c.total).clamp(0.06, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: fuerte,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(c.libres == 0 ? 'Lleno' : '${c.libres} libres',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fuerte)),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: fondo,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: esHoy
                  ? Border.all(color: Paleta.primario, width: 2.5)
                  : (habilitado ? Border.all(color: fuerte.withOpacity(0.35)) : null),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${dia.day}',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: habilitado ? Paleta.texto : fuerte)),
                      const SizedBox(height: 4),
                      detalle,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
//  Leyenda de colores
// ============================================================
class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    const niveles = [Paleta.libre, Paleta.medio, Paleta.alto, Paleta.lleno];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          for (final n in niveles)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: n.fuerte, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(n.etiqueta, style: const TextStyle(fontSize: 12, color: Paleta.texto)),
              ],
            ),
        ],
      ),
    );
  }
}

// ============================================================
//  Hoja inferior con los horarios del día (bloques de 15 min)
// ============================================================
class _HojaHorarios extends StatefulWidget {
  final Usuario usuario;
  final Servicio servicio;
  final DateTime dia;
  final Horarios horarios;
  final void Function(Horarios) onActualizar;
  const _HojaHorarios({
    required this.usuario,
    required this.servicio,
    required this.dia,
    required this.horarios,
    required this.onActualizar,
  });

  @override
  State<_HojaHorarios> createState() => _HojaHorariosState();
}

class _HojaHorariosState extends State<_HojaHorarios> {
  late Horarios _horarios;
  String? _seleccion;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _horarios = widget.horarios;
  }

  Future<void> _confirmar() async {
    if (_seleccion == null) {
      setState(() => _error = 'Selecciona un horario');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    final fecha = _clave(widget.dia);
    try {
      await ApiService.crearCita(
        matricula: widget.usuario.matricula,
        servicio: widget.servicio.nombre,
        fecha: fecha,
        hora: _seleccion!,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.mensaje);
      // Si el horario se ocupó, refrescar disponibilidad
      try {
        final h = await ApiService.disponibilidad(fecha);
        if (mounted) {
          setState(() {
            _horarios = h;
            _seleccion = null;
          });
          widget.onActualizar(h);
        }
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ahora = ahoraCancun();
    final porHora = <String, Horarios>{};
    for (final h in _horarios) {
      porHora.putIfAbsent((h['hora'] as String).substring(0, 2), () => []).add(h);
    }
    final dia = _capitalizar(DateFormat("EEEE d 'de' MMMM", 'es').format(widget.dia));

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
      decoration: const BoxDecoration(
        color: Paleta.fondo,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD0E3),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: widget.servicio.fondo,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(widget.servicio.icono, color: widget.servicio.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dia,
                          style: const TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w800, color: Paleta.texto)),
                      Text(widget.servicio.nombre,
                          style: const TextStyle(color: Paleta.textoSuave, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: _LeyendaBloques(),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              children: [
                for (final e in porHora.entries) _filaHora(e.key, e.value, ahora),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded, size: 18, color: Paleta.lleno.fuerte),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(_error!,
                        style: TextStyle(color: Paleta.lleno.fuerte, fontSize: 13)),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _guardando ? null : _confirmar,
                  child: _guardando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_seleccion == null
                          ? 'Selecciona un horario'
                          : 'Confirmar cita a las $_seleccion'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaHora(String hora, Horarios bloques, DateTime ahora) {
    final c = _contar(widget.dia, bloques);
    final nivel = c.nivel;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
      decoration: BoxDecoration(
        color: nivel.fondo,
        borderRadius: BorderRadius.circular(18),
        border: Border(left: BorderSide(color: nivel.fuerte, width: 5)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$hora:00',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15, color: Paleta.texto)),
                Text(c.total == 0 ? 'Pasó' : '${c.ocupadas}/${c.total} ocup.',
                    style: TextStyle(
                        fontSize: 10.5, fontWeight: FontWeight.w700, color: nivel.fuerte)),
              ],
            ),
          ),
          for (final b in bloques) Expanded(child: _bloque(b, ahora)),
        ],
      ),
    );
  }

  Widget _bloque(Map<String, dynamic> b, DateTime ahora) {
    final hora = b['hora'] as String;
    final disponible = b['disponible'] as bool;
    final pasado = _esPasado(widget.dia, hora, ahora);
    final seleccionado = _seleccion == hora;

    Color fondo, texto, borde;
    var tachado = false;
    if (seleccionado) {
      fondo = Paleta.primario;
      texto = Colors.white;
      borde = Paleta.primario;
    } else if (disponible) {
      fondo = Colors.white;
      texto = Paleta.libre.fuerte;
      borde = Paleta.libre.fuerte;
    } else if (pasado) {
      fondo = Paleta.cerrado.fondo;
      texto = Paleta.cerrado.fuerte;
      borde = Colors.transparent;
    } else {
      fondo = Paleta.lleno.fondo;
      texto = Paleta.lleno.fuerte;
      borde = Paleta.lleno.fuerte.withOpacity(0.5);
      tachado = true;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: fondo,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: disponible && !_guardando
              ? () => setState(() {
                    _seleccion = hora;
                    _error = null;
                  })
              : null,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borde, width: 1.3),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(hora,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: texto,
                    decoration: tachado ? TextDecoration.lineThrough : null,
                  )),
            ),
          ),
        ),
      ),
    );
  }
}

class _LeyendaBloques extends StatelessWidget {
  const _LeyendaBloques();

  @override
  Widget build(BuildContext context) {
    Widget item(Color fondo, Color borde, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: fondo,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: borde, width: 1.3),
              ),
            ),
            const SizedBox(width: 5),
            Text(t, style: const TextStyle(fontSize: 12, color: Paleta.texto)),
          ],
        );
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        item(Colors.white, Paleta.libre.fuerte, 'Disponible'),
        item(Paleta.lleno.fondo, Paleta.lleno.fuerte, 'Ocupado'),
        item(Paleta.primario, Paleta.primario, 'Elegido'),
      ],
    );
  }
}
