import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/features/backup/domain/repositories/backup_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockBackupRepository extends Mock implements BackupRepository {}

class MockAppLogger extends Mock implements AppLogger {}
