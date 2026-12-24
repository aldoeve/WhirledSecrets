part of 'owner.dart';

/// Wrapper around [FlutterSecureStorage] for the values the vault needs:
/// the app salt, user salt, password counter and user password hash.
///
/// All values are stored as strings. This class does no encoding, hashing
/// or encryption of its own; it relies on the platform's secure storage.
class _Vault {
  final _storage = const FlutterSecureStorage();

  const _Vault();

  /// Whether an entry exists under [keyName].
  Future<bool> _keyExists(String keyName) => _storage.containsKey(key: keyName);

  /// Reads the value under [keyName], or `null` if there is none.
  Future<String?> _fetchKey(String keyName) => _storage.read(key: keyName);

  /// Stores [value] under [keyName], replacing any existing value.
  Future<void> _writeKey({required String keyName, required String value}) =>
      _storage.write(key: keyName, value: value);

  /// Returns the app salt, or the user salt if [getAppSalt] is `false`.
  /// Returns `null` if that salt hasn't been written.
  Future<String?> getSalt({bool getAppSalt = true}) =>
      _fetchKey(getAppSalt ? appSaltKeyName : userSaltKeyName);

  /// Returns the stored password counter, or `null` if unset.
  Future<String?> getCounter() => _fetchKey(pswdCounterName);

  /// Returns the stored user password hash, or `null` if unset.
  Future<String?> getUserHash() => _fetchKey(userPwdHashKeyName);

  /// Stores [value] as the app salt, or as the user salt if
  /// [writeAppSalt] is `false`.
  Future<void> writeSalt(String value, {bool writeAppSalt = true}) => _writeKey(
    keyName: writeAppSalt ? appSaltKeyName : userSaltKeyName,
    value: value,
  );

  /// Stores the password counter.
  Future<void> writeCounter(String value) =>
      _writeKey(keyName: pswdCounterName, value: value);

  /// Stores the user password hash, as read by [getUserHash].
  Future<void> writeAppHash(String value) =>
      _writeKey(keyName: userPwdHashKeyName, value: value);

  /// Whether all four entries exist. Their contents aren't validated.
  Future<bool> vaultSanityCheck() async =>
      await _keyExists(appSaltKeyName) &&
      await _keyExists(userSaltKeyName) &&
      await _keyExists(pswdCounterName) &&
      await _keyExists(userPwdHashKeyName);

  /// Permanently deletes **every** entry in secure storage, not only the
  /// four used by this class.
  Future<void> nuke() => _storage.deleteAll();
}

/// Exposes [_Vault] to tests.
///
/// This is not a fake: it uses the same storage calls as [_Vault].
@visibleForTesting
class TestVault extends _Vault {
  TestVault();
}
