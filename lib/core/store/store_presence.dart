/// Whether the store's data has been captured — F10, BR-121.
///
/// The router asks it on every navigation, so it is held in memory like
/// `CurrentUser`: read once at start, then kept by the two that change it, the
/// use case that saves the store and the factory reset.
class StorePresence {
  StorePresence({required this.isSetUp});

  bool isSetUp;
}
