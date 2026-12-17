---
name: verify
description: Drive the real Windows app from inside, on throwaway data, to observe a change on screen and on the printed ticket
---

No synthetic mouse or keyboard on the owner's desktop: `driver_main.dart` runs the real `main()` and
takes commands over `http://127.0.0.1:8791`. Documents folder and preferences point at `VROOT`, so
the store's database is never opened. The window does appear on the desktop.

1. `VROOT` = an absolute path (forward slashes) outside the repo, with `data/` and `shots/` in it.
2. In the background, from the repo root:
   `"$LOCALAPPDATA/Pub/Cache/bin/fvm.bat" flutter run -d windows --debug --dart-define=SEED=demo "--dart-define=VROOT=$VROOT" -t .claude/skills/verify/driver_main.dart`
   Ready when `curl --data text http://127.0.0.1:8791` answers. Stop it by its task id.
3. Send commands through stdin, or accents break: `printf '%s' 'tap~Dueña Demo' | curl -s --data-binary @- http://127.0.0.1:8791`

Commands: `text`, `tap~<text>[~<n>]`, `type~<field label or *>~<value>`, `key~f12`, `shot~<name>` (letters, digits, `_` and `-` only)
(PNG in `VROOT/shots`). Each answers with the text that can be tapped now: text scrolled out of a
dialog is missing from it.

Start: `tap~Dueña Demo`, then tap 1, 2, 3, 4; `type~*~50` and `key~enter` open the cash session. User
menu → Impresora → `tap~Usar esta~0` prints to `.txt` files under `VROOT/data/LicoreriaSystem`.

Gotchas:
- `*` (focused field) fails while another window is in front: name the field, `type~Código o nombre~…`.
- A dialog whose button repeats its title needs `~1` (`tap~Cerrar caja~1`).
- `key~tab` scrolls a dialog to what is below.
- Enter, Esc, Tab and the arrows do nothing in any dialog: the app may still hold a modifier as pressed after someone
  switched windows (Alt+Tab). Release them with `key~alt left`, `key~alt right`, and the same for `control`, `shift` and
  `meta`, then send the key again. The window does not need to be in front.
- A command loses the spaces at its end: to type them, close the value with `~.`, as in `type~Motivo~   ~.`.
- The "Zone mismatch" in the log comes from the driver, not from the app.
- Only one instance runs: with the app already open, installed or not, the driver shows that one and ends.
