String normalizeSearchText(String value) {
  const groups = <String, String>{
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };

  var result = value.toLowerCase();
  groups.forEach((plain, accents) {
    for (final codeUnit in accents.codeUnits) {
      result = result.replaceAll(String.fromCharCode(codeUnit), plain);
    }
  });

  return result
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool matchesFlexibleSearch(String source, String query) {
  final normalizedQuery = normalizeSearchText(query);
  if (normalizedQuery.isEmpty) return true;

  final normalizedSource = normalizeSearchText(source);
  if (normalizedSource.contains(normalizedQuery)) return true;

  final compactSource = normalizedSource.replaceAll(' ', '');
  final compactQuery = normalizedQuery.replaceAll(' ', '');
  if (compactSource.contains(compactQuery)) return true;

  final tokens = normalizedQuery
      .split(' ')
      .where((token) => token.isNotEmpty)
      .toSet();
  return tokens.every(
    (token) =>
        normalizedSource.contains(token) || compactSource.contains(token),
  );
}
