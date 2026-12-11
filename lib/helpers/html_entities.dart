/// Names from the server sometimes arrive HTML-escaped ("PIN &amp; CLIP").
/// Turns the common entities back into plain text.
String? decodeHtmlEntities(dynamic value) {
  if (value == null) return null;
  var text = '$value';
  if (!text.contains('&')) return text;
  text = text.replaceAllMapped(RegExp(r'&#(x?[0-9a-fA-F]+);'), (m) {
    final code = m[1]!.startsWith('x') || m[1]!.startsWith('X')
        ? int.tryParse(m[1]!.substring(1), radix: 16)
        : int.tryParse(m[1]!);
    return code == null ? m[0]! : String.fromCharCode(code);
  });
  const named = {
    '&quot;': '"',
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&nbsp;': ' ',
    '&amp;': '&', // last, so "&amp;lt;" stays "&lt;"
  };
  named.forEach((entity, char) => text = text.replaceAll(entity, char));
  return text;
}
