extension CurrencyFormat on double {
  String toCurrency() {
    String str = toStringAsFixed(0);
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    str = str.replaceAllMapped(reg, (Match m) => '${m[1]},');
    return str;
  }
}
