require('dotenv').config();
const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');
const { Usuario, Cita } = require('./models');

const app = express();

// CORS: por defecto abierto (desarrollo). En producción define CORS_ORIGIN
// con una o varias URLs separadas por coma.
const origenes = process.env.CORS_ORIGIN
  ? process.env.CORS_ORIGIN.split(',').map((o) => o.trim())
  : '*';
app.use(cors({ origin: origenes }));
app.use(express.json({ limit: '100kb' }));

// ---------- Configuración ----------
const SERVICIOS = [
  'Impresión de Kardex',
  'Información académica',
  'Cita para becas',
  'Reposición de credencial',
  'Proceso de titulación',
  'Reinscripciones',
];
const MATRICULA_RE = /^\d{8,9}$/; // ajusta al formato real de matrícula
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const FECHA_RE = /^\d{4}-\d{2}-\d{2}$/;
const HORA_INICIO = 9; // 09:00
const HORA_FIN = 17; // última cita 16:45
const TZ = '-05:00'; // Cancún (UTC-5, sin horario de verano)

const HORARIOS = [];
for (let h = HORA_INICIO; h < HORA_FIN; h++) {
  for (const m of ['00', '15', '30', '45']) {
    HORARIOS.push(`${String(h).padStart(2, '0')}:${m}`);
  }
}

// ---------- Utilidades ----------
const instante = (fechaStr, hora) => new Date(`${fechaStr}T${hora}:00${TZ}`);

function fechaValida(fechaStr) {
  if (!FECHA_RE.test(fechaStr)) return false;
  return !isNaN(new Date(`${fechaStr}T12:00:00Z`).getTime());
}

function esFinDeSemana(fechaStr) {
  const dia = new Date(`${fechaStr}T12:00:00Z`).getUTCDay();
  return dia === 0 || dia === 6;
}

const error = (res, code, msg) => res.status(code).json({ error: msg });

// ---------- Salud del servicio ----------
app.get('/api/health', (_req, res) =>
  res.json({ ok: true, db: mongoose.connection.readyState === 1 })
);

// ---------- Servicios ----------
app.get('/api/servicios', (_req, res) => res.json(SERVICIOS));

// ---------- Usuarios ----------
app.post('/api/usuarios', async (req, res) => {
  try {
    const matricula = String(req.body.matricula || '').trim();
    const nombre = String(req.body.nombre || '').trim();
    const correo = String(req.body.correo || '').trim();

    if (!MATRICULA_RE.test(matricula))
      return error(res, 400, 'La matrícula debe tener 8 o 9 dígitos');
    if (nombre.length < 3) return error(res, 400, 'Escribe tu nombre completo');
    if (!EMAIL_RE.test(correo)) return error(res, 400, 'Correo no válido');

    if (await Usuario.findOne({ matricula }))
      return error(res, 409, 'Esa matrícula ya está registrada');

    const usuario = await Usuario.create({ matricula, nombre, correo });
    res.status(201).json(usuario);
  } catch (e) {
    console.error(e);
    error(res, 500, 'Error del servidor');
  }
});

app.get('/api/usuarios/:matricula', async (req, res) => {
  try {
    const usuario = await Usuario.findOne({ matricula: req.params.matricula });
    if (!usuario) return error(res, 404, 'El usuario no está registrado');
    res.json(usuario);
  } catch (e) {
    console.error(e);
    error(res, 500, 'Error del servidor');
  }
});

// ---------- Citas ----------
// Disponibilidad de un día: GET /api/citas/disponibilidad?fecha=2026-12-01
app.get('/api/citas/disponibilidad', async (req, res) => {
  try {
    const fecha = String(req.query.fecha || '');
    if (!fechaValida(fecha)) return error(res, 400, 'Fecha no válida (AAAA-MM-DD)');
    if (esFinDeSemana(fecha))
      return res.json({ fecha, horarios: [], mensaje: 'No hay atención en fin de semana' });

    const ocupadas = new Set(
      (await Cita.find({ fechaStr: fecha }, 'hora')).map((c) => c.hora)
    );
    const ahora = new Date();
    const horarios = HORARIOS.map((hora) => ({
      hora,
      disponible: !ocupadas.has(hora) && instante(fecha, hora) > ahora,
    }));
    res.json({ fecha, horarios });
  } catch (e) {
    console.error(e);
    error(res, 500, 'Error del servidor');
  }
});

app.post('/api/citas', async (req, res) => {
  try {
    const matricula = String(req.body.matricula || '').trim();
    const servicio = String(req.body.servicio || '').trim();
    const fecha = String(req.body.fecha || '').trim();
    const hora = String(req.body.hora || '').trim();

    if (!matricula || !servicio || !fecha || !hora)
      return error(res, 400, 'Faltan datos de la cita');

    // Validación 1: el usuario debe existir
    if (!(await Usuario.findOne({ matricula })))
      return error(res, 404, 'El usuario no está registrado');

    if (!SERVICIOS.includes(servicio)) return error(res, 400, 'Servicio no válido');
    if (!fechaValida(fecha)) return error(res, 400, 'Fecha no válida');
    if (esFinDeSemana(fecha)) return error(res, 400, 'No hay atención en fin de semana');
    if (!HORARIOS.includes(hora))
      return error(res, 400, 'Horario no válido (bloques de 15 min, 09:00 a 16:45)');

    const cuando = instante(fecha, hora);
    if (cuando <= new Date()) return error(res, 400, 'La fecha ya pasó');

    // Validación 2: 1 cita por cada 15 minutos
    // (el índice único sobre "fecha" lo garantiza aunque lleguen dos peticiones a la vez)
    try {
      const cita = await Cita.create({ matricula, servicio, fecha: cuando, fechaStr: fecha, hora });
      res.status(201).json(cita);
    } catch (e) {
      if (e.code === 11000) return error(res, 409, 'Ese horario ya está ocupado');
      throw e;
    }
  } catch (e) {
    console.error(e);
    error(res, 500, 'Error del servidor');
  }
});

app.get('/api/citas', async (req, res) => {
  try {
    const matricula = String(req.query.matricula || '').trim();
    if (!matricula) return error(res, 400, 'Falta la matrícula');
    const citas = await Cita.find({ matricula }).sort({ fecha: 1 });
    res.json(citas);
  } catch (e) {
    console.error(e);
    error(res, 500, 'Error del servidor');
  }
});

app.delete('/api/citas/:id', async (req, res) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) return error(res, 400, 'ID no válido');
    const filtro = { _id: req.params.id };
    if (req.query.matricula) filtro.matricula = String(req.query.matricula);
    const cita = await Cita.findOneAndDelete(filtro);
    if (!cita) return error(res, 404, 'Cita no encontrada');
    res.json({ ok: true });
  } catch (e) {
    console.error(e);
    error(res, 500, 'Error del servidor');
  }
});

// ---------- Arranque ----------
const PORT = process.env.PORT || 3000;
const MONGO_URI = process.env.MONGO_URI;
if (!MONGO_URI) {
  console.error('Falta MONGO_URI. Copia .env.example a .env y configúralo.');
  process.exit(1);
}

mongoose
  .connect(MONGO_URI)
  .then(async () => {
    await Cita.init(); // asegura el índice único
    await Usuario.init();
    app.listen(PORT, '0.0.0.0', () => console.log(`API lista en puerto ${PORT}`));
  })
  .catch((e) => {
    console.error('No se pudo conectar a MongoDB:', e.message);
    process.exit(1);
  });
