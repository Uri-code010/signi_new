# signi_new

Es el bueno

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

## Base de datos local

La app se conecta a MariaDB a través de una API local (el navegador no permite abrir conexiones MySQL directas). Inicia Docker Desktop y, desde la carpeta del proyecto, ejecuta:

```powershell
docker compose up -d --build
```

Los contenedores usan `restart: unless-stopped`: si Docker Desktop tiene activada la opción "Start Docker Desktop when you sign in", MariaDB y la API se levantan solos al iniciar sesión en Windows.

Esto inicia MariaDB y la API de autenticación en `http://localhost:3000`. La base `signi_db` y la tabla `usuarios` se crean al inicializar MariaDB. Luego ejecuta la app, por ejemplo en Chrome:

```powershell
flutter run -d chrome --web-port 8080
```

En un emulador Android la API se alcanza mediante `10.0.2.2`. Si la API está en otro equipo o dirección, configura la URL al compilar/ejecutar con `--dart-define=API_BASE_URL=https://tu-servidor`.

Las credenciales incluidas son solo para desarrollo local. No las uses en una app publicada; configura credenciales seguras en el servidor y publica la API mediante HTTPS.

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
