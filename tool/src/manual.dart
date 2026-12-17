import 'dart:convert';
import 'dart:typed_data';

/// A page of the user manual: its file name without `.md`, and its Markdown.
typedef ManualPage = ({String name, String markdown});

/// The user manual as one HTML document that opens with no internet.
///
/// Takes only the Markdown the manual uses: headings, paragraphs, flat lists,
/// quotes, images, bold, and links to a heading of the same page. Anything else
/// throws, so a page never comes out with its markup showing.
String manualHtml(
  List<ManualPage> pages,
  List<int> Function(String path) readImage,
) {
  final index = StringBuffer();
  final body = StringBuffer();
  for (final page in pages) {
    _Page(page, readImage).write(index, body);
  }

  return '''
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Manual de usuario</title>
<style>$_style</style>
</head>
<body>
<nav>
<p class="title">Manual de usuario</p>
<ul>
$index</ul>
</nav>
<main>
$body</main>
</body>
</html>
''';
}

class _Page {
  _Page(this.page, this.readImage);

  final ManualPage page;
  final List<int> Function(String path) readImage;

  final _anchors = <String>{};
  final _links = <String>{};

  void write(StringBuffer index, StringBuffer body) {
    final blocks = page.markdown
        .replaceAll('\r', '')
        .split(RegExp(r'\n\s*\n'))
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty);
    for (final block in blocks) {
      body.writeln(_block(block, index));
    }

    final missing = _links.difference(_anchors);
    if (missing.isNotEmpty) _fail('no heading for the link #${missing.first}');
  }

  String _block(String block, StringBuffer index) {
    final heading = RegExp(r'^(#{1,3}) (.+)$').firstMatch(block);
    if (heading != null) {
      return _heading(heading[1]!.length, heading[2]!, index);
    }

    final image = RegExp(r'^!\[(.+)\]\((.+\.png)\)$').firstMatch(block);
    if (image != null) {
      final bytes = Uint8List.fromList(readImage(image[2]!));
      // The PNG header holds the width. The screenshots have 1.5 pixels for each
      // one of the app, and more than that on paper would look blurred.
      final width = ByteData.sublistView(bytes).getUint32(16) * 2 ~/ 3;
      final caption = _inline(image[1]!);
      return '<figure><img alt="" width="$width" '
          'src="data:image/png;base64,${base64Encode(bytes)}">'
          '<figcaption>$caption</figcaption></figure>';
    }

    if (block.startsWith('> ')) {
      final text = block.replaceAll(RegExp('^> ?', multiLine: true), '');
      return '<aside><p>${_inline(text)}</p></aside>';
    }
    if (block.startsWith('1. ')) return _list('ol', RegExp(r'^\d+\. '), block);
    if (block.startsWith('- ')) return _list('ul', RegExp('^- '), block);
    if (RegExp(r'^(#|>|- |\d+\. |!\[)', multiLine: true).hasMatch(block)) {
      _fail('unsupported Markdown in "$block"');
    }
    return '<p>${_inline(block)}</p>';
  }

  String _heading(int level, String text, StringBuffer index) {
    // GitHub's own anchors, so the links also work when reading the Markdown.
    final slug = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s-]', unicode: true), '')
        .replaceAll(' ', '-');
    var anchor = slug;
    for (var n = 1; !_anchors.add(anchor); n++) {
      anchor = '$slug-$n';
    }

    final id = _id(anchor);
    final html = _inline(text);
    if (level < 3) {
      index.writeln('<li class="h$level"><a href="#$id">$html</a></li>');
    }
    return '<h$level id="$id">$html</h$level>';
  }

  String _list(String tag, RegExp marker, String block) {
    final items = <String>[];
    for (final line in block.split('\n')) {
      if (marker.hasMatch(line)) {
        items.add(line.replaceFirst(marker, ''));
      } else if (line.startsWith('  ') &&
          !RegExp(r'^\s+(-|\d+\.) ').hasMatch(line)) {
        items.last += ' ${line.trim()}';
      } else {
        _fail('unsupported list line "$line"');
      }
    }
    final html = items.map((item) => '<li>${_inline(item)}</li>').join('\n');
    return '<$tag>\n$html\n</$tag>';
  }

  String _inline(String text) {
    final html = const HtmlEscape(HtmlEscapeMode.element)
        .convert(text.replaceAll('\n', ' '))
        .replaceAllMapped(
          RegExp(r'\*\*(.+?)\*\*'),
          (match) => '<strong>${match[1]}</strong>',
        )
        .replaceAllMapped(RegExp(r'\[([^\]]+)\]\(#([^)]+)\)'), (match) {
          _links.add(match[2]!);
          return '<a href="#${_id(match[2]!)}">${match[1]}</a>';
        })
        // What the app shows on screen stands out from the sentence.
        .replaceAllMapped(
          RegExp('«[^»]+»'),
          (match) => '<b class="screen">${match[0]}</b>',
        );
    if (RegExp(r'[*`|\[\]]|&lt;').hasMatch(html)) {
      _fail('unsupported Markdown in "$text"');
    }
    return html;
  }

  /// Unique in the document: two pages can have the same heading.
  String _id(String anchor) => '${page.name}--$anchor';

  Never _fail(String problem) =>
      throw FormatException('${page.name}.md: $problem');
}

const _style = '''
:root { color-scheme: light; }
* { box-sizing: border-box; }
body {
  margin: 0 auto; padding: 2rem; max-width: 80rem;
  font: 1.25rem/1.6 "Segoe UI", system-ui, sans-serif;
  color: #1e1f1c; background: #fff;
}
a { color: #1f4e8c; }
h1, h2, h3 { line-height: 1.25; scroll-margin-top: 1rem; }
h1 { margin: 0 0 1rem; font-size: 2.4rem; }
h2 {
  margin: 3.5rem 0 1rem; padding-top: 1rem; font-size: 1.8rem;
  border-top: 4px solid #a8471f;
}
h3 { margin: 2rem 0 .5rem; font-size: 1.35rem; }
p { margin: .75rem 0; }
ol, ul { margin: .75rem 0; padding-left: 2.2rem; }
li { margin: .6rem 0; }
li::marker { font-weight: 700; color: #a8471f; }
.screen { font-weight: 600; }
aside {
  margin: 1.5rem 0; padding: .25rem 1.25rem;
  background: #fdf1df; border-left: 6px solid #f6c453;
}
figure { margin: 1.5rem 0; }
img {
  display: block; max-width: 100%; max-height: 36rem;
  border: 1px solid #948b7a; border-radius: 8px;
}
figcaption { margin-top: .5rem; font-size: 1.05rem; color: #55584f; }
nav { margin-bottom: 3rem; }
nav .title { margin: 0 0 1rem; font-size: 1.5rem; font-weight: 700; }
nav ul { margin: 0; padding: 0; list-style: none; }
nav .h1 { margin-top: 1rem; font-weight: 700; }
nav .h2 { padding-left: 1rem; }
@media screen and (min-width: 64rem) {
  body { display: grid; grid-template-columns: 17rem 1fr; gap: 3rem; }
  nav { position: sticky; top: 2rem; align-self: start; font-size: 1.1rem; }
}
@media print {
  @page {
    size: A4; margin: 18mm 18mm 20mm;
    @bottom-center { content: counter(page); font: 11pt "Segoe UI"; }
  }
  body { padding: 0; max-width: none; font-size: 13pt; line-height: 1.5; }
  nav .title { font-size: 26pt; }
  h1 { break-before: page; font-size: 24pt; }
  h2 { font-size: 18pt; }
  h3 { font-size: 14pt; }
  h1, h2, h3 { break-after: avoid; }
  li, figure, aside { break-inside: avoid; }
  p { orphans: 3; widows: 3; }
  img { max-height: 105mm; }
  figcaption { font-size: 11pt; }
}
''';
