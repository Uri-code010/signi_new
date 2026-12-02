// Ejecutar únicamente contra una base de datos de prueba aislada.
const { test } = require('node:test');
const assert = require('node:assert/strict');

const base = process.env.SIGNI_TEST_API_URL;
if (!base || !/^http:\/\/127\.0\.0\.1:\d+$/.test(base)) {
  throw new Error('Configura SIGNI_TEST_API_URL con una API de prueba aislada en 127.0.0.1.');
}

async function call(method, path, body, token, origin) {
  const response = await fetch(`${base}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(origin ? { Origin: origin } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  return { status: response.status, body: await response.json() };
}

test('autenticación, permisos, progreso y gestión de lecciones', async () => {
  const email = `prueba-${Date.now()}@example.test`;
  const user = await call('POST', '/api/register', { nombre: 'Prueba', correo: email, contrasena: 'clave-prueba' });
  assert.equal(user.status, 201);
  assert.equal(user.body.admin, false);
  const token = user.body.token;
  assert.equal((await call('POST', '/api/login', { correo: email, contrasena: 'incorrecta' })).status, 401);
  assert.equal((await call('POST', '/api/register', { nombre: 'Prueba', correo: email, contrasena: 'clave-prueba' })).status, 409);
  assert.equal((await call('GET', '/api/admin/users', null, token)).status, 403);
  assert.equal((await call('GET', '/api/admin/users')).status, 401);
  assert.equal((await call('GET', '/api/lessons', null, token, 'https://ejemplo.test')).status, 403);

  const admin = await call('POST', '/api/login', { correo: 'admin@example.test', contrasena: 'prueba_temporal' });
  assert.equal(admin.status, 200);
  assert.equal(admin.body.admin, true);
  const adminToken = admin.body.token;
  const lessons = await call('GET', '/api/lessons', null, token);
  assert.equal(lessons.status, 200);
  for (const title of ['Presentación personal', 'Emociones', 'Transporte']) {
    const item = lessons.body.find((lesson) => lesson.titulo === title);
    assert.ok(item?.recurso.startsWith('https://'));
    assert.ok(item.practica.length > 0);
    assert.equal(item.vocab.length, 5);
  }
  assert.equal(lessons.body.length, 8);
  for (const lesson of lessons.body) {
    assert.ok(lesson.vocab.every((entry) => entry.sena.startsWith('https://')));
  }
  const first = lessons.body[0].id;
  assert.equal((await call('POST', '/api/progress', { lecciones: [{ id: first, estrellas: 3 }], memorama: 9 }, token)).status, 200);
  assert.equal((await call('POST', '/api/progress', { lecciones: [{ id: first, estrellas: 1 }], memorama: 12 }, token)).status, 200);
  const progress = await call('GET', '/api/progress', null, token);
  assert.equal(progress.body.lecciones[0].estrellas, 3);
  assert.equal(progress.body.memorama, 9);
  const users = await call('GET', '/api/admin/users', null, adminToken);
  const row = users.body.find((u) => u.correo === email);
  assert.equal(row.completadas, 1);
  assert.equal(row.estrellas, '3');
  assert.equal(row.memorama, 9);
  assert.equal(row.contrasena, undefined);
  const detail = await call('GET', `/api/admin/progress?user=${row.id}`, null, adminToken);
  assert.equal(detail.body[0].estrellas, 3);

  const content = {
    titulo: 'Lección de prueba', intro: 'Contenido de prueba',
    practica: 'Ensaya la seña frente al espejo.',
    recurso: 'https://example.test/demostracion',
    vocab: Array.from({ length: 5 }, (_, i) => ({ palabra: `Palabra ${i}` })),
  };
  assert.equal((await call('POST', '/api/admin/lessons', content, token)).status, 403);
  assert.equal((await call('POST', '/api/admin/lessons', { ...content, vocab: [] }, adminToken)).status, 400);
  assert.equal((await call('POST', '/api/admin/lessons', { ...content, recurso: 'http://example.test' }, adminToken)).status, 400);
  const created = await call('POST', '/api/admin/lessons', content, adminToken);
  assert.equal(created.status, 201);
  const id = created.body.id;
  assert.equal((await call('PUT', `/api/admin/lessons/${id}`, { ...content, titulo: 'Modificada' }, adminToken)).status, 200);
  const modified = (await call('GET', '/api/lessons', null, token)).body.find((l) => l.id === id);
  assert.equal(modified.titulo, 'Modificada');
  assert.equal(modified.practica, content.practica);
  assert.equal(modified.recurso, content.recurso);
  assert.equal((await call('DELETE', `/api/admin/lessons/${id}`, null, adminToken)).status, 200);
  assert.equal((await call('GET', '/api/lessons', null, token)).body.some((l) => l.id === id), false);
  assert.equal((await call('DELETE', '/api/progress', null, token)).status, 200);
  assert.deepEqual((await call('GET', '/api/progress', null, token)).body, { lecciones: [], memorama: 0 });
  assert.equal((await call('POST', '/api/logout', null, token)).status, 200);
  assert.equal((await call('GET', '/api/progress', null, token)).status, 401);
});
