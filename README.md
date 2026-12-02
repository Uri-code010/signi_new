# Signi Mundo

Aplicación Flutter para practicar vocabulario introductorio y administrar
usuarios, progreso y contenido. La pestaña **Manos** muestra animaciones de
LSM del 0 al 20 y de las decenas del 30 al 100. Puedes seleccionar un grupo,
ver cada número y practicar su reconocimiento en rondas de cinco preguntas.
Las animaciones provienen del [DIF de Puebla](https://dif.pueblacapital.gob.mx/aprende-lsm)
y requieren internet.

En las lecciones, el estudiante observa la demostración, hace cada seña
con sus manos y marca cuáles necesitan repaso. En el memorama empareja cada
palabra con la imagen o animación de su seña. La práctica de manos es independiente
del progreso guardado.

## Requisitos

- Flutter compatible con el SDK indicado en `pubspec.yaml`.
- Docker Desktop con el motor de contenedores Linux iniciado.
- Chrome para ejecutar la aplicación web.

La aplicación necesita la API y MariaDB locales para iniciar sesión. No es
necesario contratar un servidor externo.

## Configuración e inicio

En PowerShell, desde la carpeta del proyecto, configura el correo del
administrador y escribe la contraseña cuando se solicite. La contraseña no se
guarda en el repositorio ni se escribe en el historial de comandos:

```powershell
$env:SIGNI_ADMIN_EMAIL = 'correo-del-administrador'
$segura = Read-Host 'Contraseña del administrador' -AsSecureString
$puntero = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura)
try {
  $env:SIGNI_ADMIN_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($puntero)
} finally {
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($puntero)
}
docker compose up -d
Remove-Item Env:\SIGNI_ADMIN_PASSWORD
flutter pub get
flutter run -d chrome
```

La primera ejecución construye la imagen si todavía no existe. Si cambian las
dependencias de la API, reconstruye la imagen con `docker compose build`.
El archivo de la API se monta en el contenedor para que los cambios de código
no requieran reconstruir la imagen.

Debes volver a configurar ambas variables antes de ejecutar otro comando de
Compose que recree los contenedores. Docker conserva la contraseña en la
configuración del contenedor, que los administradores del equipo pueden
consultar: usa una contraseña exclusiva para esta demo. La sesión se mantiene
solo en memoria: se pierde al recargar la app o reiniciar la API y vence como
máximo después de ocho horas.

Los puertos de la API y la base de datos se publican solo en `127.0.0.1`. La
configuración está pensada para uso local; no es adecuada para publicarse en
internet ni para acceder desde otros equipos sin protección, HTTPS y una
configuración de seguridad apropiada. Para Android, configura la dirección
según el emulador usando `--dart-define=API_BASE_URL=http://10.0.2.2:3000`.

## Administración

Inicia sesión con el correo y la contraseña configurados. El panel permite
buscar usuarios, ver su progreso y estadísticas generales, y crear, editar o
eliminar lecciones. Cada lección contiene entre 5 y 30 parejas de palabra e
imagen (emoji); las actividades visuales y el memorama se generan a partir de
ellas. Al eliminar una lección deja de aparecer en el mapa, pero se conserva el
historial de los usuarios.

El inicio de sesión y el registro de estudiantes son reales y el progreso se
guarda por cuenta en MariaDB. El progreso de la demo anterior se asigna a la
primera cuenta de estudiante que inicie sesión en cada navegador o dispositivo.
Las cuentas de la API antigua con contraseña sin hash se actualizan al iniciar
sesión; hasta entonces conservan el formato anterior, por lo que la base debe
tratarse como información sensible. Haz un respaldo antes de actualizarla.

## Pruebas

```powershell
flutter analyze
flutter test
```

`auth_api/api_test.js` realiza cambios y debe ejecutarse **solo contra una base
de prueba aislada** con un administrador de prueba; nunca contra datos reales.
