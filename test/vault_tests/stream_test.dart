/* import 'package:flutter_test/flutter_test.dart';
import 'package:whirled_secrets/exceptions/exceptions.dart';

import 'package:whirled_secrets/service/owner.dart';

void main() {
  group('ByteStream tests', {
    test('Prevent Too low a max', throwOnTooLowAMax);
  });
}

void throwOnTooLowAMax() {
  final owner = OwnerService();
  final stream = TestByteStream(owner.vault.generateSalt());
  expect(stream.next(-5), throwsA(isA<ParameterRangeExceeded>));
} */