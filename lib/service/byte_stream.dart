part of 'owner.dart';

/// Reads unbiased integers from a fixed sequence of random bytes.
///
/// Each call to [next] consumes bytes from the front of the sequence until
/// one is accepted by rejection sampling. This avoids the modulo bias you
/// would get from taking every byte `% max`. Rejected bytes are discarded,
/// so a single call can consume more than one byte.
///
/// The stream works on its own copy of the bytes and is single-use. Once the
/// bytes run out, it cannot be refilled.
class _ByteStream {
  final Uint8List _bytes;
  int _index = 0;

  /// Creates a stream over a private copy of [bytes].
  ///
  /// Later changes to [bytes] do not affect the stream. The bytes should come
  /// from a uniform random source.
  _ByteStream(List<int> bytes) : _bytes = Uint8List.fromList(bytes);

  /// Returns an unbiased integer in the range `0 <= value < max`.
  ///
  /// Bytes at or above the largest multiple of [max] that does not exceed
  /// [byteStreamLimit] are rejected and skipped, so every result is equally
  /// likely. The number of bytes consumed is therefore not fixed.
  ///
  /// Throws a [ParameterRangeExceeded] if [max] is outside
  /// `[byteStreamMin, byteStreamMax]`. No bytes are consumed in that case.
  ///
  /// Throws a [ByteStreamExhaustedEntropy] if the remaining bytes run out
  /// before one is accepted. Once that happens, every later call with a valid
  /// [max] throws the same exception.
  int next(int max) {
    if (max < byteStreamMin || max > byteStreamMax) {
      throw ParameterRangeExceeded(lower: byteStreamMin, upper: byteStreamMax, got: max);
    }

    final limit = byteStreamLimit - (byteStreamLimit % max);

    while (_index < _bytes.length) {
      final v = _bytes[_index++];
      if (v < limit) return v % max;
    }

    throw ByteStreamExhaustedEntropy();
  }
}

@visibleForTesting
class TestByteStream extends _ByteStream {
  TestByteStream(super.bytes);
}


