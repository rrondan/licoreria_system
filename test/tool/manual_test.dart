import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/manual.dart';

void main() {
  // A PNG up to its width, 300 pixels.
  final image = [...List.filled(18, 0), 1, 44];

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
      contains('<li class="h2"><a href="#01-page--registrar">Registrar</a>'),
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
        '<img alt="" width="200" '
        'src="data:image/png;base64,${base64Encode(image)}">',
      ),
    );
  });

  test('should link to a heading of the page, with accents and repeated', () {
    final result = html(
      '## Qué está mal\n\n## Pasos\n\n## Pasos\n\n'
      '[uno](#qué-está-mal) y [dos](#pasos-1)',
    );

    expect(result, contains('<a href="#01-page--qué-está-mal">uno</a>'));
    expect(result, contains('<h2 id="01-page--pasos-1">'));
    expect(result, contains('<a href="#01-page--pasos-1">dos</a>'));
  });

  test('should refuse a link to no heading', () {
    expect(() => html('[uno](#nada)'), throwsFormatException);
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
    ]) {
      expect(() => html(markdown), throwsFormatException, reason: markdown);
    }
  });
}
