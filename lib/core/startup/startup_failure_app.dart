import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/newer_database_exception.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/design_system/widgets/centered_panel.dart';

/// What opens when the app could not start: the reason, and what to do.
///
/// The window only shows with its first frame. Without this one the app would
/// stay running with no window, and since it opens only once, every later
/// double click would do nothing.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (error) {
      NewerDatabaseException() => (
        AppStrings.olderThanDataTitle,
        AppStrings.olderThanData,
      ),
      _ => (AppStrings.startupFailureTitle, AppStrings.startupFailure),
    };
    return MaterialApp(
      title: AppStrings.brand,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: CenteredPanel(title: title, child: Text(message)),
      ),
    );
  }
}
