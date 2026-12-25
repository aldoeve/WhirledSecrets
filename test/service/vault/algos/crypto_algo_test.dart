import 'package:flutter_test/flutter_test.dart';
import 'package:whirled_secrets/consts/password_consts.dart';
import 'package:whirled_secrets/consts/secrets_consts.dart';
import 'package:whirled_secrets/consts/vault_consts.dart';
import 'package:whirled_secrets/exceptions/exceptions.dart';
import 'package:whirled_secrets/service/owner.dart';

final algos = TestCryptoAlgos();

const allTypes = [lower, upper, digits, symbols];
const site = 'example.com';

const masterPassword = 'correct horse battery';

/// PBKDF2 hash of [masterPassword] with [fixedSalt].
const masterPasswordHash =
    'bb06c8c0b1dd5bfd4e40f4e297a2d0e64da7ef94b4b8ec20989021c8b41536ad';

/// Fixed inputs for the known answers: bytes 0, 1, 2, ...
final fixedSalt = List.generate(saltLength, (i) => i);
final fixedKey = List.generate(32, (i) => i);

void main() {
  group('Salt tests', () {
    test('Salt has the right length and byte values', saltIsValid);
    test('Salts differ between calls', saltsDiffer);
  });

  group('Hex conversion tests', () {
    test('Encode as padded lowercase hex', encodeHex);
    test('Decode either case', decodeHex);
    test('Every byte survives a round trip', roundTripHex);
    test('Empty input gives empty output', convertEmptyHex);
    test('Throw on an odd length', throwOnOddHex);
    test('Throw on characters that are not hex', throwOnInvalidHex);
  });

  group('App text format tests', () {
    test('Format as uppercase groups of four', formatAppText);
    test('Do not end with a hyphen', formatWithoutTrailingHyphen);
    test('Formatted salt matches the expected shape', formattedSaltIsValid);
    test('Salt survives a round trip', roundTripAppText);
    test('Ignore hyphens when reading', ignoreHyphens);
  });

  group('Compare hashes tests', () {
    test('Equal hashes match', equalHashesMatch);
    test('A difference at any position fails', anyDifferenceFails);
    test('Different lengths fail', differentLengthsFail);
  });

  group('PBKDF2 tests', () {
    test('Match known answer', pbkdf2KnownAnswer);
    test('Match known answer for a non-ASCII password', pbkdf2KnownUnicodeAnswer);
    test('Salt changes the hash', pbkdf2SaltChangesHash);
  });

  group('Random password tests', () {
    test('Use the standard length and all types by default', randomDefaults);
    test('Respect the requested length', randomLengths);
    test('Use only the requested types', randomOnlyRequestedTypes);
    test('Always include every requested type', randomIncludesEveryType);
    test('Length below the number of types is raised', randomShortLength);
    test('Passwords differ between calls', randomPasswordsDiffer);
    test('Throw when the length needs too many bytes', randomTooLong);
    test('Throw when there are no character types', randomWithoutTypes);
  });

  group('Deterministic password tests', () {
    test('Match known answers', deterministicKnownAnswers);
    test('Same inputs give the same password', deterministicIsRepeatable);
    test('Any changed input changes the password', deterministicInputsMatter);
    test('Always include every requested type', deterministicIncludesEveryType);
    test('Respect length and types', deterministicLengthAndTypes);
  });
}

/// Whether [pswd] has at least one character from [type].
bool hasType(String pswd, String type) => pswd.split('').any(type.contains);

/// Checks that [pswd] has every one of [types] and nothing else.
void expectOnlyTypes(String pswd, List<String> types) {
  final allowed = types.join();
  expect(pswd.split(''), everyElement(isIn(allowed.split(''))));
  for (final type in types) {
    expect(hasType(pswd, type), isTrue, reason: '"$pswd" has none of "$type"');
  }
}

// ---- Salt ----

void saltIsValid() {
  final salt = algos.generateSalt();
  expect(salt, hasLength(saltLength));
  expect(salt, everyElement(inInclusiveRange(0, byteRange - 1)));
}

void saltsDiffer() {
  final salts = {
    for (var i = 0; i < 100; i++) algos.bytesToString(algos.generateSalt()),
  };
  expect(salts, hasLength(100));
}

// ---- Hex conversion ----

void encodeHex() {
  expect(algos.bytesToString([0, 1, 15, 16, 171, 255]), '00010f10abff');
}

void decodeHex() {
  expect(algos.stringToBytes('00010f10abff'), [0, 1, 15, 16, 171, 255]);
  expect(algos.stringToBytes('00010F10ABFF'), [0, 1, 15, 16, 171, 255]);
}

void roundTripHex() {
  final everyByte = List.generate(byteRange, (i) => i);
  expect(algos.stringToBytes(algos.bytesToString(everyByte)), everyByte);
}

void convertEmptyHex() {
  expect(algos.bytesToString([]), '');
  expect(algos.stringToBytes(''), isEmpty);
}

void throwOnOddHex() {
  expect(() => algos.stringToBytes('abc'), throwsA(isA<RangeError>()));
}

void throwOnInvalidHex() {
  expect(() => algos.stringToBytes('zz'), throwsA(isA<FormatException>()));
}

// ---- App text format ----

void formatAppText() {
  expect(algos.bytesToAppTextFormat([0x3f, 0xa9, 0x0c, 0x1b]), '3FA9-0C1B');
}

void formatWithoutTrailingHyphen() {
  expect(algos.bytesToAppTextFormat([]), '');
  expect(algos.bytesToAppTextFormat([0x3f, 0xa9]), '3FA9');
  expect(algos.bytesToAppTextFormat([0x3f, 0xa9, 0x0c]), '3FA9-0C');
}

void formattedSaltIsValid() {
  final text = algos.bytesToAppTextFormat(algos.generateSalt());
  expect(text, hasLength(formatedSaltStrLength));
  expect(text, matches(saltRe));
}

void roundTripAppText() {
  final salt = algos.generateSalt();
  expect(algos.appTextFormatToBytes(algos.bytesToAppTextFormat(salt)), salt);
}

void ignoreHyphens() {
  const bytes = [0x3f, 0xa9, 0x0c, 0x1b];
  expect(algos.appTextFormatToBytes('3FA9-0C1B'), bytes);
  expect(algos.appTextFormatToBytes('3FA90C1B'), bytes);
}

// ---- Compare hashes ----

void equalHashesMatch() {
  expect(algos.compareByteHashes([1, 2, 3], [1, 2, 3]), isTrue);
  expect(algos.compareByteHashes([], []), isTrue);
}

void anyDifferenceFails() {
  for (var i = 0; i < fixedKey.length; i++) {
    final changed = [...fixedKey]..[i] ^= 1;
    expect(
      algos.compareByteHashes(fixedKey, changed),
      isFalse,
      reason: 'position: $i',
    );
  }
}

void differentLengthsFail() {
  expect(algos.compareByteHashes([1, 2, 3], [1, 2]), isFalse);
  expect(algos.compareByteHashes([1, 2], [1, 2, 3]), isFalse);
  expect(algos.compareByteHashes([], [0]), isFalse);
}

// ---- PBKDF2 ----

// Expected hashes were computed with Python's hashlib.pbkdf2_hmac. If one of
// these fails, existing users can no longer unlock their vault.
Future<void> pbkdf2KnownAnswer() async {
  final hash = await algos.hashStrWithPBKDF2(masterPassword, fixedSalt);
  expect(algos.bytesToString(hash), masterPasswordHash);
  expect(algos.bytesToString(hash), hasLength(hashStrLength));
}

Future<void> pbkdf2KnownUnicodeAnswer() async {
  final hash = await algos.hashStrWithPBKDF2('pässwörd🔑', fixedSalt);
  expect(
    algos.bytesToString(hash),
    '516dbc4b3901032e2b670e1b131b0d1773aefa71ee438391fed9e24413813bf0',
  );
}

Future<void> pbkdf2SaltChangesHash() async {
  final otherSalt = [...fixedSalt]..[0] ^= 1;
  final hash = await algos.hashStrWithPBKDF2(masterPassword, otherSalt);
  expect(algos.bytesToString(hash), isNot(masterPasswordHash));
}

// ---- Random password ----

void randomDefaults() {
  final pswd = algos.generateRandomPassword();
  expect(pswd, hasLength(stdGeneratedPasswordLength));
  expectOnlyTypes(pswd, allTypes);
}

void randomLengths() {
  for (final length in [4, 5, 12, 50]) {
    expect(algos.generateRandomPassword(length: length), hasLength(length));
  }
}

void randomOnlyRequestedTypes() {
  for (final type in allTypes) {
    expectOnlyTypes(algos.generateRandomPassword(characterTypes: [type]), [type]);
  }
  expectOnlyTypes(
    algos.generateRandomPassword(characterTypes: [lower, digits]),
    [lower, digits],
  );
}

void randomIncludesEveryType() {
  // At this length there is room for exactly one character of each type.
  for (var i = 0; i < 200; i++) {
    expectOnlyTypes(
      algos.generateRandomPassword(length: allTypes.length),
      allTypes,
    );
  }
}

void randomShortLength() {
  final pswd = algos.generateRandomPassword(length: 1);
  expect(pswd, hasLength(allTypes.length));
  expectOnlyTypes(pswd, allTypes);
}

void randomPasswordsDiffer() {
  final pswds = {for (var i = 0; i < 100; i++) algos.generateRandomPassword()};
  expect(pswds, hasLength(100));
}

void randomTooLong() {
  // Each character needs at least one byte, and only keyLength are generated.
  expect(
    () => algos.generateRandomPassword(length: keyLength + 1),
    throwsA(isA<ByteStreamExhaustedEntropy>()),
  );
}

void randomWithoutTypes() {
  expect(
    () => algos.generateRandomPassword(characterTypes: []),
    throwsA(isA<ParameterRangeExceeded>()),
  );
}

// ---- Deterministic password ----

// Expected passwords were computed with a separate Python implementation. If
// one of these fails, every password users have already generated will change.
Future<void> deterministicKnownAnswers() async {
  expect(
    await algos.generateDeterministicPassword(fixedKey, site, counter: 1),
    '=ff5+42P!^fqeNjbfD0R',
  );
  expect(
    await algos.generateDeterministicPassword(fixedKey, site, counter: 2),
    r'2k9i+$3?sDqO3kHHA9CI',
  );
  expect(
    await algos.generateDeterministicPassword(fixedKey, 'exämple.com', counter: 1),
    'IQH86_h1%KkZUsfg8KKy',
  );
  expect(
    await algos.generateDeterministicPassword(
      fixedKey,
      site,
      counter: 1,
      length: 12,
      characterTypes: [lower, digits],
    ),
    'xfheg95dtlg8',
  );
}

Future<void> deterministicIsRepeatable() async {
  final a = await algos.generateDeterministicPassword(fixedKey, site, counter: 1);
  final b = await TestCryptoAlgos().generateDeterministicPassword(
    [...fixedKey],
    site,
    counter: 1,
  );
  expect(a, b);
}

Future<void> deterministicInputsMatter() async {
  final otherKey = [...fixedKey]..[0] ^= 1;
  final pswds = {
    await algos.generateDeterministicPassword(fixedKey, site, counter: 1),
    await algos.generateDeterministicPassword(otherKey, site, counter: 1),
    await algos.generateDeterministicPassword(fixedKey, site, counter: 2),
    await algos.generateDeterministicPassword(fixedKey, 'other.com', counter: 1),
    // The site is case and whitespace sensitive.
    await algos.generateDeterministicPassword(fixedKey, 'Example.com', counter: 1),
    await algos.generateDeterministicPassword(fixedKey, '$site ', counter: 1),
  };
  expect(pswds, hasLength(6));
}

Future<void> deterministicIncludesEveryType() async {
  for (var counter = 0; counter < 100; counter++) {
    final pswd = await algos.generateDeterministicPassword(
      fixedKey,
      site,
      counter: counter,
      length: allTypes.length,
    );
    expectOnlyTypes(pswd, allTypes);
  }
}

Future<void> deterministicLengthAndTypes() async {
  final pswd = await algos.generateDeterministicPassword(
    fixedKey,
    site,
    counter: 1,
    length: 30,
    characterTypes: [upper, symbols],
  );
  expect(pswd, hasLength(30));
  expectOnlyTypes(pswd, [upper, symbols]);
}
