part of 'owner.dart';

/// Stateless cryptographic helpers: random bytes, hex conversion,
/// key derivation and password generation.
class _CryptoAlgo {
  const _CryptoAlgo();

  /// Returns [length] cryptographically secure random values,
  /// each from 0 to `byteRange - 1`.
  List<int> _generateBytes(int length) {
    final gen = Random.secure();
    return List.generate(length, (_) => gen.nextInt(byteRange));
  }

  /// Returns a new random salt of [saltLength] bytes.
  List<int> generateSalt() => _generateBytes(saltLength);

  /// Encodes bytes as lowercase hex, padding each to at least two characters.
  String _bytesToHex(List<int> hash) =>
      hash.map((b) => b.toRadixString(radix).padLeft(2, '0')).join();

  /// Decodes a hex string, two characters per byte.
  ///
  /// Throws if [hex] has an odd length or contains invalid characters.
  List<int> _hexToBytes(String hex) {
    return [
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: radix),
    ];
  }

  /// Converts bytes to a hex string.
  String bytesToString(List<int> h) => _bytesToHex(h);

  /// Converts a hex string back to bytes.
  List<int> stringToBytes(String h) => _hexToBytes(h);

  /// Formats bytes as uppercase hex in hyphenated groups of four,
  /// for example `3FA9-0C1B`.
  String bytesToAppTextFormat(List<int> salt) {
    final text = _bytesToHex(salt).toUpperCase();
    return text.replaceAllMapped(RegExp(r'.{4}(?=.)'), (m) => '${m[0]}-');
  }

  /// Reverses [bytesToAppTextFormat]. Hyphens are ignored.
  List<int> appTextFormatToBytes(String salt) {
    final clean = salt.replaceAll('-', '');
    return _hexToBytes(clean);
  }

  /// PBKDF2-HMAC-SHA256 using [pbkdf2Iterations] and [pbkdf2Bits].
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

  /// Derives a deliberately slow hash of [password] with [salt].
  Future<List<int>> hashStrWithPBKDF2(String password, List<int> salt) =>
      _flutterPbkdf2(password, salt);

  /// Whether [a] and [b] are equal. For equal lengths, the comparison
  /// doesn't stop early at the first difference, to resist timing attacks.
  bool compareByteHashes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; ++i) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// HKDF-HMAC-SHA256, with [appNameVersion] as the salt.
  Future<List<int>> _flutterHkdf({
    required List<int> masterKey,
    required List<int> info,
    required int length,
  }) async {
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: length);
    final key = await hkdf.deriveKey(
      secretKey: SecretKey(masterKey),
      nonce: utf8.encode(appFastHashSalt),
      info: info,
    );
    return key.extractBytes();
  }

  /// Derives [keyLength] bytes specific to [site] and [counter].
  ///
  /// Fast by design: [masterKey] must already be a strong key,
  /// not a raw password.
  Future<List<int>> _fastHashBytesHKDF(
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
    return _flutterHkdf(masterKey: masterKey, info: info, length: keyLength);
  }

  /// Builds a password from [bytes] with at least one character from each
  /// entry of [characterTypes], then shuffles it.
  ///
  /// If [length] is less than the number of types, the result has one
  /// character per type and so is longer than [length].
  String _passwordGenerator(
    List<int> bytes,
    List<String> characterTypes,
    int length,
  ) {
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

  /// Generates a new random password.
  String generateRandomPassword({
    int length = stdGeneratedPasswordLength,
    List<String> characterTypes = const [lower, upper, digits, symbols],
  }) {
    final bytes = _generateBytes(keyLength);
    return _passwordGenerator(bytes, characterTypes, length);
  }

  /// Generates a reproducible password: the same arguments, with the same
  /// [appNameVersion], always give the same result.
  ///
  /// [site] is case and whitespace sensitive. Change [counter] to rotate
  /// the password.
  Future<String> generateDeterministicPassword(
    List<int> masterKey,
    String site, {
    required int counter,
    int length = stdGeneratedPasswordLength,
    List<String> characterTypes = const [lower, upper, digits, symbols],
  }) async {
    final bytes = await _fastHashBytesHKDF(masterKey, site, counter: counter);
    return _passwordGenerator(bytes, characterTypes, length);
  }
}

/// Exposes [_CryptoAlgo] to tests. It behaves identically.
@visibleForTesting
class TestCryptoAlgos extends _CryptoAlgo {
  TestCryptoAlgos();
}
