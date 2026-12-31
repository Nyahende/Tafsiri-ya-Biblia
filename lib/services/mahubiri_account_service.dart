import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/mahubiri_account.dart';

class AccountException implements Exception {
  const AccountException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Injectable storage for tests. The app stores refresh tokens only in the
/// platform's secure store, never in shared_preferences or logs.
abstract class AccountTokenStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureAccountTokenStore implements AccountTokenStore {
  static const _key = 'jifunze_biblia_mahubiri_session_v1';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// All session operations are serialized: the server rotates refresh tokens,
/// so simultaneous refreshes must never use the same one twice.
class MahubiriAccountService extends ChangeNotifier {
  MahubiriAccountService({String? baseUrl, AccountTokenStore? store})
    : _base = baseUrl ?? const String.fromEnvironment('MAHUBIRI_API_BASE'),
      _store = store ?? SecureAccountTokenStore();

  static final instance = MahubiriAccountService();
  final String _base;
  final AccountTokenStore _store;
  Future<void> _tail = Future<void>.value();
  bool _loaded = false;
  String? _access;
  String? _refresh;
  DateTime? _expires;
  MahubiriAccount? _user;

  MahubiriAccount? get user => _user;

  Uri get _origin {
    final parsed = Uri.tryParse(_base.trim());
    final local =
        parsed != null &&
        kDebugMode &&
        parsed.scheme == 'http' &&
        const {'127.0.0.1', 'localhost', '10.0.2.2'}.contains(parsed.host);
    if (parsed == null ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty ||
        parsed.hasQuery ||
        parsed.hasFragment ||
        (parsed.path.isNotEmpty && parsed.path != '/') ||
        (parsed.scheme != 'https' && !local)) {
      throw const AccountException('Huduma ya akaunti bado haijasanidiwa.');
    }
    return parsed.replace(path: '');
  }

  Future<T> _serial<T>(Future<T> Function() work) {
    final next = _tail.then((_) => work());
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? data,
    String? token,
    Map<String, String>? query,
  }) async {
    if (!path.startsWith('/api/v1/')) {
      throw const AccountException('Anwani ya huduma si halali.');
    }
    final uri = _origin.replace(path: path, queryParameters: query);
    const timeout = Duration(seconds: 20);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.openUrl(method, uri).timeout(timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (data != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(data));
      }
      final response = await request.close().timeout(timeout);
      final code = response.statusCode;
      if (code == 204) return {};
      if (code < 200 || code >= 300) {
        throw AccountException(switch (code) {
          400 =>
            'Taarifa ulizoingiza si sahihi. Hakikisha nenosiri, msimbo na taarifa zako.',
          401 => 'Taarifa za kuingia si sahihi au akaunti haijathibitishwa.',
          403 => 'Kitendo hiki hakiruhusiwi.',
          404 => 'Taarifa hii haipatikani kwa sasa.',
          429 => 'Umejaribu mara nyingi. Subiri kidogo kisha ujaribu tena.',
          _ => 'Huduma haipatikani kwa sasa. Jaribu tena.',
        }, status: code);
      }
      final body = await utf8.decoder.bind(response).join().timeout(timeout);
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const AccountException('Jibu la seva halieleweki.');
      }
      return decoded;
    } on AccountException {
      rethrow;
    } catch (_) {
      throw const AccountException(
        'Imeshindikana kuunganisha. Angalia intaneti na ujaribu tena.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _account(
    String endpoint,
    Map<String, dynamic> data, {
    String? token,
    String method = 'POST',
  }) => _send(method, '/api/v1/accounts/$endpoint/', data: data, token: token);

  Future<void> _loadStored() async {
    if (_loaded) return;
    final raw = await _store.read();
    _loaded = true;
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['origin'] == _origin.toString() &&
          json['refresh'] is String &&
          _validToken(json['refresh'] as String)) {
        _refresh = json['refresh'] as String;
      }
    } catch (_) {
      // A malformed or different-origin token is never sent to the backend.
    }
  }

  bool _validToken(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(value);

  Future<void> _adopt(Map<String, dynamic> json) async {
    final access = json['access_token'];
    final refresh = json['refresh_token'];
    final expires = json['expires_in'];
    if (access is! String ||
        refresh is! String ||
        expires is! int ||
        !_validToken(access) ||
        !_validToken(refresh) ||
        expires < 1) {
      throw const AccountException('Jibu la akaunti halieleweki.');
    }
    // One secure-store write preserves the current refresh token + origin.
    try {
      await _store.write(
        jsonEncode({'origin': _origin.toString(), 'refresh': refresh}),
      );
    } catch (_) {
      // The new session cannot safely be retained. Best-effort revocation.
      try {
        await _account('logout', {}, token: access);
      } catch (_) {}
      _access = null;
      _refresh = null;
      _expires = null;
      _user = null;
      notifyListeners();
      throw const AccountException(
        'Imeshindikana kuhifadhi akaunti kwa usalama.',
      );
    }
    _access = access;
    _refresh = refresh;
    _expires = DateTime.now().add(Duration(seconds: expires));
  }

  Future<void> _clear() async {
    _access = null;
    _refresh = null;
    _expires = null;
    _user = null;
    _loaded = true;
    notifyListeners();
    try {
      await _store.delete();
    } catch (_) {
      // Never report success while a refresh token may still be stored.
      throw const AccountException(
        'Akaunti imeondolewa kwenye kumbukumbu ya muda; hifadhi salama haikufutika. Jaribu tena.',
      );
    }
  }

  Future<bool> _ensureAccess({bool force = false}) async {
    await _loadStored();
    if (!force &&
        _access != null &&
        _expires != null &&
        _expires!.isAfter(DateTime.now().add(const Duration(seconds: 30)))) {
      return true;
    }
    final refresh = _refresh;
    if (refresh == null) return false;
    try {
      await _adopt(await _account('refresh', {'token': refresh}));
      return true;
    } on AccountException catch (e) {
      if (e.status == 401) {
        await _clear();
        return false;
      }
      rethrow;
    }
  }

  Future<void> _readProfile() async {
    final profile = await _send('GET', '/api/v1/accounts/me/', token: _access);
    _user = MahubiriAccount.fromJson(profile);
    notifyListeners();
  }

  Future<void> restore() => _serial(() async {
    if (_user != null) return;
    if (!await _ensureAccess()) return;
    try {
      await _readProfile();
    } on AccountException catch (e) {
      if (e.status != 401) rethrow;
      if (await _ensureAccess(force: true)) await _readProfile();
    }
  });

  Future<void> login(String email, String password) => _serial(() async {
    final json = await _account('login', {
      'email': email.trim(),
      'password': password,
    });
    final profile = MahubiriAccount.fromJson(
      Map<String, dynamic>.from(json['user'] as Map),
    );
    await _adopt(json);
    _loaded = true;
    _user = profile;
    notifyListeners();
  });

  Future<void> register(
    String name,
    String email,
    String password, {
    required bool adultConfirmed,
    required bool privacyAcknowledged,
  }) async {
    if (!adultConfirmed || !privacyAcknowledged) {
      throw const AccountException(
        'Thibitisha umri na Sera ya Faragha kwanza.',
      );
    }
    await _account('register', {
      'full_name': name.trim(),
      'email': email.trim(),
      'password': password,
      'adult_confirmed': adultConfirmed,
      'privacy_acknowledged': privacyAcknowledged,
    });
  }

  Future<void> confirmRegistration() => _serial(() async {
    final json = await _private(
      'POST',
      '/api/v1/accounts/confirm-registration/',
      data: {'adult_confirmed': true, 'privacy_acknowledged': true},
    );
    _user = MahubiriAccount.fromJson(json);
    notifyListeners();
  });

  Future<void> verify(String email, String code, String password) async {
    await _account('verify-email', {
      'email': email.trim(),
      'token': code.trim(),
      'password': password,
    });
  }

  Future<void> resend(String email) async {
    await _account('resend-verification', {'email': email.trim()});
  }

  Future<void> forgot(String email) async {
    await _account('forgot-password', {'email': email.trim()});
  }

  Future<void> reset(String email, String code, String password) =>
      _serial(() async {
        await _account('reset-password', {
          'email': email.trim(),
          'token': code.trim(),
          'new_password': password,
        });
        await _clear();
      });

  Future<Map<String, dynamic>> _private(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
  }) async {
    if (!await _ensureAccess()) {
      throw const AccountException(
        'Ingia kwenye akaunti yako kwanza.',
        status: 401,
      );
    }
    try {
      return await _send(
        method,
        path,
        data: data,
        token: _access,
        query: query,
      );
    } on AccountException catch (e) {
      if (e.status != 401) rethrow;
      if (!await _ensureAccess(force: true)) {
        throw const AccountException(
          'Ingia tena kwenye akaunti yako.',
          status: 401,
        );
      }
      try {
        return await _send(
          method,
          path,
          data: data,
          token: _access,
          query: query,
        );
      } on AccountException catch (second) {
        if (second.status == 401) {
          await _clear();
        }
        rethrow;
      }
    }
  }

  Future<Map<String, dynamic>> privateRequest(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
  }) => _serial(() => _private(method, path, data: data, query: query));

  Future<Map<String, dynamic>> publicRequest(
    String path, {
    Map<String, String>? query,
  }) => _send('GET', path, query: query);

  Future<void> updateName(String name) => _serial(() async {
    final json = await _private(
      'PATCH',
      '/api/v1/accounts/me/',
      data: {'full_name': name.trim()},
    );
    _user = MahubiriAccount.fromJson(json);
    notifyListeners();
  });

  Future<void> changePassword(String oldPassword, String newPassword) =>
      _serial(() async {
        await _private(
          'POST',
          '/api/v1/accounts/change-password/',
          data: {'password': oldPassword, 'new_password': newPassword},
        );
        await _clear();
      });

  Future<void> deleteAccount(String password) => _serial(() async {
    await _private(
      'POST',
      '/api/v1/accounts/delete/',
      data: {'password': password},
    );
    await _clear();
  });

  /// A failed server revocation still removes the local session. The caller
  /// informs the user that server revocation could not be confirmed.
  Future<bool> logout() => _serial(() async {
    var revoked = false;
    try {
      if (await _ensureAccess()) {
        await _private('POST', '/api/v1/accounts/logout/');
      }
      revoked = true;
    } catch (_) {
      revoked = false;
    }
    await _clear();
    return revoked;
  });
}
