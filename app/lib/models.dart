import 'package:flutter/material.dart';

class Usuario {
  final String matricula;
  final String nombre;
  final String correo;
  Usuario({required this.matricula, required this.nombre, required this.correo});

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        matricula: j['matricula'],
        nombre: j['nombre'],
        correo: j['correo'],
      );
}

class Cita {
  final String id;
  final String servicio;
  final String fechaStr; // AAAA-MM-DD
  final String hora; // HH:mm
  Cita({required this.id, required this.servicio, required this.fechaStr, required this.hora});

  factory Cita.fromJson(Map<String, dynamic> j) => Cita(
        id: j['_id'],
        servicio: j['servicio'],
        fechaStr: j['fechaStr'],
        hora: j['hora'],
      );
}

class Servicio {
  final String nombre;
  final IconData icono;
  final Color color;
  final Color fondo;
  const Servicio(this.nombre, this.icono, this.color, this.fondo);
}

// Los nombres deben coincidir con los del backend
const servicios = <Servicio>[
  Servicio('Impresión de Kardex', Icons.print_rounded, Color(0xFF4F46E5), Color(0xFFE5E7FF)),
  Servicio('Información académica', Icons.school_rounded, Color(0xFF0D9488), Color(0xFFD8F5F1)),
  Servicio('Cita para becas', Icons.volunteer_activism_rounded, Color(0xFFDB2777), Color(0xFFFCE4F0)),
  Servicio('Reposición de credencial', Icons.badge_rounded, Color(0xFFD97706), Color(0xFFFEF0D2)),
  Servicio('Proceso de titulación', Icons.workspace_premium_rounded, Color(0xFF7C3AED), Color(0xFFEDE4FE)),
  Servicio('Reinscripciones', Icons.how_to_reg_rounded, Color(0xFF0284C7), Color(0xFFDCF0FC)),
];
