// Measures the WCAG 2.x contrast of every colour pair ADR-0037 relies on.
//
// The tables in docs/architecture/adr/0037-adopt-the-cusco-visual-identity.md
// are this script's output, pasted as is. When a token changes, run it again and
// paste again; a hand-edited ratio is how a failing pair goes unnoticed.
//
//   fvm dart run tool/measure_contrast.dart
//
// The day values come from contrast_palette.dart, which a test keeps equal to
// AppColors (AppColors itself imports Flutter, and this runs with plain `dart`).
// The night set has no AppColors counterpart yet (ADR-0037, "implemented later").
import 'dart:io';
import 'dart:math';

import 'contrast_palette.dart';

double _channel(int c) {
  final s = c / 255.0;
  return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(int rgb) =>
    0.2126 * _channel((rgb >> 16) & 0xFF) +
    0.7152 * _channel((rgb >> 8) & 0xFF) +
    0.0722 * _channel(rgb & 0xFF);

double _ratio(int a, int b) {
  final la = _luminance(a), lb = _luminance(b);
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// [fg] at [alpha] over [bg] — how InfoChip tints its own background.
int _blend(int fg, int bg, double alpha) {
  int ch(int shift) {
    final f = (fg >> shift) & 0xFF, b = (bg >> shift) & 0xFF;
    return (f * alpha + b * (1 - alpha)).round();
  }

  return (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

String _hex(int c) => '#${c.toRadixString(16).padLeft(6, '0').toUpperCase()}';

var _failures = 0;

/// Text pairs need 4.5:1 (WCAG 1.4.3); boundaries and icons need 3:1 (1.4.11).
void _row(String role, int fg, int bg, {double min = 4.5}) {
  final r = _ratio(fg, bg);
  final pass = r >= min;
  if (!pass) _failures++;
  stdout.writeln(
    '| $role | `${_hex(fg)}` on `${_hex(bg)}` | '
    '${r.toStringAsFixed(2)}:1 | ${pass ? 'pass' : '**FAIL**'} (≥ $min) |',
  );
}

void _header(String title) {
  stdout
    ..writeln()
    ..writeln('#### $title')
    ..writeln()
    ..writeln('| Pair | Colours | Ratio | Verdict |')
    ..writeln('|---|---|---|---|');
}

void main() {
  // Light — the values in AppColors, through DayPalette.
  const background = DayPalette.background, surface = DayPalette.surface;
  const surfaceMuted = DayPalette.surfaceMuted;
  const ink = DayPalette.textPrimary, andesita = DayPalette.textSecondary;
  const muted = DayPalette.textMuted;
  const borderStrong = DayPalette.borderStrong;
  const disabled = DayPalette.textDisabled;
  const teja = DayPalette.primary, tejaDark = DayPalette.primaryDark;
  const primaryLight = DayPalette.primaryLight;
  const blue = DayPalette.info, blueHover = DayPalette.linkHover;
  const infoSurface = DayPalette.infoSurface;
  const corn = DayPalette.corn, white = DayPalette.textOnPrimary;
  const success = DayPalette.success;
  const successSurface = DayPalette.successSurface;
  const warning = DayPalette.warning;
  const warningSurface = DayPalette.warningSurface;
  const danger = DayPalette.danger, dangerSurface = DayPalette.dangerSurface;

  // Light — in the design, not (yet) tokens.
  const bar = 0x1E1F1C, onBar = 0xF6F2EA, onBarMuted = 0xCFC8BA;
  const warningBorder = 0xE8C27A, selectedRowDesign = 0xF3F7FC;
  const tipBox = 0xFFF6DB, openDot = 0x6FBF7E;

  _header('Light — text pairs the brief lists');
  _row('textPrimary on background', ink, background);
  _row('textPrimary on surface', ink, surface);
  _row('textSecondary on background', andesita, background);
  _row('textSecondary on surface', andesita, surface);
  _row('onPrimary on primary', white, teja);
  _row('onPrimary on primaryDark (hover)', white, tejaDark);
  _row('white on info (San Blas)', white, blue);
  _row('info on infoSurface', blue, infoSurface);
  _row('corn on bar (shortcut keys)', corn, bar);
  _row('textPrimary on corn (Heredado)', ink, corn);
  _row('success on successSurface', success, successSurface);
  _row('warning on warningSurface', warning, warningSurface);
  _row('danger on dangerSurface', danger, dangerSurface);
  _row('onDanger on danger (negative stock)', white, danger);

  _header('Light — pairs this PR derives or the theme now draws');
  _row('textMuted on background', muted, background);
  _row('textMuted on surface', muted, surface);
  _row('textMuted on surfaceMuted', muted, surfaceMuted);
  _row('inactive (= n600) on surface', andesita, surface);
  _row('textPrimary on surfaceMuted', ink, surfaceMuted);
  _row('textPrimary on selectedSurface', ink, infoSurface);
  _row('primary on primaryLight', teja, primaryLight);
  _row('link on surface', blue, surface);
  _row('link on background', blue, background);
  _row('linkHover on surface', blueHover, surface);
  _row('warning on surface', warning, surface);
  _row('chilled on chilledSurface (pill)', blue, infoSurface);
  _row('returnable on returnableSurface (pill)', success, successSurface);
  _row('onDefaultBadge on defaultBadge (pill)', background, ink);
  // The outlined look: InfoChip paints its colour at 10% over the surface. The
  // inactive and the neutral chip are both n600, so one row covers both.
  _row(
    'inactive/neutral chip label on its 10% tint',
    andesita,
    _blend(andesita, surface, 0.10),
  );
  _row('focus border vs surface (non-text)', blue, surface, min: 3);
  // borderStrong (= n400) bounds inputs, outlined buttons, chips and the off
  // switch. Darkened from the design's #D3CABA (1.62:1) on review of PR #3.
  _row('borderStrong vs surface (non-text)', borderStrong, surface, min: 3);
  _row(
    'borderStrong vs background (non-text)',
    borderStrong,
    background,
    min: 3,
  );
  _row(
    'borderStrong vs surfaceMuted (non-text)',
    borderStrong,
    surfaceMuted,
    min: 3,
  );
  _row(
    'textDisabled (= n400) on surface — exempt, WCAG 1.4.3',
    disabled,
    surface,
    min: 0,
  );

  // The sale screen redesign and the persistent shell (2026-12-10 amendment).
  const n0 = DayPalette.n0, n100 = DayPalette.n100, n900 = DayPalette.n900;
  const textOnDark = DayPalette.textOnDark;
  _header('Light — the sale screen and the shell (2026-12-10 amendment)');
  _row('figureXL: n0 on n900 (total, change on dark)', n0, n900);
  _row(
    'figureXL: n900 on successSurface (change after a sale)',
    n900,
    successSurface,
  );
  _row('textOnDark: n100 on n900 (labels on dark, tabs)', textOnDark, n900);
  _row('brand and open tab: n0 on n900', n0, n900);
  _row('corn chip: n900 on corn (Sin caja abierta)', n900, corn);
  _row('tab underline: corn vs n900 (non-text)', corn, n900, min: 3);
  _row('user chip edge: n400 vs n900 (non-text)', borderStrong, n900, min: 3);
  _row('keycap: n900 on surfaceMuted', ink, surfaceMuted);
  _row(
    'keycap edge: n400 vs surfaceMuted (non-text)',
    borderStrong,
    surfaceMuted,
    min: 3,
  );
  _row('keycap on teja: n0 on primary', white, teja);
  _row(
    'keycap on teja edge: primaryLight vs primary (non-text)',
    primaryLight,
    teja,
    min: 3,
  );
  _row('keycap on dark: n0 on n900', n0, n900);
  _row(
    'keycap on dark edge: n400 vs n900 (non-text)',
    borderStrong,
    n900,
    min: 3,
  );
  _row('returnablePip: success vs n0 (non-text)', success, n0, min: 3);
  _row(
    'returnablePip: success vs successSurface (non-text)',
    success,
    successSurface,
    min: 3,
  );
  _row('selectionOutline: info vs n0 (non-text)', blue, n0, min: 3);
  _row('disabled Cobrar: n600 on n100', andesita, n100);
  _row('hint row: textMuted on background', muted, background);
  _row(
    'scrim: n900 at 48% over background, vs background (non-text)',
    _blend(n900, background, 0.48),
    background,
    min: 0,
  );

  _header('Light — in the design, not tokens in this PR');
  _row('onBar on bar', onBar, bar);
  _row('onBarMuted on bar', onBarMuted, bar);
  _row('textPrimary on selected row #F3F7FC', ink, selectedRowDesign);
  _row('textPrimary on tip box', ink, tipBox);
  _row('"caja abierta" dot on bar (non-text)', openDot, bar, min: 3);

  _header('Light — rejected values, kept so the rejection stays measured');
  _row(
    'design input border #D3CABA vs surface (non-text)',
    0xD3CABA,
    surface,
    min: 3,
  );
  _row(
    'nearest shade on white, #9D9483, vs background (non-text)',
    0x9D9483,
    background,
    min: 3,
  );
  _row(
    'design warningBorder vs warningSurface (non-text, Phase 2)',
    warningBorder,
    warningSurface,
    min: 3,
  );

  // Night — planned, not implemented.
  const nBg = 0x141512, nSurface = 0x1E1F1B, nMuted = 0x262722;
  const nText = 0xF2EDE3, nText2 = 0xBDB6A8, nText3 = 0xA39D90;
  const nTeja = 0xB85023, nBlue = 0x8DB4EA, nInfoSurface = 0x1A2940;
  const nSuccess = 0x8CC79A, nSuccessSurface = 0x1B2E21;
  const nWarning = 0xF2C46D, nWarningSurface = 0x33270F;
  const nDanger = 0xF2949C, nDangerSurface = 0x3B1A1F, nDangerSolid = 0x9E2333;

  _header('Night — planned, not implemented');
  _row('textPrimary on background', nText, nBg);
  _row('textPrimary on surface', nText, nSurface);
  _row('textSecondary on background', nText2, nBg);
  _row('textSecondary on surface', nText2, nSurface);
  _row('textMuted on surface', nText3, nSurface);
  _row('textMuted on surfaceMuted', nText3, nMuted);
  _row('onPrimary on primary', white, nTeja);
  _row('primary vs background (non-text)', nTeja, nBg, min: 3);
  _row('info on background', nBlue, nBg);
  _row('info on infoSurface', nBlue, nInfoSurface);
  _row('background on info (chilled pill)', nBg, nBlue);
  _row('corn on background', corn, nBg);
  _row('background on corn (Heredado)', nBg, corn);
  _row('success on successSurface', nSuccess, nSuccessSurface);
  _row('warning on warningSurface', nWarning, nWarningSurface);
  _row('danger on dangerSurface', nDanger, nDangerSurface);
  _row('onDanger on danger solid (negative stock)', white, nDangerSolid);
  _row('focus vs surface (non-text)', nBlue, nSurface, min: 3);

  stdout
    ..writeln()
    ..writeln('$_failures pair(s) below their threshold.');
}
