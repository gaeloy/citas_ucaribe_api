import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class ApiException implements Exception {
  final String mensaje;
  ApiException(this.mensaje);
  @override
  String toString() => mensaje;
}

class ApiService {
  // La URL del API se define al compilar/ejecutar, sin tocar el código:
  //   flutter run --dart-define=API_URL=http://192.168.1.50:3000/api
  // Por defecto apunta al emulador de Android (10.0.2.2 = tu computadora).
  static const String baseUrl =
      String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000/api');

  static dynamic _procesar(http.Response r) {
    final cuerpo = r.body.isNotEmpty ? jsonDecode(r.body) : null;
    if (r.statusCode >= 400) {
      throw ApiException(cuerpo is Map && cuerpo['error'] != null
          ? cuerpo['error']
          : 'Error ${r.statusCode}');
    }
    return cuerpo;
  }

  static Future<dynamic> _llamar(Future<http.Response> Function() peticion) async {
    try {
      final r = await peticion().timeout(const Duration(seconds: 60));
      return _procesar(r);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('No se pudo conectar con el servidor');
    }
  }

  static const _json = {'Content-Type': 'application/json'};

  static Future<Usuario> registrarUsuario(String matricula, String nombre, String correo) async {
    final d = await _llamar(() => http.post(Uri.parse('$baseUrl/usuarios'),
        headers: _json,
        body: jsonEncode({'matricula': matricula, 'nombre': nombre, 'correo': correo})));
    return Usuario.fromJson(d);
  }

  static Future<Usuario> obtenerUsuario(String matricula) async {
    final d = await _llamar(() => http.get(Uri.parse('$baseUrl/usuarios/$matricula')));
    return Usuario.fromJson(d);
  }

  /// Devuelve mapa hora -> disponible
  static Future<List<Map<String, dynamic>>> disponibilidad(String fecha) async {
    final d = await _llamar(
        () => http.get(Uri.parse('$baseUrl/citas/disponibilidad?fecha=$fecha')));
    return List<Map<String, dynamic>>.from(d['horarios']);
  }

  static Future<void> crearCita({
    required String matricula,
    required String servicio,
    required String fecha,
    required String hora,
  }) async {
    await _llamar(() => http.post(Uri.parse('$baseUrl/citas'),
        headers: _json,
        body: jsonEncode(
            {'matricula': matricula, 'servicio': servicio, 'fecha': fecha, 'hora': hora})));
  }

  static Future<List<Cita>> misCitas(String matricula) async {
    final d = await _llamar(() => http.get(Uri.parse('$baseUrl/citas?matricula=$matricula')));
    return (d as List).map((e) => Cita.fromJson(e)).toList();
  }

  static Future<void> cancelarCita(String id, String matricula) async {
    await _llamar(() => http.delete(Uri.parse('$baseUrl/citas/$id?matricula=$matricula')));
  }
}

/// Almacenamiento local de la sesión (matrícula)
class Sesion {
  static Future<void> guardar(String matricula) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('matricula', matricula);
  }

  static Future<String?> leer() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('matricula');
  }

  static Future<void> cerrar() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('matricula');
  }
}
