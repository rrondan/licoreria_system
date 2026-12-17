/// What a PIN is — BR-111: four digits.
///
/// In `core/` because two features ask for a PIN: sign-in, and the purchase's
/// authorization panel, where the administrator types hers (BR-115).
abstract final class PinFormat {
  /// Every PIN is this long. The pad, the dots, the fields and the forms all
  /// read it from here (PR #5 review S6).
  static const int length = 4;
}
