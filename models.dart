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
  const Servicio(this.nombre, this.icono);
}

// Deben coincidir con los del backend
const servicios = <Servicio>[
  Servicio('Impresión de Kardex', Icons.print),
  Servicio('Información académica', Icons.school),
  Servicio('Cita para becas', Icons.volunteer_activism),
  Servicio('Reposición de credencial', Icons.badge),
  Servicio('Proceso de titulación', Icons.workspace_premium),
  Servicio('Reinscripciones', Icons.how_to_reg),
];
