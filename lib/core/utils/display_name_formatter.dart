/// Menghapus sufiks label peran dalam tanda kurung seperti
/// "(Teknisi IT)", "(TeknisiIT)", "(Unit RS)", "(Mobile)", "(Admin IT)", "(Pelapor)".
String cleanDisplayName(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty) return '';
  final cleaned = trimmed
      .replaceAll(
        RegExp(
          r'\s*\((?:teknisi(?:\s*it)?|admin(?:\s*it)?|unit(?:\s*rs)?|pelapor|mobile)\)\s*$',
          caseSensitive: false,
        ),
        '',
      )
      .trim();
  return cleaned.isNotEmpty ? cleaned : trimmed;
}

/// Membersihkan daftar nama yang dipisahkan koma.
String cleanDisplayNameList(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty) return '';
  return trimmed
      .split(',')
      .map(cleanDisplayName)
      .where((part) => part.isNotEmpty)
      .join(', ');
}
