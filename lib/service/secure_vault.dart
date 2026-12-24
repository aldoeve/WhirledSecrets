part of 'owner.dart';

class _SecureVault {
  final _vault = const _Vault();
  final _algos = const _CryptoAlgo();

  const _SecureVault();

  Future<String> getSalt({bool getAppSalt = true}) async =>
      await _vault.getSalt(getAppSalt: getAppSalt) ??
      (throw CriticalInfoNotFound(
        name: getAppSalt ? appSaltKeyName : userSaltKeyName,
      ));

  Future<String> getCounter() async =>
      await _vault.getCounter() ??
      (throw CriticalInfoNotFound(name: pswdCounterName));

  Future<String> getUserHash() async =>
      await _vault.getUserHash() ??
      (throw CriticalInfoNotFound(name: userPwdHashKeyName));

  Future<void> writeSalt(String value, {bool writeAppSalt = true}) {
    if (!saltRe.hasMatch(value)) {
      throw ArgumentError.value(
        value,
        'salt must be 8 dash-separated groups of 4 uppercase hex characters',
      );
    }
    return _vault.writeSalt(value, writeAppSalt: writeAppSalt);
  }

  Future<void> writeCounter(String value) {
    final intValue = int.tryParse(value);
    if (intValue == null) {
      throw ArgumentError("Counter must be an integer value.");
    }
    if (intValue < 0 || intValue > maxInt) {
      throw ParameterRangeExceeded(lower: 0, upper: maxInt, got: intValue);
    }
    return _vault.writeCounter(value);
  }

  Future<void> writeAppHash(String h) {
    if (h.length != hashStrLength) {
      throw ArgumentError('Hash must have a length of 64.');
    }
    return _vault.writeAppHash(h);
  }

  Future<void> vaultSanityCheck() => _vault.vaultSanityCheck();

  Future<void> nuke() => _vault.nuke();

  List<int> generateSalt() => _algos.generateSalt();

  String byteHashToString(List<int> bytes) => _algos.bytesToString(bytes);

  List<int> stringToBytes(String h) => _algos.stringToBytes(h);

  String saltBytesToAppTextFormat(List<int> bytes) {
    if (bytes.length != saltLength) {
      throw ArgumentError('Salt must be $saltLength bytes.');
    }
    return _algos.bytesToAppTextFormat(bytes);
  }

  List<int> saltAppTextFormatToBytes(String salt) {
    if (salt.length != formatedSaltStrLength) {
      throw ArgumentError(
        'A well formated salt string should be $formatedSaltStrLength long.',
      );
    }
    return _algos.appTextFormatToBytes(salt);
  }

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
      throw ArgumentError('Salt must be $saltLength bytes.');
    }

    return _algos.hashStrWithPBKDF2(masterPassword, salt);
  }

  bool compareByteHashes(List<int> a, List<int> b) =>
      _algos.compareByteHashes(a, b);

  String generateRandomPassword({
    int length = stdGeneratedPasswordLength,
    List<String> characterTypes = const [lower, upper, digits, symbols],
  }) => _algos.generateRandomPassword(
    length: length,
    characterTypes: characterTypes,
  );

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

@visibleForTesting
class TestSecureVault extends _SecureVault {
  TestSecureVault();
}
