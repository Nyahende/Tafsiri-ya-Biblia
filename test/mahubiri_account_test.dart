import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/mahubiri_account_service.dart';

class MemoryStore implements AccountTokenStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async { this.value = value; }
  @override
  Future<void> delete() async { value = null; }
}

final access1 = List.filled(43, 'a').join();
final refresh1 = List.filled(43, 'b').join();
final access2 = List.filled(43, 'c').join();
final refresh2 = List.filled(43, 'd').join();
const profile = {'id': 1, 'email': 'test@example.com', 'full_name': 'Test User', 'email_verified': true};

void main() {
  late HttpServer server;
  late MemoryStore store;
  late String base;
  late List<String> calls;
  late bool revokeRefresh;

  setUp(() async {
    store = MemoryStore();
    calls = [];
    revokeRefresh = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://127.0.0.1:${server.port}';
    server.listen((request) async {
      final path = request.uri.path;
      calls.add(path);
      final body = await utf8.decoder.bind(request).join();
      final data = body.isEmpty ? <String, dynamic>{} : jsonDecode(body) as Map<String, dynamic>;
      final response = request.response;
      response.headers.contentType = ContentType.json;
      Map<String, dynamic> result = {};
      if (path.endsWith('/login/')) {
        if (data['password'] != 'example-password') {
          response.statusCode = 401;
        } else {
          result = {'access_token': access1, 'refresh_token': refresh1, 'expires_in': 900, 'user': profile};
        }
      } else if (path.endsWith('/verify-email/') || path.endsWith('/reset-password/')) {
        if (data['email'] != 'test@example.com' || data['token'] != '01234') {
          response.statusCode = 400;
        }
      } else if (path.endsWith('/refresh/')) {
        if (revokeRefresh || data['token'] != refresh1) {
          response.statusCode = 401;
        } else {
          result = {'access_token': access2, 'refresh_token': refresh2, 'expires_in': 900};
        }
      } else if (path.endsWith('/me/')) {
        final auth = request.headers.value('authorization');
        if (auth != 'Bearer $access1' && auth != 'Bearer $access2') {
          response.statusCode = 401;
        } else {
          result = profile;
        }
      } else if (path.endsWith('/logout/')) {
        response.statusCode = 204;
      } else if (path.endsWith('/engagement/')) {
        result = {'liked': request.headers.value('authorization') != null};
      } else {
        response.statusCode = 404;
      }
      if (response.statusCode != 204) response.write(jsonEncode(result));
      await response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('Login stores only refresh token and origin, not password or access', () async {
    final api = MahubiriAccountService(baseUrl: base, store: store);
    await api.login('test@example.com', 'example-password');
    expect(api.user?.fullName, 'Test User');
    expect(jsonDecode(store.value!), {'origin': base, 'refresh': refresh1});
    expect(store.value, isNot(contains('example-password')));
    expect(store.value, isNot(contains(access1)));
  });

  test('Restore rotates refresh token and fetches identity once', () async {
    final first = MahubiriAccountService(baseUrl: base, store: store);
    await first.login('test@example.com', 'example-password');
    final second = MahubiriAccountService(baseUrl: base, store: store);
    await Future.wait([second.restore(), second.restore()]);
    expect(second.user?.email, 'test@example.com');
    expect(jsonDecode(store.value!)['refresh'], refresh2);
    expect(calls.where((p) => p.endsWith('/refresh/')).length, 1);
  });

  test('Expired refresh removes local session', () async {
    final first = MahubiriAccountService(baseUrl: base, store: store);
    await first.login('test@example.com', 'example-password');
    revokeRefresh = true;
    final second = MahubiriAccountService(baseUrl: base, store: store);
    await second.restore();
    expect(second.user, isNull);
    expect(store.value, isNull);
  });

  test('Logout revokes session and clears secure store', () async {
    final api = MahubiriAccountService(baseUrl: base, store: store);
    await api.login('test@example.com', 'example-password');
    expect(await api.logout(), isTrue);
    expect(api.user, isNull);
    expect(store.value, isNull);
    expect(calls.last, endsWith('/logout/'));
  });

  test('Anonymous and authenticated requests have distinct authorization', () async {
    final api = MahubiriAccountService(baseUrl: base, store: store);
    const path = '/api/v1/mahubiri/sermons/123/engagement/';
    expect((await api.publicRequest(path))['liked'], isFalse);
    await api.login('test@example.com', 'example-password');
    expect((await api.privateRequest('GET', path))['liked'], isTrue);
  });

  test('Credentials not sent over arbitrary debug HTTP hosts', () async {
    final api = MahubiriAccountService(baseUrl: 'http://example.com', store: store);
    await expectLater(api.login('test@example.com', 'example-password'), throwsA(isA<AccountException>()));
    expect(store.value, isNull);
  });

  test('Email codes preserve leading zero and include account email', () async {
    final api = MahubiriAccountService(baseUrl: base, store: store);
    await api.verify('test@example.com', '01234', 'example-password');
    await api.reset('test@example.com', '01234', 'new-example-password');
    expect(calls, containsAllInOrder(['/api/v1/accounts/verify-email/', '/api/v1/accounts/reset-password/']));
  });

  test('Invalid login does not retain session', () async {
    final api = MahubiriAccountService(baseUrl: base, store: store);
    await expectLater(api.login('test@example.com', 'bad'), throwsA(isA<AccountException>()));
    expect(api.user, isNull);
    expect(store.value, isNull);
  });
}
