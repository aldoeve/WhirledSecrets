import 'package:flutter_test/flutter_test.dart';
import 'package:whirled_secrets/consts/secrets_consts.dart';
import 'package:whirled_secrets/exceptions/exceptions.dart';
import 'package:whirled_secrets/service/owner.dart';

void main() {
  group('ByteStream tests', () {
    test('Prevent too low a max', throwOnTooLowAMax);
    test('Prevent too high a max', throwOnTooHighAMax);
    test('Report the range and value of a bad max', reportBadMaxDetails);
    test('Accept the lowest and highest max', acceptBoundaryMaxes);
    test('Bad max does not consume bytes', badMaxConsumesNothing);
    test('Read bytes in order, reduced by max', readBytesInOrder);
    test('Skip bytes that would bias the result', skipBiasedBytes);
    test('Every value is equally likely for every max', valuesAreUnbiased);
    test('Throw when there are no bytes', throwOnEmptyStream);
    test('Throw when every byte is rejected', throwWhenAllBytesRejected);
    test('Stay exhausted once out of bytes', stayExhausted);
    test('Ignore later changes to the source bytes', copySourceBytes);
  });
}

void throwOnTooLowAMax() {
  final algos = TestCryptoAlgos();
  final stream = TestByteStream(algos.generateSalt());
  expect(() => stream.next(-5), throwsA(isA<ParameterRangeExceeded>()));
  expect(() => stream.next(byteStreamMin - 1), throwsA(isA<ParameterRangeExceeded>()));
}

void throwOnTooHighAMax() {
  final algos = TestCryptoAlgos();
  final stream = TestByteStream(algos.generateSalt());
  expect(() => stream.next(byteStreamMax + 1), throwsA(isA<ParameterRangeExceeded>()));
}

void reportBadMaxDetails() {
  final stream = TestByteStream([0]);
  expect(
    () => stream.next(-5),
    throwsA(
      isA<ParameterRangeExceeded>()
          .having((e) => e.lower, 'lower', byteStreamMin)
          .having((e) => e.upper, 'upper', byteStreamMax)
          .having((e) => e.got, 'got', -5),
    ),
  );
}

void acceptBoundaryMaxes() {
  final stream = TestByteStream([200, 254]);
  expect(stream.next(byteStreamMin), 0);
  expect(stream.next(byteStreamMax), 254);
}

void badMaxConsumesNothing() {
  final stream = TestByteStream([7]);
  expect(() => stream.next(byteStreamMin - 1), throwsA(isA<ParameterRangeExceeded>()));
  expect(() => stream.next(byteStreamMax + 1), throwsA(isA<ParameterRangeExceeded>()));
  expect(stream.next(10), 7);
}

void readBytesInOrder() {
  final stream = TestByteStream([3, 10, 27, 130]);
  expect(stream.next(10), 3);
  expect(stream.next(10), 0);
  expect(stream.next(10), 7);
  // The max can differ between calls.
  expect(stream.next(128), 2);
}

void skipBiasedBytes() {
  // For a max of 10 the largest usable multiple is 250, so 250-255 are skipped.
  final stream = TestByteStream([250, 255, 249, 4]);
  expect(stream.next(10), 9);
  expect(stream.next(10), 4);
}

void valuesAreUnbiased() {
  final everyByte = List.generate(byteRange, (i) => i);

  for (var max = byteStreamMin; max <= byteStreamMax; max++) {
    // Feeding each possible byte once must produce each value equally often.
    final perValue = byteRange ~/ max;
    final stream = TestByteStream(everyByte);
    final counts = List.filled(max, 0);

    for (var i = 0; i < perValue * max; i++) {
      counts[stream.next(max)]++;
    }

    expect(counts, everyElement(perValue), reason: 'max: $max');
    expect(
      () => stream.next(max),
      throwsA(isA<ByteStreamExhaustedEntropy>()),
      reason: 'max: $max',
    );
  }
}

void throwOnEmptyStream() {
  final stream = TestByteStream([]);
  expect(() => stream.next(10), throwsA(isA<ByteStreamExhaustedEntropy>()));
}

void throwWhenAllBytesRejected() {
  final stream = TestByteStream([250, 253, 255]);
  expect(() => stream.next(10), throwsA(isA<ByteStreamExhaustedEntropy>()));
}

void stayExhausted() {
  final stream = TestByteStream([5]);
  expect(stream.next(10), 5);
  expect(() => stream.next(10), throwsA(isA<ByteStreamExhaustedEntropy>()));
  expect(() => stream.next(byteStreamMin), throwsA(isA<ByteStreamExhaustedEntropy>()));
  // A bad max is still reported as a bad max.
  expect(() => stream.next(byteStreamMax + 1), throwsA(isA<ParameterRangeExceeded>()));
}

void copySourceBytes() {
  final bytes = [1, 2];
  final stream = TestByteStream(bytes);
  bytes[0] = 9;
  bytes[1] = 9;
  expect(stream.next(10), 1);
  expect(stream.next(10), 2);
}
