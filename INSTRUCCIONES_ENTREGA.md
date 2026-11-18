# Signi Mundo - Demo de entrega

Esta variante está diseñada para navegar sin Docker, MySQL, Node.js ni servidor HTTP.

## Ejecutar en VS Code
1. Abre la carpeta `signi_app` (la que contiene `pubspec.yaml`).
2. Verifica que Flutter esté instalado: `flutter doctor`.
3. Ejecuta `flutter pub get`.
4. Ejecuta `flutter run -d chrome` o `flutter run` con un emulador/dispositivo Android.

## Funciones de esta demo
- Bienvenida animada con imagen original.
- Login/registro **simulados**: no crean usuarios ni validan contraseñas en un servidor. Usa un correo con @ y contraseña no vacía (registro: mínimo 4 caracteres).
- Inicio con 5 módulos de aprendizaje.
- Pantallas de lección, pregunta de repaso y marcado de completado.
- El progreso se mantiene solo mientras la pantalla de inicio permanezca abierta; no se guarda permanentemente.

## Alcance y límites
- Las actividades evalúan conceptos, no señas hechas con cámara.
- El contenido es introductorio y requiere validación de especialistas en LSM.
- No incluye reconocimiento, traductor ni chatbot.
- No se ha ejecutado Flutter dentro del entorno de preparación; verifica compilación en tu computadora.
- El proyecto original contiene una implementación de servidor en `auth_api/`, `database/` y `docker-compose.yml`, conservada solo como referencia. No es necesaria para esta demo.

## Si falla
- `flutter clean` y luego `flutter pub get`.
- Asegúrate de tener Flutter compatible con `environment: sdk: ^3.13.3`; si tu SDK es anterior, actualiza Flutter o ajusta esa restricción según tu versión.
- En Android, revisa `flutter doctor -v` y acepta licencias con `flutter doctor --android-licenses`.
