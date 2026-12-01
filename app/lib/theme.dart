import 'package:flutter/material.dart';

/// Nivel de ocupación (color fuerte + fondo suave + etiqueta)
class Nivel {
  final Color fuerte;
  final Color fondo;
  final String etiqueta;
  const Nivel(this.fuerte, this.fondo, this.etiqueta);
}

class Paleta {
  // Marca
  static const primario = Color(0xFF4338CA); // índigo
  static const primarioOscuro = Color(0xFF312E81);
  static const secundario = Color(0xFF0D9488); // turquesa
  static const fondo = Color(0xFFF4F5FB);
  static const texto = Color(0xFF1E1B4B);
  static const textoSuave = Color(0xFF6B7280);

  static const degradado = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primarioOscuro, primario, Color(0xFF0E7490)],
  );

  // Ocupación de horarios
  static const libre = Nivel(Color(0xFF16A34A), Color(0xFFE3F6EA), 'Libre');
  static const medio = Nivel(Color(0xFFD97706), Color(0xFFFEF1CF), 'Medio');
  static const alto = Nivel(Color(0xFFEA580C), Color(0xFFFFE4D2), 'Muy ocupado');
  static const lleno = Nivel(Color(0xFFDC2626), Color(0xFFFDE0E0), 'Lleno');
  static const cerrado = Nivel(Color(0xFF9CA3AF), Color(0xFFEEF0F5), 'No disponible');
}

/// Nivel según cuántos bloques hay libres y ocupados
Nivel nivelOcupacion(int libres, int ocupadas) {
  final total = libres + ocupadas;
  if (total == 0) return Paleta.cerrado;
  if (libres == 0) return Paleta.lleno;
  final r = ocupadas / total;
  if (r < 0.34) return Paleta.libre;
  if (r < 0.67) return Paleta.medio;
  return Paleta.alto;
}

ThemeData construirTema() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Paleta.primario,
    brightness: Brightness.light,
  ).copyWith(
    primary: Paleta.primario,
    secondary: Paleta.secundario,
    surface: Colors.white,
  );

  OutlineInputBorder borde(Color c, [double w = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Paleta.fondo,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: borde(const Color(0xFFD9DCEB)),
      enabledBorder: borde(const Color(0xFFD9DCEB)),
      focusedBorder: borde(Paleta.primario, 2),
      errorBorder: borde(const Color(0xFFDC2626)),
      focusedErrorBorder: borde(const Color(0xFFDC2626), 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Paleta.primario,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Paleta.texto,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// AppBar con degradado de la marca
AppBar barraDegradada(String titulo, {List<Widget>? actions}) => AppBar(
      title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
      foregroundColor: Colors.white,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: actions,
      flexibleSpace: Container(decoration: const BoxDecoration(gradient: Paleta.degradado)),
    );

/// Tarjeta blanca con sombra suave
class TarjetaSuave extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const TarjetaSuave({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x1A312E81), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Fondo con degradado para pantallas de acceso
class FondoDegradado extends StatelessWidget {
  final Widget child;
  const FondoDegradado({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      Container(decoration: const BoxDecoration(gradient: Paleta.degradado), child: child);
}

/// Hora actual en Cancún (UTC-5, sin horario de verano) como fecha "ingenua" en UTC
DateTime ahoraCancun() => DateTime.now().toUtc().subtract(const Duration(hours: 5));
