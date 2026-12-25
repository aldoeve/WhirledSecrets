part of 'owner.dart';

/// Single entry point to the vault: validates input, then delegates storage
/// to [_Vault] and cryptography to [_CryptoAlgo].
class _SecureVault {
  final _vault = const _Vault();
  final _algos = const _CryptoAlgo();

  const _SecureVault();

  /// Returns the app salt, or the user salt if [getAppSalt] is `false`.
  ///
  /// Throws [CriticalInfoNotFound] if it isn't stored.
  Future<String> getSalt({bool getAppSalt = true}) async =>
      await _vault.getSalt(getAppSalt: getAppSalt) ??
      (throw CriticalInfoNotFound(
        name: getAppSalt ? appSaltKeyName : userSaltKeyName,
      ));

  /// Returns the stored counter.
  ///
  /// Throws [CriticalInfoNotFound] if it isn't stored.
  Future<String> getCounter() async =>
      await _vault.getCounter() ??
      (throw CriticalInfoNotFound(name: pswdCounterName));

  /// Returns the stored user password hash.
  ///
  /// Throws [CriticalInfoNotFound] if it isn't stored.
  Future<String> getUserHash() async =>
      await _vault.getUserHash() ??
      (throw CriticalInfoNotFound(name: userPwdHashKeyName));

  /// Stores a salt in app text format, as the app salt unless
  /// [writeAppSalt] is `false`.
  ///
  /// Throws [ArgumentError] if [value] doesn't match [saltRe].
  Future<void> writeSalt(String value, {bool writeAppSalt = true}) {
    if (!saltRe.hasMatch(value)) {
      throw ArgumentError.value(
        value,
        'salt must be 8 dash-separated groups of 4 uppercase hex characters',
      );
    }
    return _vault.writeSalt(value, writeAppSalt: writeAppSalt);
  }

  /// Stores the counter.
  ///
  /// Throws [ArgumentError] if [value] isn't an integer, or
  /// [ParameterRangeExceeded] if it's outside 0 to [maxInt].
  Future<void> writeCounter(String value) {
    final intValue = int.tryParse(value);
    if (intValue == null) {
      throw ArgumentError.value(value, "Counter must be an integer value.");
    }
    if (intValue < 0 || intValue > maxInt) {
      throw ParameterRangeExceeded(lower: 0, upper: maxInt, got: intValue);
    }
    return _vault.writeCounter(value);
  }

  /// Stores the user password hash.
  ///
  /// Throws [ArgumentError] unless [h] is [hashStrLength] characters long.
  Future<void> writeAppHash(String h) {
    if (h.length != hashStrLength) {
      throw ArgumentError.value(h, 'Hash must have a length of 64.');
    }
    return _vault.writeAppHash(h);
  }

  /// Runs the check for required entries.
  Future<bool> vaultSanityCheck() => _vault.vaultSanityCheck();

  /// Permanently deletes everything in secure storage.
  Future<void> nuke() => _vault.nuke();

  /// Returns a new random salt of [saltLength] bytes.
  List<int> generateSalt() => _algos.generateSalt();

  /// Converts bytes to a hex string.
  String byteHashToString(List<int> bytes) => _algos.bytesToString(bytes);

  /// Converts a hex string to bytes.
  List<int> stringToBytes(String h) => _algos.stringToBytes(h);

  /// Formats a salt as hyphenated uppercase hex.
  ///
  /// Throws [ArgumentError] unless [bytes] has [saltLength] elements.
  String saltBytesToAppTextFormat(List<int> bytes) {
    if (bytes.length != saltLength) {
      throw ArgumentError.value(bytes, 'Salt must be $saltLength bytes.');
    }
    return _algos.bytesToAppTextFormat(bytes);
  }

  /// Converts a formatted salt back to bytes.
  ///
  /// Throws [ArgumentError] if the length is wrong.
  List<int> saltAppTextFormatToBytes(String salt) {
    if (salt.length != formatedSaltStrLength) {
      throw ArgumentError.value(
        salt,
        'A well formated salt string should be $formatedSaltStrLength long.',
      );
    }
    return _algos.appTextFormatToBytes(salt);
  }

  /// Hashes the master password with PBKDF2.
  ///
  /// Throws [ParameterRangeExceeded] if the password length is outside
  /// [stdUserPswdLength] to [maxInt], or [ArgumentError] if [salt] isn't
  /// [saltLength] bytes.
  Future<List<int>> hashRawPswd(String masterPassword, List<int> salt) {
    if (masterPassword.length < stdUserPswdLength ||
        masterPassword.length > maxInt) {
      throw ParameterRangeExceeded(
        lower: stdUserPswdLength,
        upper: maxInt,
        got: masterPassword.length,
      );
    }
    if (salt.length != saltLength) {
      throw ArgumentError.value(salt, 'Salt must be $saltLength bytes.');
    }

    return _algos.hashStrWithPBKDF2(masterPassword, salt);
  }

  /// Whether two hashes are equal, using a timing-resistant comparison.
  bool compareByteHashes(List<int> a, List<int> b) =>
      _algos.compareByteHashes(a, b);

  /// Generates a new random password.
  String generateRandomPassword({
    int length = stdGeneratedPasswordLength,
    List<String> characterTypes = const [lower, upper, digits, symbols],
  }) => _algos.generateRandomPassword(
    length: length,
    characterTypes: characterTypes,
  );

  /// Generates a reproducible password for [site] and [counter].
  Future<String> generateDeterministicPassword(
    List<int> masterKey,
    String site, {
    required int counter,
    int length = stdGeneratedPasswordLength,
    List<String> characterTypes = const [lower, upper, digits, symbols],
  }) => _algos.generateDeterministicPassword(
    masterKey,
    site,
    counter: counter,
    length: length,
    characterTypes: characterTypes,
  );
}

/// Exposes [_SecureVault] to tests. It uses the real storage calls.
@visibleForTesting
class TestSecureVault extends _SecureVault {
  TestSecureVault();
}
