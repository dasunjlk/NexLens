import 'package:drift/drift.dart';

// 1. User Profiles Table
class UserProfiles extends Table {
  TextColumn get id => text()(); // Supabase Auth User ID
  TextColumn get email => text()();
  TextColumn get displayName => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// 2. Captures Table
class Captures extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  TextColumn get imagePath => text()();
  IntColumn get width => integer().withDefault(const Constant(0))();
  IntColumn get height => integer().withDefault(const Constant(0))();
  RealColumn get qualityScore => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 3. Recognition Results Table
class RecognitionResults extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get captureId => integer().references(Captures, #id)();
  TextColumn get domain =>
      text()(); // text, packaged_product, prepared_food, flora_fauna, equation
  RealColumn get confidence => real()();
  TextColumn get entity => text().nullable()();
  TextColumn get label => text().nullable()();
  TextColumn get payloadJson => text()(); // Structured JSON payload
  TextColumn get dataSource => text().nullable()();
  BoolColumn get unresolved => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 4. Conversation Messages Table
class ConversationMessages extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get captureId => integer().references(Captures, #id)();
  TextColumn get role => text()(); // user / assistant
  TextColumn get message => text()();
  RealColumn get confidence => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 5. API Cache Table
class ApiCaches extends Table {
  TextColumn get cacheKey => text()(); // e.g. barcode / ISBN
  TextColumn get provider => text()(); // open_food_facts, open_library, etc.
  TextColumn get responseJson => text()();
  DateTimeColumn get expiresAt => dateTime()();

  @override
  Set<Column> get primaryKey => {cacheKey};
}

// 6. Cost Logs Table
class CostLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get endpoint => text()();
  TextColumn get modelTier => text()();
  RealColumn get cost => real()();
  IntColumn get latencyMs => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// 7. Consent Records Table
class ConsentRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text()();
  BoolColumn get granted => boolean()();
  TextColumn get scope => text()(); // e.g. training_data_contribution
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

// 8. Routing Decision Logs Table (T034 / T035)
class RoutingDecisionLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get captureId => integer().nullable().references(Captures, #id)();
  TextColumn get userId => text()();
  TextColumn get strategy => text().nullable()();
  RealColumn get topConfidence => real().nullable()();
  RealColumn get threshold => real()();
  TextColumn get action => text()();
  TextColumn get selectedDomainsJson => text()();
  BoolColumn get overridden => boolean().withDefault(const Constant(false))();
  RealColumn get latencyMs => real().nullable()();
  RealColumn get costUsd => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
