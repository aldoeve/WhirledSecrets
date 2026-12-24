part of 'owner.dart';

class _Vault {
  final _storage = const FlutterSecureStorage();

  const _Vault();

  Future<bool> _keyExists(String keyName) => _storage.containsKey(key: keyName);

  Future<String?> _fetchKey(String keyName) => _storage.read(key: keyName);

  Future<void> _writeKey({required String keyName, required String value}) =>
      _storage.write(key: keyName, value: value);

  Future<String?> getSalt({bool getAppSalt = true}) =>
      _fetchKey(getAppSalt ? appSaltKeyName : userSaltKeyName);

  Future<String?> getCounter() => _fetchKey(pswdCounterName);

  Future<String?> getUserHash() => _fetchKey(userPwdHashKeyName);

  Future<void> writeSalt(String value, {bool writeAppSalt = true}) => _writeKey(
    keyName: writeAppSalt ? appSaltKeyName : userSaltKeyName,
    value: value,
  );

  Future<void> writeCounter(String value) =>
      _writeKey(keyName: pswdCounterName, value: value);

  Future<void> writeAppHash(String value) =>
      _writeKey(keyName: userPwdHashKeyName, value: value);

  Future<bool> vaultSanityCheck() async =>
      await _keyExists(appSaltKeyName) &&
      await _keyExists(userSaltKeyName) &&
      await _keyExists(pswdCounterName) &&
      await _keyExists(userPwdHashKeyName);

  Future<void> nuke() => _storage.deleteAll();
}

@visibleForTesting
class TestVault extends _Vault {
  TestVault();
}
