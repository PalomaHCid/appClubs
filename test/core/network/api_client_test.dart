import 'dart:convert';

import 'package:app_clubs/core/network/api_client.dart';
import 'package:app_clubs/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient _client(MockClientHandler handler, {String? token}) {
  return ApiClient(
    httpClient: MockClient(handler),
    baseUrl: 'http://api.test/api',
    tokenProvider: () async => token,
  );
}

http.Response _json(int status, Object body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('devuelve solo data en una respuesta exitosa', () async {
    late http.Request sent;
    final api = _client((request) async {
      sent = request;
      return _json(200, {
        'ok': true,
        'data': {'token': 'abc'},
      });
    });

    final data = await api.post<Map<String, dynamic>>(
      '/auth/login',
      body: {'correoPersonal': 'a@b.com', 'password': 'x'},
      auth: false,
    );

    expect(data, {'token': 'abc'});
    expect(sent.url.toString(), 'http://api.test/api/auth/login');
    expect(sent.headers.containsKey('Authorization'), isFalse);
    expect(jsonDecode(sent.body), {
      'correoPersonal': 'a@b.com',
      'password': 'x',
    });
  });

  test('convierte el error del back en ApiException con details', () async {
    final api = _client(
      (_) async => _json(400, {
        'ok': false,
        'error': {
          'message': 'Datos inválidos',
          'details': [
            'correoPersonal es obligatorio',
            'password es obligatoria',
          ],
        },
      }),
    );

    await expectLater(
      api.post<Object?>('/auth/login', body: {}, auth: false),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.message, 'message', 'Datos inválidos')
            .having((e) => e.details, 'details', hasLength(2)),
      ),
    );
  });

  test('un 401 con token avisa que la sesión expiró', () async {
    final api = _client((request) async {
      expect(request.headers['Authorization'], 'Bearer tok');
      return _json(401, {
        'ok': false,
        'error': {'message': 'La sesión expiró, inicia sesión de nuevo'},
      });
    }, token: 'tok');

    final events = <ApiException>[];
    api.unauthorizedEvents.listen(events.add);

    await expectLater(
      api.get<Object?>('/auth/me'),
      throwsA(isA<ApiException>()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(events.single.message, 'La sesión expiró, inicia sesión de nuevo');
  });

  test('un 401 sin token (login fallido) no cierra la sesión', () async {
    final api = _client(
      (_) async => _json(401, {
        'ok': false,
        'error': {'message': 'Correo o contraseña incorrectos'},
      }),
    );

    final events = <ApiException>[];
    api.unauthorizedEvents.listen(events.add);

    await expectLater(
      api.post<Object?>('/auth/login', body: {}, auth: false),
      throwsA(isA<ApiException>()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(events, isEmpty);
  });

  test('error sin JSON usa un mensaje según el código', () async {
    final api = _client((_) async => http.Response('Bad Gateway', 502));

    await expectLater(
      api.get<Object?>('/clubs'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('servidor'),
        ),
      ),
    );
  });

  test('sin conexión lanza ApiException de red', () async {
    final api = _client((_) async => throw http.ClientException('refused'));

    await expectLater(
      api.get<Object?>('/clubs'),
      throwsA(
        isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.network),
      ),
    );
  });
}
