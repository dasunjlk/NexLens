import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Shared encrypted local database instance for the application.
final appDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final database = await AppDatabase.create();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});
