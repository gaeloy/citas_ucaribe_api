# Citas UniCaribe

App móvil (Flutter) para gestionar citas de servicios escolares de la Universidad del Caribe, con API en Node.js + Express + MongoDB.

**Servicios:** Impresión de Kardex · Información académica · Cita para becas · Reposición de credencial · Proceso de titulación · Reinscripciones

**Reglas:** el usuario debe estar registrado (matrícula) y solo se permite 1 cita por cada bloque de 15 minutos (lunes a viernes, 09:00–16:45, hora de Cancún).

## Estructura
```
backend/   API REST (Node.js, Express, Mongoose)
app/       App móvil Flutter
```

## Backend
```bash
cd backend
npm install
cp .env.example .env      # edita MONGO_URI (local o MongoDB Atlas)
npm run dev               # http://localhost:3000/api/health
```

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/health` | Estado del servicio |
| GET | `/api/servicios` | Lista de servicios |
| POST | `/api/usuarios` | Registrar usuario `{matricula, nombre, correo}` |
| GET | `/api/usuarios/:matricula` | Consultar usuario |
| GET | `/api/citas/disponibilidad?fecha=AAAA-MM-DD` | Horarios libres/ocupados |
| POST | `/api/citas` | Crear cita `{matricula, servicio, fecha, hora}` |
| GET | `/api/citas?matricula=...` | Citas de un usuario |
| DELETE | `/api/citas/:id?matricula=...` | Cancelar cita |

## App Flutter
```bash
cd app
flutter create .          # solo la primera vez: genera android/ e ios/
flutter pub get
flutter run                                              # emulador Android
flutter run --dart-define=API_URL=http://IP_DE_TU_PC:3000/api   # celular físico
```
Para HTTP sin TLS en Android (desarrollo), agrega `android:usesCleartextTraffic="true"` en `android/app/src/main/AndroidManifest.xml`, dentro de `<application>`.

## Despliegue en Render
1. Crea un cluster gratuito en [MongoDB Atlas](https://www.mongodb.com/atlas), un usuario de base de datos y en *Network Access* permite `0.0.0.0/0` (Render no tiene IP fija en el plan gratuito).
2. Sube el repo a GitHub.
3. En Render: **New + → Blueprint** → elige el repo (lee `render.yaml`), o **New + → Web Service** con *Root Directory* `backend`, build `npm install`, start `node server.js`.
4. Define la variable `MONGO_URI` con la cadena de Atlas (incluye el nombre de la BD, p. ej. `/citas_unicaribe`).
5. Verifica `https://TU-SERVICIO.onrender.com/api/health`.
6. Ejecuta la app apuntando a esa URL:
   `flutter run --dart-define=API_URL=https://TU-SERVICIO.onrender.com/api`

> En el plan gratuito el servicio se duerme tras 15 min sin tráfico y la primera petición puede tardar de 30 a 60 s. La app espera hasta 60 s por ese motivo.

## Generar el APK
La app ya apunta a `https://citas-ucaribe-api.onrender.com/api`.

**Opción A (sin instalar nada):** sube el repo a GitHub → pestaña *Actions* → *Build APK* → *Run workflow*. Al terminar descarga `citas-unicaribe-apk` en *Artifacts* (zip con `app-release.apk`).

**Opción B (local):**
```bash
cd app
flutter create . --platforms=android --org mx.edu.unicaribe
# agrega en android/app/src/main/AndroidManifest.xml, antes de <application>:
#   <uses-permission android:name="android.permission.INTERNET"/>
flutter build apk --release
# resultado: build/app/outputs/flutter-apk/app-release.apk
```

## Seguridad
- Las credenciales van en `backend/.env` (ignorado por Git). Solo se sube `.env.example`.
- El acceso es solo con matrícula, sin contraseña: agrega autenticación antes de usarlo en producción.

## Licencia
MIT
