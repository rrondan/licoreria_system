import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/manual.dart';

void main() {
  // A PNG up to its size, 300 by 600 pixels.
  final image = [...List.filled(18, 0), 1, 44, 0, 0, 2, 88];

  String html(String markdown) =>
      manualHtml([(name: '01-page', markdown: markdown)], (path) => image);

  test('should write the blocks of the manual, with the image inside', () {
    final result = html(
      '# Compras\r\n\r\n## Registrar\r\n\r\nPresiona «Guardar» y **listo**.\r\n'
      '\r\n1. Uno.\r\n2. Dos.\r\n\r\n- Tres.\r\n\r\n> Nota.\r\n\r\n'
      '![La pantalla.](images/a.png)\r\n',
    );

    expect(result, contains('<h1 id="01-page--compras">Compras</h1>'));
    expect(
      result,
      contains('<li><a href="#01-page--registrar">Registrar</a><span></span>'),
    );
    expect(
      result,
      contains(
        '<p>Presiona <b class="screen">«Guardar»</b> y '
        '<strong>listo</strong>.</p>',
      ),
    );
    expect(result, contains('<ol>\n<li>Uno.</li>\n<li>Dos.</li>\n</ol>'));
    expect(result, contains('<ul>\n<li>Tres.</li>\n</ul>'));
    expect(result, contains('<aside><p>Nota.</p></aside>'));
    expect(
      result,
      contains(
        '<img alt="" width="200" style="--ratio:0.5" '
        'src="data:image/png;base64,${base64Encode(image)}">',
      ),
    );
  });

  test('should link to a heading of the page, with accents and repeated', () {
    final result = html(
      '# Compras\n\n## Qué está mal\n\n## Pasos\n\n## Pasos\n\n'
      '[uno](#qué-está-mal) y [dos](#pasos-1)',
    );

    expect(result, contains('<a href="#01-page--qué-está-mal">uno</a>'));
    expect(result, contains('<h2 id="01-page--pasos-1">'));
    expect(result, contains('<a href="#01-page--pasos-1">dos</a>'));
  });

  test('should refuse a link to no heading', () {
    expect(() => html('# A\n\n[uno](#nada)'), throwsFormatException);
  });

  test('should refuse Markdown it does not know', () {
    for (final markdown in [
      '#### Cuatro',
      '| a | b |',
      'Un `código`.',
      '- Uno.\n  - Dos.',
      'Texto.\n1. Lista pegada.',
      '[web](https://example.com)',
      '<b>html</b>',
      '---',
      'Un título\n---',
      'Un título\n===',
      '+ Uno.',
      '1) Uno.',
      'Un _texto_.',
      'Un ~~texto~~.',
      '> - Uno.\n> - Dos.',
      '> 1. Uno.',
      '> Uno.\n>\n> Dos.',
      '> ## Título',
    ]) {
      expect(
        () => html('# A\n\n$markdown'),
        throwsFormatException,
        reason: markdown,
      );
    }
    expect(() => html('Sin título.'), throwsFormatException);
    expect(() => html('# A\n\n# B'), throwsFormatException);
  });

  test('should number the index with the sheets of the PDF', () {
    // As Chrome writes it: a tree of sheets, and "í" escaped twice.
    final sheets = sheetsOfPdf('''
8 0 obj
<</Type /Pages
/Count 2
/Kids [2 0 R 5 0 R]
/Parent 10 0 R>>
endobj
9 0 obj
<</Type /Pages
/Count 1
/Kids [7 0 R]
/Parent 10 0 R>>
endobj
10 0 obj
<</Type /Pages
/Count 3
/Kids [8 0 R 9 0 R]>>
endobj
11 0 obj
<</01-page--compras [2 0 R /XYZ 0 841.91998 0]
/01-page--env#25C3#25ADo [7 0 R /XYZ 0 590 0]>>
endobj
12 0 obj
<</Type /Catalog
/Pages 10 0 R
/Dests 11 0 R>>
endobj
''');
    final result = manualHtml(
      [(name: '01-page', markdown: '# Compras\n\n## Envío')],
      (path) => image,
      sheets: sheets,
    );

    expect(sheets, {'01-page--compras': 1, '01-page--envío': 3});
    expect(result, contains('>Compras</a><span>1</span></summary>'));
    expect(result, contains('>Envío</a><span>3</span></li>'));
  });
}
