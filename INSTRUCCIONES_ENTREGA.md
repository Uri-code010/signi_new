# Signi Mundo: instrucciones de entrega

Consulta el [README](README.md) para configurar la API local, el administrador y
ejecutar la aplicación. Necesitas Flutter, Chrome y Docker Desktop.

La app incluye mapa de aprendizaje, actividades visuales, memorama, progreso
por usuario y un panel para administrar usuarios y contenido. El administrador
puede crear, editar o eliminar lecciones y las palabras que generan los retos de señas.

La API y la base de datos deben estar en ejecución; el inicio de sesión ya no
es una simulación. El progreso de la demo anterior se importa a la primera
cuenta de estudiante que inicie sesión en cada navegador o dispositivo.

El mapa incluye saludos, alfabeto, números, familia, colores, presentación
personal, emociones y transporte. Cada lección inicial combina una demostración
externa de LSM, tarjetas con la palabra y su seña, una práctica guiada y
retos de reproducción con autoevaluación. Las tarjetas usan animaciones del
[DIF de Puebla](https://dif.pueblacapital.gob.mx/aprende-lsm) e imágenes del
alfabeto de la [Biblioteca UABCS](https://biblio.uabcs.mx/recursosedu/lsm/).
El administrador puede editar el enlace de la imagen de cada seña.
Abrir una demostración requiere internet. El administrador puede editar el
enlace HTTPS y la práctica guiada desde Contenido.

La pestaña Manos muestra señas animadas del 0 al 20 y de las decenas del 30
al 100. El ejercicio de reconocimiento ofrece cinco preguntas del grupo elegido. La API incorpora las nuevas lecciones al
iniciar y conserva los identificadores y el progreso guardado.
La configuración de Docker está limitada al equipo local y no es una
configuración de producción.
