# Screen choices of the store license

What the spec does not decide and the builder chose, for the owner to check in the app.

## 2026-12-25, at 412e258

- Screen: Licencia is laid out as Respaldo, with an app bar, a narrow column and the help first (`lib/features/backup/presentation/pages/backup_page.dart`).
- Screen: the menu entry "Licencia" and the button "Cargar licencia" have the icon `Icons.vpn_key_outlined`; the other menu entries have an icon each (`lib/core/navigation/user_menu.dart`).
- Screen: "Cargar licencia" is the filled button and "Copiar código" the outlined one, with a copy icon (`lib/features/backup/presentation/pages/backup_page.dart`).
- Screen: the PC's code is shown in the large spaced style of the recovery code (`lib/core/design_system/theme/app_text_styles.dart`, `recoveryCode`).
- Screen: "Código copiado." shows next to its button, and goes away when the screen is left or a license is loaded; no precedent.
- Screen: the notice of a loaded license shows under the button in bold (`lib/features/backup/presentation/pages/backup_page.dart`).
- Screen: a license whose last day is past is announced as "Licencia cargada, pero venció el {fecha}." also during its days of grace; no precedent.
- Screen: leaving Licencia also takes away the refusal under the field, and the pasted text stays (`lib/features/backup/presentation/bloc/backup_bloc.dart`).
- Screen: the refusal goes away as soon as the text changes (`lib/features/catalog/presentation/widgets/organisms/stock_exit_dialog.dart`).
- Screen: while a license is loading only its button is off, and its label does not change; no precedent.
- Screen: after a load, accepted or refused, the focus goes back to the field, unless another tab is in front; no precedent.
- Screen: with the PC's code unreadable, the help about sending the code still shows, the field can still be typed in, and Enter does nothing; no precedent.
- Screen: "Cargando…" shows until both the code and the status are known (`lib/features/backup/presentation/pages/backup_page.dart`).
- Screen: the character counter shows only from 80% of the 1,000 (`lib/core/design_system/forms/text_limits.dart`, `counter`).
- Screen: in Licencia the status is in the error colour while it does not sell, and in strong text otherwise; no precedent.
- Screen: while the license is not known, the line under "Cobrar" is the usual one even with no cash session open; the notice of the cash session still shows.
- Screen: when "Ver licencia" asks about a product being edited and she answers "Volver", she stays in Venta with the focus in its field (`lib/core/navigation/user_menu.dart`).
- Screen: coming back to Venta from Licencia puts the focus in the sale's field (`lib/features/sales/presentation/pages/sale_page.dart`).
