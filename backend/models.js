const mongoose = require('mongoose');

const usuarioSchema = new mongoose.Schema(
  {
    matricula: { type: String, required: true, unique: true, trim: true },
    nombre: { type: String, required: true, trim: true },
    correo: { type: String, required: true, trim: true, lowercase: true },
  },
  { timestamps: true }
);

const citaSchema = new mongoose.Schema(
  {
    matricula: { type: String, required: true, index: true },
    servicio: { type: String, required: true },
    // Instante exacto de la cita (UTC). El índice único garantiza
    // máximo 1 cita por bloque de 15 minutos, incluso con peticiones simultáneas.
    fecha: { type: Date, required: true, unique: true },
    fechaStr: { type: String, required: true, index: true }, // YYYY-MM-DD (hora de Cancún)
    hora: { type: String, required: true }, // HH:mm (hora de Cancún)
  },
  { timestamps: true }
);

module.exports = {
  Usuario: mongoose.model('Usuario', usuarioSchema),
  Cita: mongoose.model('Cita', citaSchema),
};
