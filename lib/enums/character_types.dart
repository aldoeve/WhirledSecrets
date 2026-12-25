import 'package:whirled_secrets/consts/vault_consts.dart';

/// The categories of characters, each paired with the set of characters
/// that belongs to it.
///
/// The character sets are defined in `vault_consts.dart`.
enum CharacterTypes {
  lowerChars(lower),
  upperChars(upper),
  digitChars(digits),
  symbolChars(symbols);

  const CharacterTypes(this.chars);
  final String chars;
}
