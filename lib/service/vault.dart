import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:whirled_secrets/consts/app_consts.dart';
import 'package:whirled_secrets/consts/vault_consts.dart';
import 'package:whirled_secrets/consts/secrets_consts.dart';

class _ByteStream {
  final List<int> _bytes;
  int _index = 0;

  _ByteStream(this._bytes);

  int next(int n) {
    final limit = 256 - (256 % n);

    while (_index < _bytes.length) {
      final v = _bytes[_index++];
      if (v < limit) return v % n;
    }

    throw StateError('out of bytes');
  }
}

class Vault {
  final _storage = const FlutterSecureStorage();

  Future<bool> _keyExists(String keyName) => _storage.containsKey(key: keyName);

  Future<String?> _fetchKey(String keyName) => _storage.read(key: keyName);

  Future<void> _writeKey(String keyName, String value) =>
      _storage.write(key: keyName, value: value);

  Future<String?> getSalt({bool getAppSalt = true}) {
    final key = getAppSalt ? appSaltKeyName : userSaltKeyName;
    return _fetchKey(key);
  }

  Future<String?> getCounter() => _fetchKey(pswdCounterName);

  Future<String?> getUserHash() => _fetchKey(userPwdHashKeyName);

  Future<void> writeSalt(String value, {writeAppSalt = true}) {
    final key = writeAppSalt ? appSaltKeyName : userSaltKeyName;
    return _writeKey(key, value);
  }

  Future<void> writeCounter(String value) => _writeKey(pswdCounterName, value);

  Future<void> writeUserHash(String value) =>
      _writeKey(userPwdHashKeyName, value);

  Future<void> nuke() => _storage.deleteAll();

  Future<bool> sanityCheck() async {
    return await _keyExists(appSaltKeyName) &&
        await _keyExists(userSaltKeyName) &&
        await _keyExists(userPwdHashKeyName);
  }

  List<int> _generateBytes({int length = saltLength}) {
    final gen = Random.secure();
    return List.generate(length, (_) => gen.nextInt(keyLength));
  }

  List<int> generateSalt() => _generateBytes();

  String _bytesToHex(List<int> hash) =>
      hash.map((b) => b.toRadixString(radix).padLeft(2, '0')).join();

  List<int> _hexToBytes(String hex) {
    return [
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: radix),
    ];
  }

  String byteHashToString(List<int> h) => _bytesToHex(h);
  List<int> stringHashToBytes(String h) => _hexToBytes(h);

  String saltToAppTextFormat(List<int> salt) {
    final text = _bytesToHex(salt).toUpperCase();
    return text.replaceAllMapped(RegExp(r'.{4}(?=.)'), (m) => '${m[0]}-');
  }

  List<int> appTextFormatToBytes(String salt) {
    final clean = salt.replaceAll('-', '');
    return _hexToBytes(clean);
  }

  Future<List<int>> _flutterPbkdf2(String password, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: pbkdf2Iterations,
      bits: pbkdf2Bits,
    );
    final key = await pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return key.extractBytes();
  }

  Future<List<int>> hashStrWithPBKDF2(String password, List<int> salt) =>
      _flutterPbkdf2(password, salt);

  bool compareByteHashes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; ++i) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  Future<List<int>> _flutterHkdf(
    List<int> masterKey,
    List<int> info,
    int length,
  ) async {
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: length);
    final key = await hkdf.deriveKey(
      secretKey: SecretKey(masterKey),
      nonce: utf8.encode(appNameVersion),
      info: info,
    );
    return key.extractBytes();
  }

  Future<List<int>> fastHashBytesHKDF(
    List<int> masterKey,
    String site, {
    int counter = 1,
  }) {
    final info = [
      ...utf8.encode('site'),
      0,
      ...utf8.encode(site),
      0,
      ...utf8.encode('$counter'),
    ];
    return _flutterHkdf(masterKey, info, keyLength);
  }

  Future<String> generatePassword(
    List<int> masterKey,
    String site, {
    bool deterministic = false,
    int counter = stdCounterStart,
    int length = stdPasswordLength,
    List<String> characterTypes = const [lower, upper, digits, symbols],
  }) async {
    final bytes = deterministic
        ? await fastHashBytesHKDF(masterKey, site, counter: counter)
        : _generateBytes(length: keyLength);
    final stream = _ByteStream(bytes);
    final all = characterTypes.join();

    final pswd = [for (final c in characterTypes) c[stream.next(c.length)]];

    while (pswd.length < length) {
      pswd.add(all[stream.next(all.length)]);
    }

    for (var i = pswd.length - 1; i > 0; --i) {
      final j = stream.next(i + 1);
      final t = pswd[i];
      pswd[i] = pswd[j];
      pswd[j] = t;
    }

    return pswd.join();
  }
}
