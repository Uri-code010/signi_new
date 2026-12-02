const http = require('node:http');
const crypto = require('node:crypto');
const { promisify } = require('node:util');
const mysql = require('mysql2/promise');

const scrypt = promisify(crypto.scrypt);
const port = Number(process.env.PORT || 3000);
const adminEmail = (process.env.SIGNI_ADMIN_EMAIL || '').trim().toLowerCase();
const adminPassword = process.env.SIGNI_ADMIN_PASSWORD;
if (!adminEmail || !adminPassword) {
  throw new Error('Configura SIGNI_ADMIN_EMAIL y SIGNI_ADMIN_PASSWORD antes de iniciar la API.');
}

const pool = mysql.createPool({
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3307),
  user: process.env.DB_USER || 'signi_app',
  password: process.env.DB_PASSWORD || 'signi_local_password',
  database: process.env.DB_NAME || 'signi_db',
  waitForConnections: true,
  connectionLimit: 10,
});
const sessions = new Map();
const attempts = new Map();

const initialLessons = [
  ['Saludos', 'En LSM los saludos combinan la seña con la expresión facial. Observa videos de personas señantes para aprender el movimiento correcto.', [['Hola', '👋'], ['Buenos días', '🌅'], ['Buenas noches', '🌙'], ['Gracias', '🙏'], ['Amigo', '🤝'], ['Perdón', '😔']]],
  ['Alfabeto', 'El alfabeto manual representa letras con la configuración de la mano.', [['A de Árbol', '🌳'], ['B de Barco', '⛵'], ['C de Casa', '🏠'], ['D de Dado', '🎲'], ['E de Estrella', '⭐'], ['F de Flor', '🌸']]],
  ['Números', 'Los números se expresan con configuraciones y movimientos de las manos.', [['Uno', '1'], ['Dos', '2'], ['Tres', '3'], ['Cuatro', '4'], ['Cinco', '5'], ['Seis', '6']]],
  ['Familia', 'Aprender vocabulario familiar ayuda a conversar sobre personas cercanas.', [['Mamá', '👩'], ['Papá', '👨'], ['Hermano', '👦'], ['Hermana', '👧'], ['Abuela', '👵'], ['Abuelo', '👴']]],
  ['Colores', 'Los colores sirven para describir objetos y situaciones cotidianas.', [['Rojo', '🔴'], ['Azul', '🔵'], ['Verde', '🟢'], ['Amarillo', '🟡'], ['Morado', '🟣'], ['Naranja', '🟠']]],
];

const guidedLessons = [
  ['Saludos', 'https://www.youtube.com/watch?v=bNHYSmLu19E',
    'En el video de la Biblioteca Vasconcelos, observa cómo cambia la expresión facial entre los saludos. Elige dos saludos, repítelos y úsalos con otra persona.'],
  ['Alfabeto', 'https://www.youtube.com/watch?v=vXSSgzXJy1Q',
    'Mira el alfabeto manual de la SEP. Busca las letras de tu nombre, practícalas por separado y luego deletrea tu nombre sin mirar el video.'],
  ['Números', 'https://dif.pueblacapital.gob.mx/aprende-lsm',
    'En el recurso del DIF de Puebla, selecciona Números. Observa del 1 al 5 y representa cuántos objetos hay sobre tu mesa. También puedes practicar en la pestaña Manos.'],
  ['Familia', 'https://educacionespecial.sep.gob.mx/storage/recursos/aprende3/9lfjFYbaxS-INTRODUCCION-LSM-NL.pdf#page=5',
    'Abre en la guía de la SEP la actividad que incluye mamá, papá y hermano. Elige dos personas de tu familia y practica con las señas que viste.'],
  ['Colores', 'https://dif.pueblacapital.gob.mx/aprende-lsm',
    'Selecciona Colores en el recurso del DIF de Puebla. Observa las demostraciones, elige tres objetos que tengas cerca y practica la seña de su color.'],
];
const additionalLessons = [
  ['Presentación personal', 'Practica cómo saludar, decir tu nombre y despedirte.',
    'https://www.youtube.com/watch?v=EC9kstZnLPg',
    'Mira la presentación de la Biblioteca Vasconcelos. Ensaya el ejemplo con tu propio nombre y luego intercambia los papeles con otra persona.',
    [['Hola', '👋'], ['Nombre', '🏷️'], ['Deletrear', '🔤'], ['Mucho gusto', '🤝'], ['Adiós', '🚪']]],
  ['Emociones', 'Explora distintas maneras de expresar cómo te sientes en LSM.',
    'https://dif.pueblacapital.gob.mx/aprende-lsm',
    'Selecciona Emociones en el recurso del DIF de Puebla. Elige dos señas y compara la expresión del rostro y el movimiento. Repítelas frente a un espejo.',
    [['Alegría', '😊'], ['Tristeza', '😢'], ['Enojo', '😠'], ['Miedo', '😨'], ['Sorpresa', '😮']]],
  ['Transporte', 'Practica vocabulario para hablar de trayectos cotidianos.',
    'https://www.youtube.com/watch?v=Eyrwef7C0vo',
    'Observa la práctica de transportes del DIF de Puebla. Elige un medio que uses y reproduce su seña. Intercambia turnos para reconocer las señas con otra persona.',
    [['Auto', '🚗'], ['Autobús', '🚌'], ['Bicicleta', '🚲'], ['Tren', '🚆'], ['Avión', '✈️']]],
];

// Referencias por palabra del DIF de Puebla y del alfabeto de la UABCS.
const signMedia = {
  "Saludos": {
    "Hola": [
      "Hola",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Hola_1.webp"
    ],
    "Buenos días": [
      "Buenos días",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Buenoa_Dias_1.webp"
    ],
    "Buenas noches": [
      "Buenas noches",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Buenas_Noches_1.webp"
    ],
    "Gracias": [
      "Gracias",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Gracias_1.webp"
    ],
    "Amigo": [
      "Amigo",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Amigo.webp"
    ],
    "Perdón": [
      "De nada",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/De_Nada_1.webp"
    ]
  },
  "Números": {
    "Uno": [
      "Uno",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/1.webp"
    ],
    "Dos": [
      "Dos",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/2.webp"
    ],
    "Tres": [
      "Tres",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/3.webp"
    ],
    "Cuatro": [
      "Cuatro",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/4.webp"
    ],
    "Cinco": [
      "Cinco",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/5.webp"
    ],
    "Seis": [
      "Seis",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/6.webp"
    ]
  },
  "Familia": {
    "Mamá": [
      "Mamá",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Mam%C3%A1.webp"
    ],
    "Papá": [
      "Papá",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Pap%C3%A1.webp"
    ],
    "Hermano": [
      "Hermano",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Hermano.webp"
    ],
    "Hermana": [
      "Primo",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Primo.webp"
    ],
    "Abuela": [
      "Tío",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Tio.webp"
    ],
    "Abuelo": [
      "Abuelo",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Personas/Abuelo.webp"
    ]
  },
  "Colores": {
    "Rojo": [
      "Rojo",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Colores/Rojo.webp"
    ],
    "Azul": [
      "Azul",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Colores/Azul.webp"
    ],
    "Verde": [
      "Verde",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Colores/Verde.webp"
    ],
    "Amarillo": [
      "Amarillo",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Colores/Amarillo.webp"
    ],
    "Morado": [
      "Morado",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Colores/Morado.webp"
    ],
    "Naranja": [
      "Naranja",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Colores/Naranja.webp"
    ]
  },
  "Presentación personal": {
    "Hola": [
      "Hola",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Hola_1.webp"
    ],
    "Nombre": [
      "Nombre",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Nombre_1.webp"
    ],
    "Deletrear": [
      "Me presento",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Me_Presento_1.webp"
    ],
    "Mucho gusto": [
      "Mucho gusto en conocerte",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Mucho_Gusto_En_Conocerte_1.webp"
    ],
    "Adiós": [
      "Adiós",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Adios_1.webp"
    ]
  },
  "Emociones": {
    "Alegría": [
      "Contento",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Emociones/Contento.webp"
    ],
    "Tristeza": [
      "Tristeza",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Emociones/Triteza.webp"
    ],
    "Enojo": [
      "Enojado",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Emociones/Enojado.webp"
    ],
    "Miedo": [
      "Miedo",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Emociones/Miedo.webp"
    ],
    "Sorpresa": [
      "Cariño",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Emociones/Cari%C3%B1o.webp"
    ]
  },
  "Transporte": {
    "Auto": [
      "Automóvil",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Transporte/Automovil.webp"
    ],
    "Autobús": [
      "Camión",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Transporte/Camion.webp"
    ],
    "Bicicleta": [
      "Bicicleta",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Transporte/Bicicleta.webp"
    ],
    "Tren": [
      "Tren",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Transporte/Tren.webp"
    ],
    "Avión": [
      "Avión",
      "https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Transporte/Avion.webp"
    ]
  },
  "Alfabeto": {
    "A de Árbol": [
      "A",
      "https://biblio.uabcs.mx/recursosedu/lsm/alfabeto/A.jpg"
    ],
    "B de Barco": [
      "B",
      "https://biblio.uabcs.mx/recursosedu/lsm/alfabeto/B.jpg"
    ],
    "C de Casa": [
      "C",
      "https://biblio.uabcs.mx/recursosedu/lsm/alfabeto/C.jpg"
    ],
    "D de Dado": [
      "D",
      "https://biblio.uabcs.mx/recursosedu/lsm/alfabeto/D.jpg"
    ],
    "E de Estrella": [
      "E",
      "https://biblio.uabcs.mx/recursosedu/lsm/alfabeto/E.jpg"
    ],
    "F de Flor": [
      "F",
      "https://biblio.uabcs.mx/recursosedu/lsm/alfabeto/F.jpg"
    ]
  }
};

function fail(status, message) {
  throw Object.assign(new Error(message), { status });
}

function send(response, status, value, origin) {
  const headers = { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' };
  if (origin) {
    headers['Access-Control-Allow-Origin'] = origin;
    headers.Vary = 'Origin';
    headers['Access-Control-Allow-Methods'] = 'GET, POST, PUT, DELETE, OPTIONS';
    headers['Access-Control-Allow-Headers'] = 'Content-Type, Authorization';
  }
  response.writeHead(status, headers);
  response.end(JSON.stringify(value));
}

async function bodyOf(request) {
  let data = '';
  for await (const chunk of request) {
    data += chunk;
    if (Buffer.byteLength(data) > 65536) fail(413, 'Solicitud demasiado grande.');
  }
  try {
    const body = JSON.parse(data);
    if (!body || typeof body !== 'object' || Array.isArray(body)) throw new Error();
    return body;
  } catch {
    fail(400, 'Solicitud JSON inválida.');
  }
}

function required(value, max) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length > max) {
    fail(400, 'Hay campos vacíos o demasiado largos.');
  }
  return value.trim();
}

function verifyOrigin(request) {
  const origin = request.headers.origin;
  if (!origin) return null;
  let parsed;
  try { parsed = new URL(origin); } catch { fail(403, 'Origen no autorizado.'); }
  if (!['http:', 'https:'].includes(parsed.protocol) ||
      !['localhost', '127.0.0.1', '[::1]'].includes(parsed.hostname)) {
    fail(403, 'Origen no autorizado.');
  }
  return origin;
}

async function passwordHash(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = await scrypt(password, salt, 64);
  return `scrypt$${salt}$${hash.toString('hex')}`;
}

function equalSecret(a, b) {
  const left = Buffer.from(a);
  const right = Buffer.from(b);
  return left.length === right.length && crypto.timingSafeEqual(left, right);
}

async function verifyPassword(password, stored) {
  if (!stored.startsWith('scrypt$')) {
    // Las cuentas de la API anterior se actualizan tras autenticar correctamente.
    return equalSecret(password, stored);
  }
  const parts = stored.split('$');
  if (parts.length !== 3 || !/^[0-9a-f]{32}$/.test(parts[1]) || !/^[0-9a-f]{128}$/.test(parts[2])) return false;
  const hash = await scrypt(password, parts[1], 64);
  return crypto.timingSafeEqual(hash, Buffer.from(parts[2], 'hex'));
}

function authenticate(request, admin = false) {
  const token = (request.headers.authorization || '').replace(/^Bearer /, '');
  const session = sessions.get(token);
  if (!session || session.expires < Date.now()) {
    sessions.delete(token);
    fail(401, 'Inicia sesión nuevamente.');
  }
  if (admin && !session.admin) fail(403, 'Acceso exclusivo para administración.');
  return session;
}

function newSession(user) {
  const token = crypto.randomBytes(32).toString('hex');
  sessions.set(token, { ...user, expires: Date.now() + 8 * 60 * 60 * 1000 });
  return { token, admin: user.admin, correo: user.correo };
}

function lessonData(body) {
  const titulo = required(body.titulo, 120);
  const intro = required(body.intro, 3000);
  if (!Array.isArray(body.vocab) || body.vocab.length < 5 || body.vocab.length > 30) {
    fail(400, 'Cada lección debe tener entre 5 y 30 ejercicios de vocabulario.');
  }
  const vocab = body.vocab.map((item) => {
    if (!item || typeof item !== 'object') fail(400, 'Ejercicio inválido.');
    const palabra = required(item.palabra, 80);
    const sena = item.sena == null || item.sena === '' ? '' : required(item.sena, 500);
    if (sena) {
      let url;
      try { url = new URL(sena); } catch { fail(400, 'La imagen de la seña debe tener un enlace HTTPS.'); }
      if (!sena.startsWith('https://') || !url.hostname || url.username || url.password) {
        fail(400, 'La imagen de la seña debe tener un enlace HTTPS sin credenciales.');
      }
    }
    return { palabra, sena };
  });
  if (new Set(vocab.map((v) => v.palabra.toLowerCase())).size !== vocab.length) {
    fail(400, 'Las palabras deben ser diferentes.');
  }
  const practica = body.practica == null || body.practica === ''
    ? '' : required(body.practica, 1000);
  const recurso = body.recurso == null || body.recurso === ''
    ? '' : required(body.recurso, 500);
  if (recurso) {
    let url;
    try { url = new URL(recurso); } catch { fail(400, 'El enlace de la demostración debe ser HTTPS.'); }
    if (!recurso.startsWith('https://') || !url.hostname || url.username || url.password) {
      fail(400, 'El enlace de la demostración debe ser HTTPS y sin credenciales.');
    }
  }
  return { titulo, intro, vocab, practica, recurso };
}

function lesson(row) {
  return { id: row.id, titulo: row.titulo, intro: row.intro,
    practica: row.practica, recurso: row.recurso,
    vocab: typeof row.vocab === 'string' ? JSON.parse(row.vocab) : row.vocab };
}

async function initialize() {
  await pool.query('ALTER TABLE usuarios ADD COLUMN IF NOT EXISTS es_admin BOOLEAN NOT NULL DEFAULT FALSE');
  await pool.query(`CREATE TABLE IF NOT EXISTS lecciones (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY, titulo VARCHAR(120) NOT NULL,
    intro TEXT NOT NULL, vocab JSON NOT NULL, activa BOOLEAN NOT NULL DEFAULT TRUE
  ) CHARACTER SET utf8mb4`);
  await pool.query(`ALTER TABLE lecciones
    ADD COLUMN IF NOT EXISTS practica VARCHAR(1000) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS recurso VARCHAR(500) NOT NULL DEFAULT ''`);
  await pool.query(`CREATE TABLE IF NOT EXISTS progreso_lecciones (
    usuario_id BIGINT UNSIGNED NOT NULL, leccion_id INT NOT NULL, estrellas TINYINT NOT NULL,
    PRIMARY KEY (usuario_id, leccion_id),
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
    FOREIGN KEY (leccion_id) REFERENCES lecciones(id)
  )`);
  await pool.query(`CREATE TABLE IF NOT EXISTS progreso_memorama (
    usuario_id BIGINT UNSIGNED NOT NULL PRIMARY KEY, intentos INT NOT NULL,
    FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
  )`);
  await pool.query(`CREATE TABLE IF NOT EXISTS signi_config (
    clave VARCHAR(80) PRIMARY KEY, valor VARCHAR(80) NOT NULL
  )`);
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const [state] = await connection.query("SELECT valor FROM signi_config WHERE clave = 'contenido_inicial' FOR UPDATE");
    if (!state.length) {
      for (const [titulo, intro, entries] of initialLessons) {
        await connection.execute('INSERT INTO lecciones (titulo, intro, vocab) VALUES (?, ?, ?)',
          [titulo, intro, JSON.stringify(entries.map(([palabra, emoji]) => ({ palabra, emoji })))]);
      }
      await connection.query("INSERT INTO signi_config (clave, valor) VALUES ('contenido_inicial', '1')");
    }
    // Serialize the content upgrade with the existing seed and retain old IDs.
    if (!state.length || state[0].valor === '1') {
      for (const [index, [titulo, recurso, practica]] of guidedLessons.entries()) {
        await connection.execute(
          'UPDATE lecciones SET recurso = ?, practica = ? WHERE id = ? AND titulo = ? AND activa = TRUE',
          [recurso, practica, index + 1, titulo],
        );
      }
      for (const [titulo, intro, recurso, practica, entries] of additionalLessons) {
        await connection.execute(
          'INSERT INTO lecciones (titulo, intro, recurso, practica, vocab) VALUES (?, ?, ?, ?, ?)',
          [titulo, intro, recurso, practica, JSON.stringify(entries.map(([palabra, emoji]) => ({ palabra, emoji })))],
        );
      }
      await connection.query("UPDATE signi_config SET valor = '2' WHERE clave = 'contenido_inicial'");
    }
    if (!state.length || ['1', '2'].includes(state[0].valor)) {
      const [rows] = await connection.query(
        'SELECT id, titulo, vocab FROM lecciones WHERE activa = TRUE FOR UPDATE',
      );
      for (const row of rows) {
        if (!Object.hasOwn(signMedia, row.titulo)) continue;
        const references = signMedia[row.titulo];
        const { vocab } = lesson(row);
        const words = new Set(vocab.map((entry) => entry.palabra.toLowerCase()));
        const updated = vocab.map((entry) => {
          if (entry.sena != null || !Object.hasOwn(references, entry.palabra)) return entry;
          const [palabra, sena] = references[entry.palabra];
          if (palabra !== entry.palabra) {
            if (!entry.emoji || words.has(palabra.toLowerCase())) return entry;
            words.add(palabra.toLowerCase());
          }
          return { palabra, sena };
        });
        await connection.execute(
          'UPDATE lecciones SET vocab = ? WHERE id = ?', [JSON.stringify(updated), row.id],
        );
      }
      await connection.query("UPDATE signi_config SET valor = '3' WHERE clave = 'contenido_inicial'");
    }
    await connection.commit();
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally { connection.release(); }
}

const server = http.createServer(async (request, response) => {
  let origin;
  try {
    origin = verifyOrigin(request);
    if (request.method === 'OPTIONS') return send(response, 204, {}, origin);
    const url = new URL(request.url, 'http://localhost');
    const path = url.pathname;
    if (request.method === 'GET' && path === '/health') {
      await pool.query('SELECT 1');
      return send(response, 200, { status: 'ok' }, origin);
    }
    if (request.method === 'POST' && ['/api/login', '/api/register'].includes(path)) {
      const { correo: rawEmail, contrasena, nombre } = await bodyOf(request);
      const correo = required(rawEmail, 254).toLowerCase();
      if (!correo.includes('@') || typeof contrasena !== 'string' || contrasena.length < 4 || contrasena.length > 200) {
        fail(400, 'Introduce un correo y una contraseña válida.');
      }
      const ip = request.socket.remoteAddress;
      const recent = (attempts.get(ip) || []).filter((t) => t > Date.now() - 60000);
      if (recent.length >= 15) fail(429, 'Demasiados intentos. Espera un minuto.');
      recent.push(Date.now());
      attempts.set(ip, recent);
      if (path === '/api/register') {
        if (correo === adminEmail) fail(409, 'El correo está reservado.');
        const cleanName = required(nombre, 120);
        try {
          const [result] = await pool.execute('INSERT INTO usuarios (nombre, correo, contrasena) VALUES (?, ?, ?)',
            [cleanName, correo, await passwordHash(contrasena)]);
          return send(response, 201, newSession({ id: result.insertId, correo, admin: false }), origin);
        } catch (error) {
          if (error.code === 'ER_DUP_ENTRY') fail(409, 'Ese correo ya está registrado.');
          throw error;
        }
      }
      if (correo === adminEmail) {
        if (!equalSecret(contrasena, adminPassword)) fail(401, 'Correo o contraseña incorrectos.');
        return send(response, 200, newSession({ correo, admin: true }), origin);
      }
      const [rows] = await pool.execute('SELECT id, correo, contrasena, es_admin FROM usuarios WHERE correo = ? LIMIT 1', [correo]);
      if (!rows.length || !await verifyPassword(contrasena, rows[0].contrasena)) fail(401, 'Correo o contraseña incorrectos.');
      if (!rows[0].contrasena.startsWith('scrypt$')) {
        await pool.execute('UPDATE usuarios SET contrasena = ? WHERE id = ?', [await passwordHash(contrasena), rows[0].id]);
      }
      return send(response, 200, newSession({ id: rows[0].id, correo: rows[0].correo, admin: Boolean(rows[0].es_admin) }), origin);
    }

    const user = authenticate(request);
    if (request.method === 'POST' && path === '/api/logout') {
      sessions.delete((request.headers.authorization || '').replace(/^Bearer /, ''));
      return send(response, 200, { ok: true }, origin);
    }
    if (request.method === 'GET' && path === '/api/lessons') {
      const [rows] = await pool.query('SELECT id, titulo, intro, vocab, practica, recurso FROM lecciones WHERE activa = TRUE ORDER BY id');
      return send(response, 200, rows.map(lesson), origin);
    }
    if (!user.admin && request.method === 'GET' && path === '/api/progress') {
      const [rows] = await pool.execute('SELECT leccion_id, estrellas FROM progreso_lecciones WHERE usuario_id = ?', [user.id]);
      const [best] = await pool.execute('SELECT intentos FROM progreso_memorama WHERE usuario_id = ?', [user.id]);
      return send(response, 200, { lecciones: rows, memorama: best.length ? best[0].intentos : 0 }, origin);
    }
    if (!user.admin && request.method === 'POST' && path === '/api/progress') {
      const data = await bodyOf(request);
      if (!Array.isArray(data.lecciones) || data.lecciones.length > 1000 ||
          !Number.isInteger(data.memorama) || data.memorama < 0 || data.memorama > 1000000) fail(400, 'Progreso inválido.');
      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();
        for (const item of data.lecciones) {
          if (!item || !Number.isInteger(item.id) || !Number.isInteger(item.estrellas) || item.estrellas < 1 || item.estrellas > 3) fail(400, 'Progreso inválido.');
          const [exists] = await conn.execute('SELECT id FROM lecciones WHERE id = ?', [item.id]);
          if (!exists.length) fail(400, 'Lección inexistente.');
          await conn.execute('INSERT INTO progreso_lecciones VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE estrellas = GREATEST(estrellas, VALUES(estrellas))', [user.id, item.id, item.estrellas]);
        }
        if (data.memorama > 0) await conn.execute('INSERT INTO progreso_memorama VALUES (?, ?) ON DUPLICATE KEY UPDATE intentos = LEAST(intentos, VALUES(intentos))', [user.id, data.memorama]);
        await conn.commit();
      } catch (error) { await conn.rollback(); throw error; } finally { conn.release(); }
      return send(response, 200, { ok: true }, origin);
    }
    if (!user.admin && request.method === 'DELETE' && path === '/api/progress') {
      const conn = await pool.getConnection();
      try {
        await conn.beginTransaction();
        await conn.execute('DELETE FROM progreso_lecciones WHERE usuario_id = ?', [user.id]);
        await conn.execute('DELETE FROM progreso_memorama WHERE usuario_id = ?', [user.id]);
        await conn.commit();
      } catch (error) { await conn.rollback(); throw error; } finally { conn.release(); }
      return send(response, 200, { ok: true }, origin);
    }
    if (path.startsWith('/api/admin/')) {
      authenticate(request, true);
      if (request.method === 'GET' && path === '/api/admin/users') {
        const [rows] = await pool.query(`SELECT u.id, u.nombre, u.correo, u.creado_en,
          COUNT(p.leccion_id) AS completadas, COALESCE(SUM(p.estrellas), 0) AS estrellas,
          m.intentos AS memorama
          FROM usuarios u LEFT JOIN progreso_lecciones p ON p.usuario_id = u.id
          LEFT JOIN progreso_memorama m ON m.usuario_id = u.id
          WHERE u.es_admin = FALSE
          GROUP BY u.id, u.nombre, u.correo, u.creado_en, m.intentos ORDER BY u.id`);
        return send(response, 200, rows, origin);
      }
      if (request.method === 'GET' && path === '/api/admin/progress') {
        const id = Number(url.searchParams.get('user'));
        if (!Number.isSafeInteger(id) || id < 1) fail(400, 'Usuario inválido.');
        const [rows] = await pool.execute(`SELECT l.titulo, p.estrellas, l.activa FROM progreso_lecciones p
          JOIN lecciones l ON l.id = p.leccion_id WHERE p.usuario_id = ? ORDER BY l.id`, [id]);
        return send(response, 200, rows, origin);
      }
      if (request.method === 'POST' && path === '/api/admin/lessons') {
        const data = lessonData(await bodyOf(request));
        const [result] = await pool.execute('INSERT INTO lecciones (titulo, intro, vocab, practica, recurso) VALUES (?, ?, ?, ?, ?)', [data.titulo, data.intro, JSON.stringify(data.vocab), data.practica, data.recurso]);
        return send(response, 201, { id: result.insertId }, origin);
      }
      const match = path.match(/^\/api\/admin\/lessons\/(\d+)$/);
      if (match && request.method === 'PUT') {
        const data = lessonData(await bodyOf(request));
        const [result] = await pool.execute('UPDATE lecciones SET titulo = ?, intro = ?, vocab = ?, practica = ?, recurso = ? WHERE id = ? AND activa = TRUE', [data.titulo, data.intro, JSON.stringify(data.vocab), data.practica, data.recurso, Number(match[1])]);
        if (!result.affectedRows) fail(404, 'Lección no encontrada.');
        return send(response, 200, { ok: true }, origin);
      }
      if (match && request.method === 'DELETE') {
        const [result] = await pool.execute('UPDATE lecciones SET activa = FALSE WHERE id = ? AND activa = TRUE', [Number(match[1])]);
        if (!result.affectedRows) fail(404, 'Lección no encontrada.');
        return send(response, 200, { ok: true }, origin);
      }
    }
    fail(404, 'Ruta no encontrada.');
  } catch (error) {
    if (!error.status) console.error('Error en API:', error);
    if (!response.headersSent && !response.destroyed) send(response, error.status || 500, { error: error.status ? error.message : 'Error del servidor.' }, origin);
  }
});

async function createAdmin(email) {
  const correo = required(email, 254).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo) || correo === adminEmail) {
    fail(400, 'Indica un correo válido diferente al administrador configurado.');
  }
  let raw = '';
  process.stdin.setEncoding('utf8');
  for await (const chunk of process.stdin) raw += chunk;
  const contrasena = raw.replace(/\r?\n$/, '');
  if (contrasena.length < 8 || contrasena.length > 200) {
    fail(400, 'La contraseña debe tener entre 8 y 200 caracteres.');
  }
  try {
    await pool.execute(
      'INSERT INTO usuarios (nombre, correo, contrasena, es_admin) VALUES (?, ?, ?, TRUE)',
      [correo.split('@')[0], correo, await passwordHash(contrasena)],
    );
  } catch (error) {
    if (error.code !== 'ER_DUP_ENTRY') throw error;
    const [rows] = await pool.execute(
      'SELECT es_admin, contrasena FROM usuarios WHERE correo = ?', [correo],
    );
    if (!rows[0]?.es_admin || !await verifyPassword(contrasena, rows[0].contrasena)) {
      fail(409, 'Ese correo ya pertenece a otra cuenta.');
    }
  }
  console.log(`Administrador disponible: ${correo}`);
}

async function start() {
  if (process.argv[2] === 'crear-admin') {
    try {
      await initialize();
      await createAdmin(process.argv[3]);
    } finally {
      await pool.end();
    }
    return;
  }
  await initialize();
  server.listen(port, '0.0.0.0', () => console.log(`API lista en puerto ${port}`));
}

start().catch(async (error) => {
  console.error(error.status ? error.message : 'No se pudo iniciar la API:', error.status ? '' : error);
  process.exitCode = 1;
  if (process.argv[2] !== 'crear-admin') await pool.end();
});
async function shutdown() { server.close(); await pool.end(); }
process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);
