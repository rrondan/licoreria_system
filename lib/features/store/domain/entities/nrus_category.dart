/// The NRUS category the store pays its flat fee in — BR-50.
enum NrusCategory {
  category1('1'),
  category2('2');

  const NrusCategory(this.code);

  /// The digit it is called by, and how `store.nrus_category` keeps it.
  final String code;

  /// The category stored as [code]. The column's `CHECK` allows no other.
  static NrusCategory fromCode(String code) =>
      values.singleWhere((category) => category.code == code);
}
