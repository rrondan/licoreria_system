import 'dart:convert';
import 'dart:typed_data';

/// A page of the user manual: its file name without `.md`, and its Markdown.
typedef ManualPage = ({String name, String markdown});

/// The user manual as one HTML document that opens with no internet.
///
/// Takes only the Markdown the manual uses: headings, paragraphs, flat lists,
/// quotes, images, bold, and links to a heading of the same page. Anything else
/// throws, so a page never comes out with its markup showing.
///
/// The index folds one chapter at a time on screen. On paper it is open, with
/// the [sheets] that each heading is on, as [sheetsOfPdf] reads them.
String manualHtml(
  List<ManualPage> pages,
  List<int> Function(String path) readImage, {
  Map<String, int> sheets = const {},
}) {
  final index = StringBuffer();
  final body = StringBuffer();
  for (final page in pages) {
    _Page(page, readImage, sheets).write(index, body);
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
$index</nav>
<main>
$body</main>
<script>$_script</script>
</body>
</html>
''';
}

/// The sheet each link of a PDF printed by Chrome leads to, by its anchor.
///
/// Chrome writes the targets, `/name [12 0 R /XYZ ...]`, and the tree of sheets
/// as plain text.
Map<String, int> sheetsOfPdf(String pdf) {
  final kids = {
    for (final object in RegExp(
      r'(\d+) 0 obj\s*<<(?:(?!endobj)[\s\S])*?/Kids \[([^\]]*)\]',
    ).allMatches(pdf))
      object[1]!: [
        for (final kid in RegExp(r'(\d+) 0 R').allMatches(object[2]!)) kid[1]!,
      ],
  };
  Iterable<String> leaves(String object) =>
      kids[object]?.expand(leaves) ?? [object];

  final root = RegExp(r'/Pages (\d+) 0 R').firstMatch(pdf);
  if (root == null) throw const FormatException('The PDF has no sheets.');
  final sheets = leaves(root[1]!).toList();
  return {
    for (final target in RegExp(r'/(\S+) \[(\d+) 0 R /XYZ').allMatches(pdf))
      Uri.decodeComponent(target[1]!.replaceAll('#25', '%')):
          sheets.indexOf(target[2]!) + 1,
  };
}

class _Page {
  _Page(this.page, this.readImage, this.sheets);

  final ManualPage page;
  final List<int> Function(String path) readImage;
  final Map<String, int> sheets;

  final _anchors = <String>{};
  final _links = <String>{};

  void write(StringBuffer index, StringBuffer body) {
    if (!page.markdown.startsWith('# ')) _fail('it does not start with "# "');
    index.writeln('<details name="index">');
    final blocks = page.markdown
        .replaceAll('\r', '')
        .split(RegExp(r'\n\s*\n'))
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty);
    for (final block in blocks) {
      body.writeln(_block(block, index));
    }
    index.writeln('</ul>\n</details>');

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
      // The PNG header holds the size. The screenshots have 1.5 pixels for each
      // one of the app, and more than that on paper would look blurred.
      final header = ByteData.sublistView(bytes);
      final width = header.getUint32(16) * 2 ~/ 3;
      final ratio = header.getUint32(16) / header.getUint32(20);
      final caption = _inline(image[1]!);
      return '<figure><img alt="" width="$width" style="--ratio:$ratio" '
          'src="data:image/png;base64,${base64Encode(bytes)}">'
          '<figcaption>$caption</figcaption></figure>';
    }

    if (block.startsWith('> ')) {
      final text = block.replaceAll(RegExp('^> ?', multiLine: true), '');
      if (RegExp(r'^$', multiLine: true).hasMatch(text) ||
          _markup.hasMatch(text)) {
        _fail('a quote takes one paragraph, not "$block"');
      }
      return '<aside><p>${_inline(text)}</p></aside>';
    }
    if (block.startsWith('1. ')) return _list('ol', RegExp(r'^\d+\. '), block);
    if (block.startsWith('- ')) return _list('ul', RegExp('^- '), block);
    if (_markup.hasMatch(block)) {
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
    final sheet = sheets[id] ?? '';
    final entry = '<a href="#$id">$html</a><span>$sheet</span>';
    if (level == 1) {
      if (_anchors.length > 1) _fail('a second "# "');
      index.writeln('<summary>$entry</summary>\n<ul>');
    } else if (level == 2) {
      index.writeln('<li>$entry</li>');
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
    if (RegExp(r'[*`|\[\]]|&lt;').hasMatch(html) ||
        RegExp('[_~]').hasMatch(text)) {
      _fail('unsupported Markdown in "$text"');
    }
    return html;
  }

  /// What starts a block, so it cannot be inside a paragraph.
  static final _markup = RegExp(
    r'^ *(#|>|[-+] |\d+[.)] |!\[|-{3}|={3})',
    multiLine: true,
  );

  /// Unique in the document: two pages can have the same heading.
  String _id(String anchor) => '${page.name}--$anchor';

  Never _fail(String problem) =>
      throw FormatException('${page.name}.md: $problem');
}

/// Opens the chapter that is being read, and marks its place in the index.
const _script = '''

const links = [...document.querySelectorAll('nav a')];
const height = (link) => document
  .getElementById(decodeURIComponent(link.hash.slice(1)))
  .getBoundingClientRect().top;
let here;
function mark() {
  const now = links.findLast((link) => height(link) < 120) ?? links[0];
  if (now === here) return;
  here?.classList.remove('here');
  now.classList.add('here');
  now.closest('details').open = true;
  here = now;
}
mark();
// On a narrow screen the index is above the text: opening it would move what is
// being read.
if (matchMedia('(min-width: 64rem)').matches) addEventListener('scroll', mark);
''';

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
h1:not(:first-child) { margin-top: 6rem; }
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
  display: block; max-width: min(100%, 36rem * var(--ratio));
  border: 1px solid #948b7a; border-radius: 8px;
}
figcaption { margin-top: .5rem; font-size: 1.05rem; color: #55584f; }
nav { margin-bottom: 3rem; counter-reset: chapter; }
nav .title { margin: 0 0 1rem; font-size: 1.5rem; font-weight: 700; }
nav details { border-top: 1px solid #e4ddd0; counter-increment: chapter; }
nav details:last-child { border-bottom: 1px solid #e4ddd0; }
nav summary { padding: .5rem 0; font-weight: 700; cursor: pointer; }
nav summary::marker { color: #a8471f; }
nav summary a::before { content: counter(chapter) ". "; }
nav ul { margin: 0 0 .75rem; padding: 0; list-style: none; }
nav li { margin: 0; }
nav a { color: inherit; text-decoration: none; }
nav a:hover { text-decoration: underline; }
nav li a { display: block; padding: .3rem .75rem; border-left: 4px solid #e4ddd0; }
nav li a.here { border-color: #a8471f; background: #f7e7df; }
nav span { display: none; }
@media screen and (min-width: 64rem) {
  body { display: grid; grid-template-columns: 17rem 1fr; gap: 3rem; }
  nav {
    position: sticky; top: 0; align-self: start; padding: 2rem 0;
    max-height: 100vh; overflow-y: auto; font-size: 1.1rem;
  }
  main { padding-top: 2rem; }
  body { padding-top: 0; }
}
@media print {
  @page {
    size: A4; margin: 18mm 18mm 20mm;
    @bottom-center { content: counter(page); font: 11pt "Segoe UI"; }
  }
  body { padding: 0; max-width: none; font-size: 13pt; line-height: 1.5; }
  nav .title { margin-bottom: 10mm; font-size: 26pt; }
  nav details { padding: 4mm 0; break-inside: avoid; }
  nav details::details-content { content-visibility: visible; }
  nav summary, nav li { display: flex; align-items: end; padding: 0; }
  nav summary { margin-bottom: 1mm; font-size: 15pt; }
  nav li { margin: 0 0 0 6mm; }
  nav li a, nav li a.here { padding: 0; border: 0; background: none; }
  nav span {
    display: flex; flex: 1; font-variant-numeric: tabular-nums;
  }
  nav span::before {
    content: ""; flex: 1; margin: 0 2mm 1.5mm;
    border-bottom: 1.5px dotted #948b7a;
  }
  h1 { break-before: page; font-size: 24pt; }
  h2 { font-size: 18pt; }
  h3 { font-size: 14pt; }
  h1, h2, h3 { break-after: avoid; }
  li, figure, aside { break-inside: avoid; }
  p { orphans: 3; widows: 3; }
  img { max-width: min(100%, 105mm * var(--ratio)); }
  figcaption { font-size: 11pt; }
}
''';
