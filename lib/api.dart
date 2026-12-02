import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SigniApi {
  SigniApi({http.Client? client}) : _client = client ?? http.Client();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
  final http.Client _client;
  String? token;

  Future<dynamic> request(String method, String path, {Object? body}) async {
    http.StreamedResponse response;
    String raw;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Content-Type'] = 'application/json';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) request.body = jsonEncode(body);
      response = await _client
          .send(request)
          .timeout(const Duration(seconds: 15));
      raw = await response.stream.bytesToString().timeout(
        const Duration(seconds: 15),
      );
    } on http.ClientException {
      throw const ApiException('No se pudo conectar con la API local.');
    } on TimeoutException {
      throw const ApiException('La API local tardó demasiado en responder.');
    } on FormatException {
      throw const ApiException('La dirección de la API no es válida.');
    }
    dynamic data;
    try {
      data = jsonDecode(raw);
    } on FormatException {
      throw const ApiException('La API devolvió una respuesta inválida.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        data is Map && data['error'] is String
            ? data['error'] as String
            : 'La API rechazó la solicitud.',
      );
    }
    return data;
  }

  Future<bool> entrar(
    String correo,
    String contrasena, {
    String? nombre,
  }) async {
    final data = await request(
      'POST',
      nombre == null ? '/api/login' : '/api/register',
      body: {'correo': correo, 'contrasena': contrasena, 'nombre': ?nombre},
    ) as Map<String, dynamic>;
    token = data['token'] as String;
    return data['admin'] as bool;
  }

  Future<void> salir() async {
    try {
      if (token != null) await request('POST', '/api/logout');
    } finally {
      token = null;
    }
  }
}

SigniApi api = SigniApi();
