const http = require('node:http');
const mysql = require('mysql2/promise');

const port = Number(process.env.PORT || 3000);
const pool = mysql.createPool({
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3307),
  user: process.env.DB_USER || 'signi_app',
  password: process.env.DB_PASSWORD || 'signi_local_password',
  database: process.env.DB_NAME || 'signi_db',
  waitForConnections: true,
  connectionLimit: 10,
});

function sendJson(response, statusCode, payload) {
  response.writeHead(statusCode, {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Content-Type': 'application/json; charset=utf-8',
  });
  response.end(JSON.stringify(payload));
}

function readJson(request) {
  return new Promise((resolve, reject) => {
    let body = '';
    request.on('data', (chunk) => {
      body += chunk;
      if (body.length > 16_384) {
        reject(Object.assign(new Error('Request body too large'), { statusCode: 413 }));
        request.destroy();
      }
    });
    request.on('end', () => {
      try {
        resolve(JSON.parse(body));
      } catch {
        reject(Object.assign(new Error('Invalid JSON'), { statusCode: 400 }));
      }
    });
    request.on('error', reject);
  });
}

function isNonEmptyString(value) {
  return typeof value === 'string' && value.trim().length > 0;
}

const server = http.createServer(async (request, response) => {
  if (request.method === 'OPTIONS') {
    response.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
    });
    response.end();
    return;
  }

  const url = new URL(request.url, `http://${request.headers.host}`);

  try {
    if (request.method === 'GET' && url.pathname === '/health') {
      await pool.query('SELECT 1');
      sendJson(response, 200, { status: 'ok' });
      return;
    }

    if (request.method !== 'POST' ||
        !['/api/login', '/api/register'].includes(url.pathname)) {
      sendJson(response, 404, { error: 'Ruta no encontrada.' });
      return;
    }

    const body = await readJson(request);
    if (!body || typeof body !== 'object' || Array.isArray(body)) {
      sendJson(response, 400, { error: 'La solicitud no es válida.' });
      return;
    }
    const { correo, contrasena } = body;
    if (!isNonEmptyString(correo) ||
        typeof contrasena !== 'string' ||
        contrasena.length === 0) {
      sendJson(response, 400, { error: 'Correo y contraseña son obligatorios.' });
      return;
    }

    if (url.pathname === '/api/login') {
      const [users] = await pool.execute(
        'SELECT id FROM usuarios WHERE correo = ? AND contrasena = ? LIMIT 1',
        [correo.trim(), contrasena],
      );
      if (users.length === 0) {
        sendJson(response, 401, { error: 'Correo o contraseña incorrectos.' });
        return;
      }
      sendJson(response, 200, { valid: true });
      return;
    }

    const { nombre } = body;
    if (!isNonEmptyString(nombre) || !isNonEmptyString(correo)) {
      sendJson(response, 400, { error: 'Nombre y correo son obligatorios.' });
      return;
    }
    if (nombre.trim().length > 120 || correo.trim().length > 254) {
      sendJson(response, 400, { error: 'El nombre o correo excede el máximo permitido.' });
      return;
    }

    try {
      await pool.execute(
        'INSERT INTO usuarios (nombre, correo, contrasena) VALUES (?, ?, ?)',
        [nombre.trim(), correo.trim(), contrasena],
      );
      sendJson(response, 201, { registered: true });
    } catch (error) {
      if (error.code === 'ER_DUP_ENTRY') {
        sendJson(response, 409, { error: 'Ese correo ya está registrado.' });
        return;
      }
      throw error;
    }
  } catch (error) {
    if (response.headersSent || response.destroyed) return;
    if (error.statusCode) {
      sendJson(response, error.statusCode, { error: 'La solicitud no es válida.' });
      return;
    }
    console.error('Authentication API request failed:', error);
    sendJson(response, 500, { error: 'No se pudo completar la operación.' });
  }
});

server.listen(port, '0.0.0.0', () => {
  console.log(`Authentication API listening on port ${port}`);
});

async function shutdown() {
  server.close();
  await pool.end();
}

process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);
