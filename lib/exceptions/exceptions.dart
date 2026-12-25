/// Base type for every exception this package throws.
///
/// It is `sealed`, so all subtypes live in this library and a `switch` over
/// a [WhirledException] can be checked for exhaustiveness by the compiler.
sealed class WhirledException implements Exception {
  /// Creates an exception that carries a human-readable [message].
  const WhirledException(this.message);
  final String message;
}

/// Thrown when a byte stream has no bytes left to supply.
///
/// Because values that would bias the result are rejected, the stream can
/// run out before every byte in the source has produced a value. Supply the
/// stream with more bytes than the number of values you expect to draw.
class ByteStreamExhaustedEntropy extends WhirledException {
  /// Creates an exception for an exhausted byte stream.
  const ByteStreamExhaustedEntropy() : super("Out of bytes");
}

/// Thrown when an argument falls outside its allowed range.
///
/// Both bounds are inclusive. The offending value is available as [got], so
/// callers can inspect it without parsing [message].
class ParameterRangeExceeded extends WhirledException {
  /// Creates an exception for a [got] value outside `[lower, upper]`.
  const ParameterRangeExceeded({
    required this.lower,
    required this.upper,
    required this.got,
  }) : super("Expected a value in [$lower, $upper], got $got");
  final int lower;
  final int upper;
  final int got;
}

/// Thrown when a required value cannot be found in secure storage.
///
/// This is raised for "critical" entries, meaning values the app cannot work
/// without, such as auth tokens or encryption keys. Callers usually can't
/// recover from it locally. Typical handling is to send the user back through
/// sign-in or re-provisioning.
///
/// The message is built from [name]: `Missing <name> in secure storage.`
class CriticalInfoNotFound extends WhirledException {
  /// Creates an exception for the missing secure-storage entry called [name].
  const CriticalInfoNotFound({required this.name})
    : super("Missing $name in secure storage.");
  final String name;
}
