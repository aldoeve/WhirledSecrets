import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:whirled_secrets/consts/app_consts.dart';

import 'package:whirled_secrets/consts/secrets_consts.dart';

class _ByteStream {
  final List<int> _bytes;
  int _i = 0;
  _ByteStream(this._bytes);

  int next(int n) {
    final limit = 256 - (256 % n);
    while (_i < _bytes.length) {
      final v = _bytes[_i++];
      if (v < limit) return v % n;
    }
    throw StateError('out of bytes');
  }
}

class Vault {
  final _storage = const FlutterSecureStorage();

  Future<bool> _keyExists(String keyName) async {
    return await _storage.containsKey(key: keyName);
  }
  Future<String?> _fetchKey(String keyName) async {
    return await _storage.read(key: keyName);
  }
  Future<void> _writeKey(String keyName, String value) async {
    return await _storage.write(key: keyName, value: value);
  }
  Future<String?> getSalt() async {
    return await _fetchKey(appSaltName);
  }
  Future<String?> getUserHash() async {
    return await _fetchKey(userHashName);
  }
  Future<void> writeSalt(String value) async {
    return await _writeKey(appSaltName, value);
  }
  Future<void> writeUserHash(String value) async {
    return await _writeKey(userHashName, value);
  }
  Future<void> nuke() async {
    await _storage.deleteAll();
  }
  Future<bool> sanityCheck() async {
    return await _keyExists(appSaltName) && 
           await _keyExists(userHashName);
  }
  List<int> generateSalt() {
    final ranGenerator = Random.secure();
    return List.generate(saltLength, (_) => ranGenerator.nextInt(keyLength));
  }
  String bytesToHex(List<int> hash) {
    return hash.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
  List<int> hexToBytes(String hex) {
    return [
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ];
  }
  String saltToText(List<int> salt) {
    String text = bytesToHex(salt).toUpperCase();
    text = text.replaceAllMapped(RegExp(r'.{4}(?=.)'), (m) => '${m[0]}-');
    return text;
  }
  List<int> humanreadableSaltToBytes(String salt) {
    final clean = salt.replaceAll('-', '');
    return [
      for (var i = 0; i < clean.length; i += 2)
        int.parse(clean.substring(i, i + 2), radix: radix)
    ];
  }
  Future<List<int>> deriveHash(String password, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(), 
      iterations: pbkdf2Iterations, 
      bits: pbkdf2Bits
    );
    final key = await pbkdf2.deriveKeyFromPassword(
      password: password, 
      nonce: salt
    );
    return key.extractBytes();
  }
  bool compareHashes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; ++i) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
  Future<List<int>> _hkdf(List<int> masterKey, List<int> info, int length) async {
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: length);
    final key = await hkdf.deriveKey(
      secretKey: SecretKey(masterKey),
      nonce: utf8.encode('whirled-secrets-v1'),
      info: info,
    );
    return key.extractBytes();
  }
  Future<List<int>> fastHash(List<int> masterKey, String site, {int counter = 1}) {
    final info = [
      ...utf8.encode('site'), 0,
      ...utf8.encode(site), 0,
      ...utf8.encode('$counter'),
    ];
    return _hkdf(masterKey, info, keyLength);
  }
  Future<String> _generatePassword(
    List<int> masterKey, 
    String site,
    {
      bool deterministic = false,
      int counter = startCounter,
      int length = stdPasswordLength,
      List<String> characterTypes = const [lower, upper, digits, symbols]
    }) async {
      final bytes = deterministic ? 
        await fastHash(masterKey, site, counter: counter) :
        generateSalt();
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