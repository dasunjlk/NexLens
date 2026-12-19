// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UserProfilesTable extends UserProfiles
    with TableInfo<$UserProfilesTable, UserProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, email, displayName, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $UserProfilesTable createAlias(String alias) {
    return $UserProfilesTable(attachedDatabase, alias);
  }
}

class UserProfile extends DataClass implements Insertable<UserProfile> {
  final String id;
  final String email;
  final String? displayName;
  final DateTime createdAt;
  const UserProfile({
    required this.id,
    required this.email,
    this.displayName,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['email'] = Variable<String>(email);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UserProfilesCompanion toCompanion(bool nullToAbsent) {
    return UserProfilesCompanion(
      id: Value(id),
      email: Value(email),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      createdAt: Value(createdAt),
    );
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserProfile(
      id: serializer.fromJson<String>(json['id']),
      email: serializer.fromJson<String>(json['email']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'email': serializer.toJson<String>(email),
      'displayName': serializer.toJson<String?>(displayName),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  UserProfile copyWith({
    String? id,
    String? email,
    Value<String?> displayName = const Value.absent(),
    DateTime? createdAt,
  }) => UserProfile(
    id: id ?? this.id,
    email: email ?? this.email,
    displayName: displayName.present ? displayName.value : this.displayName,
    createdAt: createdAt ?? this.createdAt,
  );
  UserProfile copyWithCompanion(UserProfilesCompanion data) {
    return UserProfile(
      id: data.id.present ? data.id.value : this.id,
      email: data.email.present ? data.email.value : this.email,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfile(')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, email, displayName, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfile &&
          other.id == this.id &&
          other.email == this.email &&
          other.displayName == this.displayName &&
          other.createdAt == this.createdAt);
}

class UserProfilesCompanion extends UpdateCompanion<UserProfile> {
  final Value<String> id;
  final Value<String> email;
  final Value<String?> displayName;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const UserProfilesCompanion({
    this.id = const Value.absent(),
    this.email = const Value.absent(),
    this.displayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserProfilesCompanion.insert({
    required String id,
    required String email,
    this.displayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       email = Value(email);
  static Insertable<UserProfile> custom({
    Expression<String>? id,
    Expression<String>? email,
    Expression<String>? displayName,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (email != null) 'email': email,
      if (displayName != null) 'display_name': displayName,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? email,
    Value<String?>? displayName,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return UserProfilesCompanion(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfilesCompanion(')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CapturesTable extends Captures with TableInfo<$CapturesTable, Capture> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CapturesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _qualityScoreMeta = const VerificationMeta(
    'qualityScore',
  );
  @override
  late final GeneratedColumn<double> qualityScore = GeneratedColumn<double>(
    'quality_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    imagePath,
    width,
    height,
    qualityScore,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'captures';
  @override
  VerificationContext validateIntegrity(
    Insertable<Capture> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    } else if (isInserting) {
      context.missing(_imagePathMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('quality_score')) {
      context.handle(
        _qualityScoreMeta,
        qualityScore.isAcceptableOrUnknown(
          data['quality_score']!,
          _qualityScoreMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Capture map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Capture(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      qualityScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quality_score'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CapturesTable createAlias(String alias) {
    return $CapturesTable(attachedDatabase, alias);
  }
}

class Capture extends DataClass implements Insertable<Capture> {
  final int id;
  final String userId;
  final String imagePath;
  final int width;
  final int height;
  final double? qualityScore;
  final DateTime createdAt;
  const Capture({
    required this.id,
    required this.userId,
    required this.imagePath,
    required this.width,
    required this.height,
    this.qualityScore,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<String>(userId);
    map['image_path'] = Variable<String>(imagePath);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    if (!nullToAbsent || qualityScore != null) {
      map['quality_score'] = Variable<double>(qualityScore);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CapturesCompanion toCompanion(bool nullToAbsent) {
    return CapturesCompanion(
      id: Value(id),
      userId: Value(userId),
      imagePath: Value(imagePath),
      width: Value(width),
      height: Value(height),
      qualityScore: qualityScore == null && nullToAbsent
          ? const Value.absent()
          : Value(qualityScore),
      createdAt: Value(createdAt),
    );
  }

  factory Capture.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Capture(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      imagePath: serializer.fromJson<String>(json['imagePath']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      qualityScore: serializer.fromJson<double?>(json['qualityScore']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<String>(userId),
      'imagePath': serializer.toJson<String>(imagePath),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'qualityScore': serializer.toJson<double?>(qualityScore),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Capture copyWith({
    int? id,
    String? userId,
    String? imagePath,
    int? width,
    int? height,
    Value<double?> qualityScore = const Value.absent(),
    DateTime? createdAt,
  }) => Capture(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    imagePath: imagePath ?? this.imagePath,
    width: width ?? this.width,
    height: height ?? this.height,
    qualityScore: qualityScore.present ? qualityScore.value : this.qualityScore,
    createdAt: createdAt ?? this.createdAt,
  );
  Capture copyWithCompanion(CapturesCompanion data) {
    return Capture(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      qualityScore: data.qualityScore.present
          ? data.qualityScore.value
          : this.qualityScore,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Capture(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('imagePath: $imagePath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('qualityScore: $qualityScore, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    imagePath,
    width,
    height,
    qualityScore,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Capture &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.imagePath == this.imagePath &&
          other.width == this.width &&
          other.height == this.height &&
          other.qualityScore == this.qualityScore &&
          other.createdAt == this.createdAt);
}

class CapturesCompanion extends UpdateCompanion<Capture> {
  final Value<int> id;
  final Value<String> userId;
  final Value<String> imagePath;
  final Value<int> width;
  final Value<int> height;
  final Value<double?> qualityScore;
  final Value<DateTime> createdAt;
  const CapturesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.qualityScore = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CapturesCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    required String imagePath,
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.qualityScore = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : userId = Value(userId),
       imagePath = Value(imagePath);
  static Insertable<Capture> custom({
    Expression<int>? id,
    Expression<String>? userId,
    Expression<String>? imagePath,
    Expression<int>? width,
    Expression<int>? height,
    Expression<double>? qualityScore,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (imagePath != null) 'image_path': imagePath,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (qualityScore != null) 'quality_score': qualityScore,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CapturesCompanion copyWith({
    Value<int>? id,
    Value<String>? userId,
    Value<String>? imagePath,
    Value<int>? width,
    Value<int>? height,
    Value<double?>? qualityScore,
    Value<DateTime>? createdAt,
  }) {
    return CapturesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      imagePath: imagePath ?? this.imagePath,
      width: width ?? this.width,
      height: height ?? this.height,
      qualityScore: qualityScore ?? this.qualityScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (qualityScore.present) {
      map['quality_score'] = Variable<double>(qualityScore.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CapturesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('imagePath: $imagePath, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('qualityScore: $qualityScore, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $RecognitionResultsTable extends RecognitionResults
    with TableInfo<$RecognitionResultsTable, RecognitionResult> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecognitionResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _captureIdMeta = const VerificationMeta(
    'captureId',
  );
  @override
  late final GeneratedColumn<int> captureId = GeneratedColumn<int>(
    'capture_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES captures (id)',
    ),
  );
  static const VerificationMeta _domainMeta = const VerificationMeta('domain');
  @override
  late final GeneratedColumn<String> domain = GeneratedColumn<String>(
    'domain',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataSourceMeta = const VerificationMeta(
    'dataSource',
  );
  @override
  late final GeneratedColumn<String> dataSource = GeneratedColumn<String>(
    'data_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unresolvedMeta = const VerificationMeta(
    'unresolved',
  );
  @override
  late final GeneratedColumn<bool> unresolved = GeneratedColumn<bool>(
    'unresolved',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unresolved" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    captureId,
    domain,
    confidence,
    entity,
    label,
    payloadJson,
    dataSource,
    unresolved,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recognition_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecognitionResult> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('capture_id')) {
      context.handle(
        _captureIdMeta,
        captureId.isAcceptableOrUnknown(data['capture_id']!, _captureIdMeta),
      );
    } else if (isInserting) {
      context.missing(_captureIdMeta);
    }
    if (data.containsKey('domain')) {
      context.handle(
        _domainMeta,
        domain.isAcceptableOrUnknown(data['domain']!, _domainMeta),
      );
    } else if (isInserting) {
      context.missing(_domainMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('data_source')) {
      context.handle(
        _dataSourceMeta,
        dataSource.isAcceptableOrUnknown(data['data_source']!, _dataSourceMeta),
      );
    }
    if (data.containsKey('unresolved')) {
      context.handle(
        _unresolvedMeta,
        unresolved.isAcceptableOrUnknown(data['unresolved']!, _unresolvedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecognitionResult map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecognitionResult(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      captureId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capture_id'],
      )!,
      domain: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}domain'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      dataSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data_source'],
      ),
      unresolved: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unresolved'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $RecognitionResultsTable createAlias(String alias) {
    return $RecognitionResultsTable(attachedDatabase, alias);
  }
}

class RecognitionResult extends DataClass
    implements Insertable<RecognitionResult> {
  final int id;
  final int captureId;
  final String domain;
  final double confidence;
  final String? entity;
  final String? label;
  final String payloadJson;
  final String? dataSource;
  final bool unresolved;
  final DateTime createdAt;
  const RecognitionResult({
    required this.id,
    required this.captureId,
    required this.domain,
    required this.confidence,
    this.entity,
    this.label,
    required this.payloadJson,
    this.dataSource,
    required this.unresolved,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['capture_id'] = Variable<int>(captureId);
    map['domain'] = Variable<String>(domain);
    map['confidence'] = Variable<double>(confidence);
    if (!nullToAbsent || entity != null) {
      map['entity'] = Variable<String>(entity);
    }
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    if (!nullToAbsent || dataSource != null) {
      map['data_source'] = Variable<String>(dataSource);
    }
    map['unresolved'] = Variable<bool>(unresolved);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RecognitionResultsCompanion toCompanion(bool nullToAbsent) {
    return RecognitionResultsCompanion(
      id: Value(id),
      captureId: Value(captureId),
      domain: Value(domain),
      confidence: Value(confidence),
      entity: entity == null && nullToAbsent
          ? const Value.absent()
          : Value(entity),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      payloadJson: Value(payloadJson),
      dataSource: dataSource == null && nullToAbsent
          ? const Value.absent()
          : Value(dataSource),
      unresolved: Value(unresolved),
      createdAt: Value(createdAt),
    );
  }

  factory RecognitionResult.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecognitionResult(
      id: serializer.fromJson<int>(json['id']),
      captureId: serializer.fromJson<int>(json['captureId']),
      domain: serializer.fromJson<String>(json['domain']),
      confidence: serializer.fromJson<double>(json['confidence']),
      entity: serializer.fromJson<String?>(json['entity']),
      label: serializer.fromJson<String?>(json['label']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      dataSource: serializer.fromJson<String?>(json['dataSource']),
      unresolved: serializer.fromJson<bool>(json['unresolved']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'captureId': serializer.toJson<int>(captureId),
      'domain': serializer.toJson<String>(domain),
      'confidence': serializer.toJson<double>(confidence),
      'entity': serializer.toJson<String?>(entity),
      'label': serializer.toJson<String?>(label),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'dataSource': serializer.toJson<String?>(dataSource),
      'unresolved': serializer.toJson<bool>(unresolved),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  RecognitionResult copyWith({
    int? id,
    int? captureId,
    String? domain,
    double? confidence,
    Value<String?> entity = const Value.absent(),
    Value<String?> label = const Value.absent(),
    String? payloadJson,
    Value<String?> dataSource = const Value.absent(),
    bool? unresolved,
    DateTime? createdAt,
  }) => RecognitionResult(
    id: id ?? this.id,
    captureId: captureId ?? this.captureId,
    domain: domain ?? this.domain,
    confidence: confidence ?? this.confidence,
    entity: entity.present ? entity.value : this.entity,
    label: label.present ? label.value : this.label,
    payloadJson: payloadJson ?? this.payloadJson,
    dataSource: dataSource.present ? dataSource.value : this.dataSource,
    unresolved: unresolved ?? this.unresolved,
    createdAt: createdAt ?? this.createdAt,
  );
  RecognitionResult copyWithCompanion(RecognitionResultsCompanion data) {
    return RecognitionResult(
      id: data.id.present ? data.id.value : this.id,
      captureId: data.captureId.present ? data.captureId.value : this.captureId,
      domain: data.domain.present ? data.domain.value : this.domain,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      entity: data.entity.present ? data.entity.value : this.entity,
      label: data.label.present ? data.label.value : this.label,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      dataSource: data.dataSource.present
          ? data.dataSource.value
          : this.dataSource,
      unresolved: data.unresolved.present
          ? data.unresolved.value
          : this.unresolved,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecognitionResult(')
          ..write('id: $id, ')
          ..write('captureId: $captureId, ')
          ..write('domain: $domain, ')
          ..write('confidence: $confidence, ')
          ..write('entity: $entity, ')
          ..write('label: $label, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('dataSource: $dataSource, ')
          ..write('unresolved: $unresolved, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    captureId,
    domain,
    confidence,
    entity,
    label,
    payloadJson,
    dataSource,
    unresolved,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecognitionResult &&
          other.id == this.id &&
          other.captureId == this.captureId &&
          other.domain == this.domain &&
          other.confidence == this.confidence &&
          other.entity == this.entity &&
          other.label == this.label &&
          other.payloadJson == this.payloadJson &&
          other.dataSource == this.dataSource &&
          other.unresolved == this.unresolved &&
          other.createdAt == this.createdAt);
}

class RecognitionResultsCompanion extends UpdateCompanion<RecognitionResult> {
  final Value<int> id;
  final Value<int> captureId;
  final Value<String> domain;
  final Value<double> confidence;
  final Value<String?> entity;
  final Value<String?> label;
  final Value<String> payloadJson;
  final Value<String?> dataSource;
  final Value<bool> unresolved;
  final Value<DateTime> createdAt;
  const RecognitionResultsCompanion({
    this.id = const Value.absent(),
    this.captureId = const Value.absent(),
    this.domain = const Value.absent(),
    this.confidence = const Value.absent(),
    this.entity = const Value.absent(),
    this.label = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.dataSource = const Value.absent(),
    this.unresolved = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RecognitionResultsCompanion.insert({
    this.id = const Value.absent(),
    required int captureId,
    required String domain,
    required double confidence,
    this.entity = const Value.absent(),
    this.label = const Value.absent(),
    required String payloadJson,
    this.dataSource = const Value.absent(),
    this.unresolved = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : captureId = Value(captureId),
       domain = Value(domain),
       confidence = Value(confidence),
       payloadJson = Value(payloadJson);
  static Insertable<RecognitionResult> custom({
    Expression<int>? id,
    Expression<int>? captureId,
    Expression<String>? domain,
    Expression<double>? confidence,
    Expression<String>? entity,
    Expression<String>? label,
    Expression<String>? payloadJson,
    Expression<String>? dataSource,
    Expression<bool>? unresolved,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (captureId != null) 'capture_id': captureId,
      if (domain != null) 'domain': domain,
      if (confidence != null) 'confidence': confidence,
      if (entity != null) 'entity': entity,
      if (label != null) 'label': label,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (dataSource != null) 'data_source': dataSource,
      if (unresolved != null) 'unresolved': unresolved,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RecognitionResultsCompanion copyWith({
    Value<int>? id,
    Value<int>? captureId,
    Value<String>? domain,
    Value<double>? confidence,
    Value<String?>? entity,
    Value<String?>? label,
    Value<String>? payloadJson,
    Value<String?>? dataSource,
    Value<bool>? unresolved,
    Value<DateTime>? createdAt,
  }) {
    return RecognitionResultsCompanion(
      id: id ?? this.id,
      captureId: captureId ?? this.captureId,
      domain: domain ?? this.domain,
      confidence: confidence ?? this.confidence,
      entity: entity ?? this.entity,
      label: label ?? this.label,
      payloadJson: payloadJson ?? this.payloadJson,
      dataSource: dataSource ?? this.dataSource,
      unresolved: unresolved ?? this.unresolved,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (captureId.present) {
      map['capture_id'] = Variable<int>(captureId.value);
    }
    if (domain.present) {
      map['domain'] = Variable<String>(domain.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (dataSource.present) {
      map['data_source'] = Variable<String>(dataSource.value);
    }
    if (unresolved.present) {
      map['unresolved'] = Variable<bool>(unresolved.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecognitionResultsCompanion(')
          ..write('id: $id, ')
          ..write('captureId: $captureId, ')
          ..write('domain: $domain, ')
          ..write('confidence: $confidence, ')
          ..write('entity: $entity, ')
          ..write('label: $label, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('dataSource: $dataSource, ')
          ..write('unresolved: $unresolved, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ConversationMessagesTable extends ConversationMessages
    with TableInfo<$ConversationMessagesTable, ConversationMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _captureIdMeta = const VerificationMeta(
    'captureId',
  );
  @override
  late final GeneratedColumn<int> captureId = GeneratedColumn<int>(
    'capture_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES captures (id)',
    ),
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    captureId,
    role,
    message,
    confidence,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversation_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversationMessage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('capture_id')) {
      context.handle(
        _captureIdMeta,
        captureId.isAcceptableOrUnknown(data['capture_id']!, _captureIdMeta),
      );
    } else if (isInserting) {
      context.missing(_captureIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConversationMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversationMessage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      captureId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capture_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ConversationMessagesTable createAlias(String alias) {
    return $ConversationMessagesTable(attachedDatabase, alias);
  }
}

class ConversationMessage extends DataClass
    implements Insertable<ConversationMessage> {
  final int id;
  final int captureId;
  final String role;
  final String message;
  final double? confidence;
  final DateTime createdAt;
  const ConversationMessage({
    required this.id,
    required this.captureId,
    required this.role,
    required this.message,
    this.confidence,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['capture_id'] = Variable<int>(captureId);
    map['role'] = Variable<String>(role);
    map['message'] = Variable<String>(message);
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ConversationMessagesCompanion toCompanion(bool nullToAbsent) {
    return ConversationMessagesCompanion(
      id: Value(id),
      captureId: Value(captureId),
      role: Value(role),
      message: Value(message),
      confidence: confidence == null && nullToAbsent
          ? const Value.absent()
          : Value(confidence),
      createdAt: Value(createdAt),
    );
  }

  factory ConversationMessage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversationMessage(
      id: serializer.fromJson<int>(json['id']),
      captureId: serializer.fromJson<int>(json['captureId']),
      role: serializer.fromJson<String>(json['role']),
      message: serializer.fromJson<String>(json['message']),
      confidence: serializer.fromJson<double?>(json['confidence']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'captureId': serializer.toJson<int>(captureId),
      'role': serializer.toJson<String>(role),
      'message': serializer.toJson<String>(message),
      'confidence': serializer.toJson<double?>(confidence),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ConversationMessage copyWith({
    int? id,
    int? captureId,
    String? role,
    String? message,
    Value<double?> confidence = const Value.absent(),
    DateTime? createdAt,
  }) => ConversationMessage(
    id: id ?? this.id,
    captureId: captureId ?? this.captureId,
    role: role ?? this.role,
    message: message ?? this.message,
    confidence: confidence.present ? confidence.value : this.confidence,
    createdAt: createdAt ?? this.createdAt,
  );
  ConversationMessage copyWithCompanion(ConversationMessagesCompanion data) {
    return ConversationMessage(
      id: data.id.present ? data.id.value : this.id,
      captureId: data.captureId.present ? data.captureId.value : this.captureId,
      role: data.role.present ? data.role.value : this.role,
      message: data.message.present ? data.message.value : this.message,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversationMessage(')
          ..write('id: $id, ')
          ..write('captureId: $captureId, ')
          ..write('role: $role, ')
          ..write('message: $message, ')
          ..write('confidence: $confidence, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, captureId, role, message, confidence, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversationMessage &&
          other.id == this.id &&
          other.captureId == this.captureId &&
          other.role == this.role &&
          other.message == this.message &&
          other.confidence == this.confidence &&
          other.createdAt == this.createdAt);
}

class ConversationMessagesCompanion
    extends UpdateCompanion<ConversationMessage> {
  final Value<int> id;
  final Value<int> captureId;
  final Value<String> role;
  final Value<String> message;
  final Value<double?> confidence;
  final Value<DateTime> createdAt;
  const ConversationMessagesCompanion({
    this.id = const Value.absent(),
    this.captureId = const Value.absent(),
    this.role = const Value.absent(),
    this.message = const Value.absent(),
    this.confidence = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ConversationMessagesCompanion.insert({
    this.id = const Value.absent(),
    required int captureId,
    required String role,
    required String message,
    this.confidence = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : captureId = Value(captureId),
       role = Value(role),
       message = Value(message);
  static Insertable<ConversationMessage> custom({
    Expression<int>? id,
    Expression<int>? captureId,
    Expression<String>? role,
    Expression<String>? message,
    Expression<double>? confidence,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (captureId != null) 'capture_id': captureId,
      if (role != null) 'role': role,
      if (message != null) 'message': message,
      if (confidence != null) 'confidence': confidence,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ConversationMessagesCompanion copyWith({
    Value<int>? id,
    Value<int>? captureId,
    Value<String>? role,
    Value<String>? message,
    Value<double?>? confidence,
    Value<DateTime>? createdAt,
  }) {
    return ConversationMessagesCompanion(
      id: id ?? this.id,
      captureId: captureId ?? this.captureId,
      role: role ?? this.role,
      message: message ?? this.message,
      confidence: confidence ?? this.confidence,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (captureId.present) {
      map['capture_id'] = Variable<int>(captureId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationMessagesCompanion(')
          ..write('id: $id, ')
          ..write('captureId: $captureId, ')
          ..write('role: $role, ')
          ..write('message: $message, ')
          ..write('confidence: $confidence, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ApiCachesTable extends ApiCaches
    with TableInfo<$ApiCachesTable, ApiCache> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ApiCachesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _responseJsonMeta = const VerificationMeta(
    'responseJson',
  );
  @override
  late final GeneratedColumn<String> responseJson = GeneratedColumn<String>(
    'response_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    cacheKey,
    provider,
    responseJson,
    expiresAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'api_caches';
  @override
  VerificationContext validateIntegrity(
    Insertable<ApiCache> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    if (data.containsKey('response_json')) {
      context.handle(
        _responseJsonMeta,
        responseJson.isAcceptableOrUnknown(
          data['response_json']!,
          _responseJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_responseJsonMeta);
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  ApiCache map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ApiCache(
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
      responseJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}response_json'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      )!,
    );
  }

  @override
  $ApiCachesTable createAlias(String alias) {
    return $ApiCachesTable(attachedDatabase, alias);
  }
}

class ApiCache extends DataClass implements Insertable<ApiCache> {
  final String cacheKey;
  final String provider;
  final String responseJson;
  final DateTime expiresAt;
  const ApiCache({
    required this.cacheKey,
    required this.provider,
    required this.responseJson,
    required this.expiresAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['provider'] = Variable<String>(provider);
    map['response_json'] = Variable<String>(responseJson);
    map['expires_at'] = Variable<DateTime>(expiresAt);
    return map;
  }

  ApiCachesCompanion toCompanion(bool nullToAbsent) {
    return ApiCachesCompanion(
      cacheKey: Value(cacheKey),
      provider: Value(provider),
      responseJson: Value(responseJson),
      expiresAt: Value(expiresAt),
    );
  }

  factory ApiCache.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ApiCache(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      provider: serializer.fromJson<String>(json['provider']),
      responseJson: serializer.fromJson<String>(json['responseJson']),
      expiresAt: serializer.fromJson<DateTime>(json['expiresAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'provider': serializer.toJson<String>(provider),
      'responseJson': serializer.toJson<String>(responseJson),
      'expiresAt': serializer.toJson<DateTime>(expiresAt),
    };
  }

  ApiCache copyWith({
    String? cacheKey,
    String? provider,
    String? responseJson,
    DateTime? expiresAt,
  }) => ApiCache(
    cacheKey: cacheKey ?? this.cacheKey,
    provider: provider ?? this.provider,
    responseJson: responseJson ?? this.responseJson,
    expiresAt: expiresAt ?? this.expiresAt,
  );
  ApiCache copyWithCompanion(ApiCachesCompanion data) {
    return ApiCache(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      provider: data.provider.present ? data.provider.value : this.provider,
      responseJson: data.responseJson.present
          ? data.responseJson.value
          : this.responseJson,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ApiCache(')
          ..write('cacheKey: $cacheKey, ')
          ..write('provider: $provider, ')
          ..write('responseJson: $responseJson, ')
          ..write('expiresAt: $expiresAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cacheKey, provider, responseJson, expiresAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ApiCache &&
          other.cacheKey == this.cacheKey &&
          other.provider == this.provider &&
          other.responseJson == this.responseJson &&
          other.expiresAt == this.expiresAt);
}

class ApiCachesCompanion extends UpdateCompanion<ApiCache> {
  final Value<String> cacheKey;
  final Value<String> provider;
  final Value<String> responseJson;
  final Value<DateTime> expiresAt;
  final Value<int> rowid;
  const ApiCachesCompanion({
    this.cacheKey = const Value.absent(),
    this.provider = const Value.absent(),
    this.responseJson = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ApiCachesCompanion.insert({
    required String cacheKey,
    required String provider,
    required String responseJson,
    required DateTime expiresAt,
    this.rowid = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       provider = Value(provider),
       responseJson = Value(responseJson),
       expiresAt = Value(expiresAt);
  static Insertable<ApiCache> custom({
    Expression<String>? cacheKey,
    Expression<String>? provider,
    Expression<String>? responseJson,
    Expression<DateTime>? expiresAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (provider != null) 'provider': provider,
      if (responseJson != null) 'response_json': responseJson,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ApiCachesCompanion copyWith({
    Value<String>? cacheKey,
    Value<String>? provider,
    Value<String>? responseJson,
    Value<DateTime>? expiresAt,
    Value<int>? rowid,
  }) {
    return ApiCachesCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      provider: provider ?? this.provider,
      responseJson: responseJson ?? this.responseJson,
      expiresAt: expiresAt ?? this.expiresAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (responseJson.present) {
      map['response_json'] = Variable<String>(responseJson.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ApiCachesCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('provider: $provider, ')
          ..write('responseJson: $responseJson, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CostLogsTable extends CostLogs with TableInfo<$CostLogsTable, CostLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CostLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _endpointMeta = const VerificationMeta(
    'endpoint',
  );
  @override
  late final GeneratedColumn<String> endpoint = GeneratedColumn<String>(
    'endpoint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelTierMeta = const VerificationMeta(
    'modelTier',
  );
  @override
  late final GeneratedColumn<String> modelTier = GeneratedColumn<String>(
    'model_tier',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _costMeta = const VerificationMeta('cost');
  @override
  late final GeneratedColumn<double> cost = GeneratedColumn<double>(
    'cost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latencyMsMeta = const VerificationMeta(
    'latencyMs',
  );
  @override
  late final GeneratedColumn<int> latencyMs = GeneratedColumn<int>(
    'latency_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    endpoint,
    modelTier,
    cost,
    latencyMs,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cost_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CostLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('endpoint')) {
      context.handle(
        _endpointMeta,
        endpoint.isAcceptableOrUnknown(data['endpoint']!, _endpointMeta),
      );
    } else if (isInserting) {
      context.missing(_endpointMeta);
    }
    if (data.containsKey('model_tier')) {
      context.handle(
        _modelTierMeta,
        modelTier.isAcceptableOrUnknown(data['model_tier']!, _modelTierMeta),
      );
    } else if (isInserting) {
      context.missing(_modelTierMeta);
    }
    if (data.containsKey('cost')) {
      context.handle(
        _costMeta,
        cost.isAcceptableOrUnknown(data['cost']!, _costMeta),
      );
    } else if (isInserting) {
      context.missing(_costMeta);
    }
    if (data.containsKey('latency_ms')) {
      context.handle(
        _latencyMsMeta,
        latencyMs.isAcceptableOrUnknown(data['latency_ms']!, _latencyMsMeta),
      );
    } else if (isInserting) {
      context.missing(_latencyMsMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CostLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CostLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      endpoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint'],
      )!,
      modelTier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_tier'],
      )!,
      cost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}cost'],
      )!,
      latencyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_ms'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CostLogsTable createAlias(String alias) {
    return $CostLogsTable(attachedDatabase, alias);
  }
}

class CostLog extends DataClass implements Insertable<CostLog> {
  final int id;
  final String endpoint;
  final String modelTier;
  final double cost;
  final int latencyMs;
  final DateTime createdAt;
  const CostLog({
    required this.id,
    required this.endpoint,
    required this.modelTier,
    required this.cost,
    required this.latencyMs,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['endpoint'] = Variable<String>(endpoint);
    map['model_tier'] = Variable<String>(modelTier);
    map['cost'] = Variable<double>(cost);
    map['latency_ms'] = Variable<int>(latencyMs);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CostLogsCompanion toCompanion(bool nullToAbsent) {
    return CostLogsCompanion(
      id: Value(id),
      endpoint: Value(endpoint),
      modelTier: Value(modelTier),
      cost: Value(cost),
      latencyMs: Value(latencyMs),
      createdAt: Value(createdAt),
    );
  }

  factory CostLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CostLog(
      id: serializer.fromJson<int>(json['id']),
      endpoint: serializer.fromJson<String>(json['endpoint']),
      modelTier: serializer.fromJson<String>(json['modelTier']),
      cost: serializer.fromJson<double>(json['cost']),
      latencyMs: serializer.fromJson<int>(json['latencyMs']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'endpoint': serializer.toJson<String>(endpoint),
      'modelTier': serializer.toJson<String>(modelTier),
      'cost': serializer.toJson<double>(cost),
      'latencyMs': serializer.toJson<int>(latencyMs),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CostLog copyWith({
    int? id,
    String? endpoint,
    String? modelTier,
    double? cost,
    int? latencyMs,
    DateTime? createdAt,
  }) => CostLog(
    id: id ?? this.id,
    endpoint: endpoint ?? this.endpoint,
    modelTier: modelTier ?? this.modelTier,
    cost: cost ?? this.cost,
    latencyMs: latencyMs ?? this.latencyMs,
    createdAt: createdAt ?? this.createdAt,
  );
  CostLog copyWithCompanion(CostLogsCompanion data) {
    return CostLog(
      id: data.id.present ? data.id.value : this.id,
      endpoint: data.endpoint.present ? data.endpoint.value : this.endpoint,
      modelTier: data.modelTier.present ? data.modelTier.value : this.modelTier,
      cost: data.cost.present ? data.cost.value : this.cost,
      latencyMs: data.latencyMs.present ? data.latencyMs.value : this.latencyMs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CostLog(')
          ..write('id: $id, ')
          ..write('endpoint: $endpoint, ')
          ..write('modelTier: $modelTier, ')
          ..write('cost: $cost, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, endpoint, modelTier, cost, latencyMs, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CostLog &&
          other.id == this.id &&
          other.endpoint == this.endpoint &&
          other.modelTier == this.modelTier &&
          other.cost == this.cost &&
          other.latencyMs == this.latencyMs &&
          other.createdAt == this.createdAt);
}

class CostLogsCompanion extends UpdateCompanion<CostLog> {
  final Value<int> id;
  final Value<String> endpoint;
  final Value<String> modelTier;
  final Value<double> cost;
  final Value<int> latencyMs;
  final Value<DateTime> createdAt;
  const CostLogsCompanion({
    this.id = const Value.absent(),
    this.endpoint = const Value.absent(),
    this.modelTier = const Value.absent(),
    this.cost = const Value.absent(),
    this.latencyMs = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CostLogsCompanion.insert({
    this.id = const Value.absent(),
    required String endpoint,
    required String modelTier,
    required double cost,
    required int latencyMs,
    this.createdAt = const Value.absent(),
  }) : endpoint = Value(endpoint),
       modelTier = Value(modelTier),
       cost = Value(cost),
       latencyMs = Value(latencyMs);
  static Insertable<CostLog> custom({
    Expression<int>? id,
    Expression<String>? endpoint,
    Expression<String>? modelTier,
    Expression<double>? cost,
    Expression<int>? latencyMs,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (endpoint != null) 'endpoint': endpoint,
      if (modelTier != null) 'model_tier': modelTier,
      if (cost != null) 'cost': cost,
      if (latencyMs != null) 'latency_ms': latencyMs,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CostLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? endpoint,
    Value<String>? modelTier,
    Value<double>? cost,
    Value<int>? latencyMs,
    Value<DateTime>? createdAt,
  }) {
    return CostLogsCompanion(
      id: id ?? this.id,
      endpoint: endpoint ?? this.endpoint,
      modelTier: modelTier ?? this.modelTier,
      cost: cost ?? this.cost,
      latencyMs: latencyMs ?? this.latencyMs,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (endpoint.present) {
      map['endpoint'] = Variable<String>(endpoint.value);
    }
    if (modelTier.present) {
      map['model_tier'] = Variable<String>(modelTier.value);
    }
    if (cost.present) {
      map['cost'] = Variable<double>(cost.value);
    }
    if (latencyMs.present) {
      map['latency_ms'] = Variable<int>(latencyMs.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CostLogsCompanion(')
          ..write('id: $id, ')
          ..write('endpoint: $endpoint, ')
          ..write('modelTier: $modelTier, ')
          ..write('cost: $cost, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ConsentRecordsTable extends ConsentRecords
    with TableInfo<$ConsentRecordsTable, ConsentRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsentRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grantedMeta = const VerificationMeta(
    'granted',
  );
  @override
  late final GeneratedColumn<bool> granted = GeneratedColumn<bool>(
    'granted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("granted" IN (0, 1))',
    ),
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, userId, granted, scope, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consent_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConsentRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('granted')) {
      context.handle(
        _grantedMeta,
        granted.isAcceptableOrUnknown(data['granted']!, _grantedMeta),
      );
    } else if (isInserting) {
      context.missing(_grantedMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConsentRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsentRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      granted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}granted'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ConsentRecordsTable createAlias(String alias) {
    return $ConsentRecordsTable(attachedDatabase, alias);
  }
}

class ConsentRecord extends DataClass implements Insertable<ConsentRecord> {
  final int id;
  final String userId;
  final bool granted;
  final String scope;
  final DateTime updatedAt;
  const ConsentRecord({
    required this.id,
    required this.userId,
    required this.granted,
    required this.scope,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<String>(userId);
    map['granted'] = Variable<bool>(granted);
    map['scope'] = Variable<String>(scope);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConsentRecordsCompanion toCompanion(bool nullToAbsent) {
    return ConsentRecordsCompanion(
      id: Value(id),
      userId: Value(userId),
      granted: Value(granted),
      scope: Value(scope),
      updatedAt: Value(updatedAt),
    );
  }

  factory ConsentRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsentRecord(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      granted: serializer.fromJson<bool>(json['granted']),
      scope: serializer.fromJson<String>(json['scope']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<String>(userId),
      'granted': serializer.toJson<bool>(granted),
      'scope': serializer.toJson<String>(scope),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ConsentRecord copyWith({
    int? id,
    String? userId,
    bool? granted,
    String? scope,
    DateTime? updatedAt,
  }) => ConsentRecord(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    granted: granted ?? this.granted,
    scope: scope ?? this.scope,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ConsentRecord copyWithCompanion(ConsentRecordsCompanion data) {
    return ConsentRecord(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      granted: data.granted.present ? data.granted.value : this.granted,
      scope: data.scope.present ? data.scope.value : this.scope,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsentRecord(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('granted: $granted, ')
          ..write('scope: $scope, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userId, granted, scope, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsentRecord &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.granted == this.granted &&
          other.scope == this.scope &&
          other.updatedAt == this.updatedAt);
}

class ConsentRecordsCompanion extends UpdateCompanion<ConsentRecord> {
  final Value<int> id;
  final Value<String> userId;
  final Value<bool> granted;
  final Value<String> scope;
  final Value<DateTime> updatedAt;
  const ConsentRecordsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.granted = const Value.absent(),
    this.scope = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ConsentRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    required bool granted,
    required String scope,
    this.updatedAt = const Value.absent(),
  }) : userId = Value(userId),
       granted = Value(granted),
       scope = Value(scope);
  static Insertable<ConsentRecord> custom({
    Expression<int>? id,
    Expression<String>? userId,
    Expression<bool>? granted,
    Expression<String>? scope,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (granted != null) 'granted': granted,
      if (scope != null) 'scope': scope,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ConsentRecordsCompanion copyWith({
    Value<int>? id,
    Value<String>? userId,
    Value<bool>? granted,
    Value<String>? scope,
    Value<DateTime>? updatedAt,
  }) {
    return ConsentRecordsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      granted: granted ?? this.granted,
      scope: scope ?? this.scope,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (granted.present) {
      map['granted'] = Variable<bool>(granted.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsentRecordsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('granted: $granted, ')
          ..write('scope: $scope, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $RoutingDecisionLogsTable extends RoutingDecisionLogs
    with TableInfo<$RoutingDecisionLogsTable, RoutingDecisionLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoutingDecisionLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _captureIdMeta = const VerificationMeta(
    'captureId',
  );
  @override
  late final GeneratedColumn<int> captureId = GeneratedColumn<int>(
    'capture_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES captures (id)',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _strategyMeta = const VerificationMeta(
    'strategy',
  );
  @override
  late final GeneratedColumn<String> strategy = GeneratedColumn<String>(
    'strategy',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _topConfidenceMeta = const VerificationMeta(
    'topConfidence',
  );
  @override
  late final GeneratedColumn<double> topConfidence = GeneratedColumn<double>(
    'top_confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thresholdMeta = const VerificationMeta(
    'threshold',
  );
  @override
  late final GeneratedColumn<double> threshold = GeneratedColumn<double>(
    'threshold',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selectedDomainsJsonMeta =
      const VerificationMeta('selectedDomainsJson');
  @override
  late final GeneratedColumn<String> selectedDomainsJson =
      GeneratedColumn<String>(
        'selected_domains_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _overriddenMeta = const VerificationMeta(
    'overridden',
  );
  @override
  late final GeneratedColumn<bool> overridden = GeneratedColumn<bool>(
    'overridden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("overridden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _latencyMsMeta = const VerificationMeta(
    'latencyMs',
  );
  @override
  late final GeneratedColumn<double> latencyMs = GeneratedColumn<double>(
    'latency_ms',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _costUsdMeta = const VerificationMeta(
    'costUsd',
  );
  @override
  late final GeneratedColumn<double> costUsd = GeneratedColumn<double>(
    'cost_usd',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    captureId,
    userId,
    strategy,
    topConfidence,
    threshold,
    action,
    selectedDomainsJson,
    overridden,
    latencyMs,
    costUsd,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'routing_decision_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RoutingDecisionLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('capture_id')) {
      context.handle(
        _captureIdMeta,
        captureId.isAcceptableOrUnknown(data['capture_id']!, _captureIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('strategy')) {
      context.handle(
        _strategyMeta,
        strategy.isAcceptableOrUnknown(data['strategy']!, _strategyMeta),
      );
    }
    if (data.containsKey('top_confidence')) {
      context.handle(
        _topConfidenceMeta,
        topConfidence.isAcceptableOrUnknown(
          data['top_confidence']!,
          _topConfidenceMeta,
        ),
      );
    }
    if (data.containsKey('threshold')) {
      context.handle(
        _thresholdMeta,
        threshold.isAcceptableOrUnknown(data['threshold']!, _thresholdMeta),
      );
    } else if (isInserting) {
      context.missing(_thresholdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('selected_domains_json')) {
      context.handle(
        _selectedDomainsJsonMeta,
        selectedDomainsJson.isAcceptableOrUnknown(
          data['selected_domains_json']!,
          _selectedDomainsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_selectedDomainsJsonMeta);
    }
    if (data.containsKey('overridden')) {
      context.handle(
        _overriddenMeta,
        overridden.isAcceptableOrUnknown(data['overridden']!, _overriddenMeta),
      );
    }
    if (data.containsKey('latency_ms')) {
      context.handle(
        _latencyMsMeta,
        latencyMs.isAcceptableOrUnknown(data['latency_ms']!, _latencyMsMeta),
      );
    }
    if (data.containsKey('cost_usd')) {
      context.handle(
        _costUsdMeta,
        costUsd.isAcceptableOrUnknown(data['cost_usd']!, _costUsdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoutingDecisionLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoutingDecisionLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      captureId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capture_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      strategy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strategy'],
      ),
      topConfidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top_confidence'],
      ),
      threshold: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}threshold'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      selectedDomainsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selected_domains_json'],
      )!,
      overridden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}overridden'],
      )!,
      latencyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latency_ms'],
      ),
      costUsd: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}cost_usd'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $RoutingDecisionLogsTable createAlias(String alias) {
    return $RoutingDecisionLogsTable(attachedDatabase, alias);
  }
}

class RoutingDecisionLog extends DataClass
    implements Insertable<RoutingDecisionLog> {
  final int id;
  final int? captureId;
  final String userId;
  final String? strategy;
  final double? topConfidence;
  final double threshold;
  final String action;
  final String selectedDomainsJson;
  final bool overridden;
  final double? latencyMs;
  final double? costUsd;
  final DateTime createdAt;
  const RoutingDecisionLog({
    required this.id,
    this.captureId,
    required this.userId,
    this.strategy,
    this.topConfidence,
    required this.threshold,
    required this.action,
    required this.selectedDomainsJson,
    required this.overridden,
    this.latencyMs,
    this.costUsd,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || captureId != null) {
      map['capture_id'] = Variable<int>(captureId);
    }
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || strategy != null) {
      map['strategy'] = Variable<String>(strategy);
    }
    if (!nullToAbsent || topConfidence != null) {
      map['top_confidence'] = Variable<double>(topConfidence);
    }
    map['threshold'] = Variable<double>(threshold);
    map['action'] = Variable<String>(action);
    map['selected_domains_json'] = Variable<String>(selectedDomainsJson);
    map['overridden'] = Variable<bool>(overridden);
    if (!nullToAbsent || latencyMs != null) {
      map['latency_ms'] = Variable<double>(latencyMs);
    }
    if (!nullToAbsent || costUsd != null) {
      map['cost_usd'] = Variable<double>(costUsd);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RoutingDecisionLogsCompanion toCompanion(bool nullToAbsent) {
    return RoutingDecisionLogsCompanion(
      id: Value(id),
      captureId: captureId == null && nullToAbsent
          ? const Value.absent()
          : Value(captureId),
      userId: Value(userId),
      strategy: strategy == null && nullToAbsent
          ? const Value.absent()
          : Value(strategy),
      topConfidence: topConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(topConfidence),
      threshold: Value(threshold),
      action: Value(action),
      selectedDomainsJson: Value(selectedDomainsJson),
      overridden: Value(overridden),
      latencyMs: latencyMs == null && nullToAbsent
          ? const Value.absent()
          : Value(latencyMs),
      costUsd: costUsd == null && nullToAbsent
          ? const Value.absent()
          : Value(costUsd),
      createdAt: Value(createdAt),
    );
  }

  factory RoutingDecisionLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoutingDecisionLog(
      id: serializer.fromJson<int>(json['id']),
      captureId: serializer.fromJson<int?>(json['captureId']),
      userId: serializer.fromJson<String>(json['userId']),
      strategy: serializer.fromJson<String?>(json['strategy']),
      topConfidence: serializer.fromJson<double?>(json['topConfidence']),
      threshold: serializer.fromJson<double>(json['threshold']),
      action: serializer.fromJson<String>(json['action']),
      selectedDomainsJson: serializer.fromJson<String>(
        json['selectedDomainsJson'],
      ),
      overridden: serializer.fromJson<bool>(json['overridden']),
      latencyMs: serializer.fromJson<double?>(json['latencyMs']),
      costUsd: serializer.fromJson<double?>(json['costUsd']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'captureId': serializer.toJson<int?>(captureId),
      'userId': serializer.toJson<String>(userId),
      'strategy': serializer.toJson<String?>(strategy),
      'topConfidence': serializer.toJson<double?>(topConfidence),
      'threshold': serializer.toJson<double>(threshold),
      'action': serializer.toJson<String>(action),
      'selectedDomainsJson': serializer.toJson<String>(selectedDomainsJson),
      'overridden': serializer.toJson<bool>(overridden),
      'latencyMs': serializer.toJson<double?>(latencyMs),
      'costUsd': serializer.toJson<double?>(costUsd),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  RoutingDecisionLog copyWith({
    int? id,
    Value<int?> captureId = const Value.absent(),
    String? userId,
    Value<String?> strategy = const Value.absent(),
    Value<double?> topConfidence = const Value.absent(),
    double? threshold,
    String? action,
    String? selectedDomainsJson,
    bool? overridden,
    Value<double?> latencyMs = const Value.absent(),
    Value<double?> costUsd = const Value.absent(),
    DateTime? createdAt,
  }) => RoutingDecisionLog(
    id: id ?? this.id,
    captureId: captureId.present ? captureId.value : this.captureId,
    userId: userId ?? this.userId,
    strategy: strategy.present ? strategy.value : this.strategy,
    topConfidence: topConfidence.present
        ? topConfidence.value
        : this.topConfidence,
    threshold: threshold ?? this.threshold,
    action: action ?? this.action,
    selectedDomainsJson: selectedDomainsJson ?? this.selectedDomainsJson,
    overridden: overridden ?? this.overridden,
    latencyMs: latencyMs.present ? latencyMs.value : this.latencyMs,
    costUsd: costUsd.present ? costUsd.value : this.costUsd,
    createdAt: createdAt ?? this.createdAt,
  );
  RoutingDecisionLog copyWithCompanion(RoutingDecisionLogsCompanion data) {
    return RoutingDecisionLog(
      id: data.id.present ? data.id.value : this.id,
      captureId: data.captureId.present ? data.captureId.value : this.captureId,
      userId: data.userId.present ? data.userId.value : this.userId,
      strategy: data.strategy.present ? data.strategy.value : this.strategy,
      topConfidence: data.topConfidence.present
          ? data.topConfidence.value
          : this.topConfidence,
      threshold: data.threshold.present ? data.threshold.value : this.threshold,
      action: data.action.present ? data.action.value : this.action,
      selectedDomainsJson: data.selectedDomainsJson.present
          ? data.selectedDomainsJson.value
          : this.selectedDomainsJson,
      overridden: data.overridden.present
          ? data.overridden.value
          : this.overridden,
      latencyMs: data.latencyMs.present ? data.latencyMs.value : this.latencyMs,
      costUsd: data.costUsd.present ? data.costUsd.value : this.costUsd,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoutingDecisionLog(')
          ..write('id: $id, ')
          ..write('captureId: $captureId, ')
          ..write('userId: $userId, ')
          ..write('strategy: $strategy, ')
          ..write('topConfidence: $topConfidence, ')
          ..write('threshold: $threshold, ')
          ..write('action: $action, ')
          ..write('selectedDomainsJson: $selectedDomainsJson, ')
          ..write('overridden: $overridden, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('costUsd: $costUsd, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    captureId,
    userId,
    strategy,
    topConfidence,
    threshold,
    action,
    selectedDomainsJson,
    overridden,
    latencyMs,
    costUsd,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoutingDecisionLog &&
          other.id == this.id &&
          other.captureId == this.captureId &&
          other.userId == this.userId &&
          other.strategy == this.strategy &&
          other.topConfidence == this.topConfidence &&
          other.threshold == this.threshold &&
          other.action == this.action &&
          other.selectedDomainsJson == this.selectedDomainsJson &&
          other.overridden == this.overridden &&
          other.latencyMs == this.latencyMs &&
          other.costUsd == this.costUsd &&
          other.createdAt == this.createdAt);
}

class RoutingDecisionLogsCompanion extends UpdateCompanion<RoutingDecisionLog> {
  final Value<int> id;
  final Value<int?> captureId;
  final Value<String> userId;
  final Value<String?> strategy;
  final Value<double?> topConfidence;
  final Value<double> threshold;
  final Value<String> action;
  final Value<String> selectedDomainsJson;
  final Value<bool> overridden;
  final Value<double?> latencyMs;
  final Value<double?> costUsd;
  final Value<DateTime> createdAt;
  const RoutingDecisionLogsCompanion({
    this.id = const Value.absent(),
    this.captureId = const Value.absent(),
    this.userId = const Value.absent(),
    this.strategy = const Value.absent(),
    this.topConfidence = const Value.absent(),
    this.threshold = const Value.absent(),
    this.action = const Value.absent(),
    this.selectedDomainsJson = const Value.absent(),
    this.overridden = const Value.absent(),
    this.latencyMs = const Value.absent(),
    this.costUsd = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RoutingDecisionLogsCompanion.insert({
    this.id = const Value.absent(),
    this.captureId = const Value.absent(),
    required String userId,
    this.strategy = const Value.absent(),
    this.topConfidence = const Value.absent(),
    required double threshold,
    required String action,
    required String selectedDomainsJson,
    this.overridden = const Value.absent(),
    this.latencyMs = const Value.absent(),
    this.costUsd = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : userId = Value(userId),
       threshold = Value(threshold),
       action = Value(action),
       selectedDomainsJson = Value(selectedDomainsJson);
  static Insertable<RoutingDecisionLog> custom({
    Expression<int>? id,
    Expression<int>? captureId,
    Expression<String>? userId,
    Expression<String>? strategy,
    Expression<double>? topConfidence,
    Expression<double>? threshold,
    Expression<String>? action,
    Expression<String>? selectedDomainsJson,
    Expression<bool>? overridden,
    Expression<double>? latencyMs,
    Expression<double>? costUsd,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (captureId != null) 'capture_id': captureId,
      if (userId != null) 'user_id': userId,
      if (strategy != null) 'strategy': strategy,
      if (topConfidence != null) 'top_confidence': topConfidence,
      if (threshold != null) 'threshold': threshold,
      if (action != null) 'action': action,
      if (selectedDomainsJson != null)
        'selected_domains_json': selectedDomainsJson,
      if (overridden != null) 'overridden': overridden,
      if (latencyMs != null) 'latency_ms': latencyMs,
      if (costUsd != null) 'cost_usd': costUsd,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RoutingDecisionLogsCompanion copyWith({
    Value<int>? id,
    Value<int?>? captureId,
    Value<String>? userId,
    Value<String?>? strategy,
    Value<double?>? topConfidence,
    Value<double>? threshold,
    Value<String>? action,
    Value<String>? selectedDomainsJson,
    Value<bool>? overridden,
    Value<double?>? latencyMs,
    Value<double?>? costUsd,
    Value<DateTime>? createdAt,
  }) {
    return RoutingDecisionLogsCompanion(
      id: id ?? this.id,
      captureId: captureId ?? this.captureId,
      userId: userId ?? this.userId,
      strategy: strategy ?? this.strategy,
      topConfidence: topConfidence ?? this.topConfidence,
      threshold: threshold ?? this.threshold,
      action: action ?? this.action,
      selectedDomainsJson: selectedDomainsJson ?? this.selectedDomainsJson,
      overridden: overridden ?? this.overridden,
      latencyMs: latencyMs ?? this.latencyMs,
      costUsd: costUsd ?? this.costUsd,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (captureId.present) {
      map['capture_id'] = Variable<int>(captureId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (strategy.present) {
      map['strategy'] = Variable<String>(strategy.value);
    }
    if (topConfidence.present) {
      map['top_confidence'] = Variable<double>(topConfidence.value);
    }
    if (threshold.present) {
      map['threshold'] = Variable<double>(threshold.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (selectedDomainsJson.present) {
      map['selected_domains_json'] = Variable<String>(
        selectedDomainsJson.value,
      );
    }
    if (overridden.present) {
      map['overridden'] = Variable<bool>(overridden.value);
    }
    if (latencyMs.present) {
      map['latency_ms'] = Variable<double>(latencyMs.value);
    }
    if (costUsd.present) {
      map['cost_usd'] = Variable<double>(costUsd.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoutingDecisionLogsCompanion(')
          ..write('id: $id, ')
          ..write('captureId: $captureId, ')
          ..write('userId: $userId, ')
          ..write('strategy: $strategy, ')
          ..write('topConfidence: $topConfidence, ')
          ..write('threshold: $threshold, ')
          ..write('action: $action, ')
          ..write('selectedDomainsJson: $selectedDomainsJson, ')
          ..write('overridden: $overridden, ')
          ..write('latencyMs: $latencyMs, ')
          ..write('costUsd: $costUsd, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UserProfilesTable userProfiles = $UserProfilesTable(this);
  late final $CapturesTable captures = $CapturesTable(this);
  late final $RecognitionResultsTable recognitionResults =
      $RecognitionResultsTable(this);
  late final $ConversationMessagesTable conversationMessages =
      $ConversationMessagesTable(this);
  late final $ApiCachesTable apiCaches = $ApiCachesTable(this);
  late final $CostLogsTable costLogs = $CostLogsTable(this);
  late final $ConsentRecordsTable consentRecords = $ConsentRecordsTable(this);
  late final $RoutingDecisionLogsTable routingDecisionLogs =
      $RoutingDecisionLogsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    userProfiles,
    captures,
    recognitionResults,
    conversationMessages,
    apiCaches,
    costLogs,
    consentRecords,
    routingDecisionLogs,
  ];
}

typedef $$UserProfilesTableCreateCompanionBuilder =
    UserProfilesCompanion Function({
      required String id,
      required String email,
      Value<String?> displayName,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });
typedef $$UserProfilesTableUpdateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<String> id,
      Value<String> email,
      Value<String?> displayName,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$UserProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$UserProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserProfilesTable,
          UserProfile,
          $$UserProfilesTableFilterComposer,
          $$UserProfilesTableOrderingComposer,
          $$UserProfilesTableAnnotationComposer,
          $$UserProfilesTableCreateCompanionBuilder,
          $$UserProfilesTableUpdateCompanionBuilder,
          (
            UserProfile,
            BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
          ),
          UserProfile,
          PrefetchHooks Function()
        > {
  $$UserProfilesTableTableManager(_$AppDatabase db, $UserProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserProfilesCompanion(
                id: id,
                email: email,
                displayName: displayName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String email,
                Value<String?> displayName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserProfilesCompanion.insert(
                id: id,
                email: email,
                displayName: displayName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserProfilesTable, UserProfile>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $UserProfilesTable,
                    UserProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserProfilesTable,
      UserProfile,
      $$UserProfilesTableFilterComposer,
      $$UserProfilesTableOrderingComposer,
      $$UserProfilesTableAnnotationComposer,
      $$UserProfilesTableCreateCompanionBuilder,
      $$UserProfilesTableUpdateCompanionBuilder,
      (
        UserProfile,
        BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
      ),
      UserProfile,
      PrefetchHooks Function()
    >;
typedef $$CapturesTableCreateCompanionBuilder = CapturesCompanion Function({
  Value<int> id,
  required String userId,
  required String imagePath,
  Value<int> width,
  Value<int> height,
  Value<double?> qualityScore,
  Value<DateTime> createdAt,
});
typedef $$CapturesTableUpdateCompanionBuilder = CapturesCompanion Function({
  Value<int> id,
  Value<String> userId,
  Value<String> imagePath,
  Value<int> width,
  Value<int> height,
  Value<double?> qualityScore,
  Value<DateTime> createdAt,
});

final class $$CapturesTableReferences
    extends BaseReferences<_$AppDatabase, $CapturesTable, Capture> {
  $$CapturesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RecognitionResultsTable, List<RecognitionResult>>
  _recognitionResultsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.recognitionResults,
        aliasName: 'captures__id__recognition_results__capture_id',
      );

  $$RecognitionResultsTableProcessedTableManager get recognitionResultsRefs {
    final manager = $$RecognitionResultsTableTableManager(
      $_db,
      $_db.recognitionResults,
    ).filter((f) => f.captureId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _recognitionResultsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ConversationMessagesTable,
    List<ConversationMessage>
  >
  _conversationMessagesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.conversationMessages,
        aliasName: 'captures__id__conversation_messages__capture_id',
      );

  $$ConversationMessagesTableProcessedTableManager
  get conversationMessagesRefs {
    final manager = $$ConversationMessagesTableTableManager(
      $_db,
      $_db.conversationMessages,
    ).filter((f) => f.captureId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _conversationMessagesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $RoutingDecisionLogsTable,
    List<RoutingDecisionLog>
  >
  _routingDecisionLogsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.routingDecisionLogs,
        aliasName: 'captures__id__routing_decision_logs__capture_id',
      );

  $$RoutingDecisionLogsTableProcessedTableManager get routingDecisionLogsRefs {
    final manager = $$RoutingDecisionLogsTableTableManager(
      $_db,
      $_db.routingDecisionLogs,
    ).filter((f) => f.captureId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _routingDecisionLogsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CapturesTableFilterComposer
    extends Composer<_$AppDatabase, $CapturesTable> {
  $$CapturesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get qualityScore => $composableBuilder(
    column: $table.qualityScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> recognitionResultsRefs(
    Expression<bool> Function($$RecognitionResultsTableFilterComposer f) f,
  ) {
    final $$RecognitionResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recognitionResults,
      getReferencedColumn: (t) => t.captureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecognitionResultsTableFilterComposer(
            $db: $db,
            $table: $db.recognitionResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> conversationMessagesRefs(
    Expression<bool> Function($$ConversationMessagesTableFilterComposer f) f,
  ) {
    final $$ConversationMessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conversationMessages,
      getReferencedColumn: (t) => t.captureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationMessagesTableFilterComposer(
            $db: $db,
            $table: $db.conversationMessages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> routingDecisionLogsRefs(
    Expression<bool> Function($$RoutingDecisionLogsTableFilterComposer f) f,
  ) {
    final $$RoutingDecisionLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.routingDecisionLogs,
      getReferencedColumn: (t) => t.captureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RoutingDecisionLogsTableFilterComposer(
            $db: $db,
            $table: $db.routingDecisionLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CapturesTableOrderingComposer
    extends Composer<_$AppDatabase, $CapturesTable> {
  $$CapturesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get qualityScore => $composableBuilder(
    column: $table.qualityScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CapturesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CapturesTable> {
  $$CapturesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<double> get qualityScore => $composableBuilder(
    column: $table.qualityScore,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> recognitionResultsRefs<T extends Object>(
    Expression<T> Function($$RecognitionResultsTableAnnotationComposer a) f,
  ) {
    final $$RecognitionResultsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.recognitionResults,
          getReferencedColumn: (t) => t.captureId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$RecognitionResultsTableAnnotationComposer(
                $db: $db,
                $table: $db.recognitionResults,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> conversationMessagesRefs<T extends Object>(
    Expression<T> Function($$ConversationMessagesTableAnnotationComposer a) f,
  ) {
    final $$ConversationMessagesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.conversationMessages,
          getReferencedColumn: (t) => t.captureId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConversationMessagesTableAnnotationComposer(
                $db: $db,
                $table: $db.conversationMessages,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> routingDecisionLogsRefs<T extends Object>(
    Expression<T> Function($$RoutingDecisionLogsTableAnnotationComposer a) f,
  ) {
    final $$RoutingDecisionLogsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.routingDecisionLogs,
          getReferencedColumn: (t) => t.captureId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$RoutingDecisionLogsTableAnnotationComposer(
                $db: $db,
                $table: $db.routingDecisionLogs,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$CapturesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CapturesTable,
          Capture,
          $$CapturesTableFilterComposer,
          $$CapturesTableOrderingComposer,
          $$CapturesTableAnnotationComposer,
          $$CapturesTableCreateCompanionBuilder,
          $$CapturesTableUpdateCompanionBuilder,
          (Capture, $$CapturesTableReferences),
          Capture,
          PrefetchHooks Function({
            bool recognitionResultsRefs,
            bool conversationMessagesRefs,
            bool routingDecisionLogsRefs,
          })
        > {
  $$CapturesTableTableManager(_$AppDatabase db, $CapturesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CapturesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CapturesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CapturesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> imagePath = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<double?> qualityScore = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CapturesCompanion(
                id: id,
                userId: userId,
                imagePath: imagePath,
                width: width,
                height: height,
                qualityScore: qualityScore,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String userId,
                required String imagePath,
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<double?> qualityScore = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CapturesCompanion.insert(
                id: id,
                userId: userId,
                imagePath: imagePath,
                width: width,
                height: height,
                qualityScore: qualityScore,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CapturesTable, Capture>(table),
                  $$CapturesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                recognitionResultsRefs = false,
                conversationMessagesRefs = false,
                routingDecisionLogsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (recognitionResultsRefs) db.recognitionResults,
                    if (conversationMessagesRefs) db.conversationMessages,
                    if (routingDecisionLogsRefs) db.routingDecisionLogs,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (recognitionResultsRefs)
                        await $_getPrefetchedDataByColumns<
                          Capture,
                          $CapturesTable,
                          RecognitionResult,
                          $RecognitionResultsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CapturesTableReferences
                              ._recognitionResultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CapturesTableReferences(
                                db,
                                table,
                                p0,
                              ).recognitionResultsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'capture_id',
                          typedResults: items,
                        ),
                      if (conversationMessagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Capture,
                          $CapturesTable,
                          ConversationMessage,
                          $ConversationMessagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CapturesTableReferences
                              ._conversationMessagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CapturesTableReferences(
                                db,
                                table,
                                p0,
                              ).conversationMessagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'capture_id',
                          typedResults: items,
                        ),
                      if (routingDecisionLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Capture,
                          $CapturesTable,
                          RoutingDecisionLog,
                          $RoutingDecisionLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CapturesTableReferences
                              ._routingDecisionLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CapturesTableReferences(
                                db,
                                table,
                                p0,
                              ).routingDecisionLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'capture_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CapturesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CapturesTable,
      Capture,
      $$CapturesTableFilterComposer,
      $$CapturesTableOrderingComposer,
      $$CapturesTableAnnotationComposer,
      $$CapturesTableCreateCompanionBuilder,
      $$CapturesTableUpdateCompanionBuilder,
      (Capture, $$CapturesTableReferences),
      Capture,
      PrefetchHooks Function({
        bool recognitionResultsRefs,
        bool conversationMessagesRefs,
        bool routingDecisionLogsRefs,
      })
    >;
typedef $$RecognitionResultsTableCreateCompanionBuilder =
    RecognitionResultsCompanion Function({
      Value<int> id,
      required int captureId,
      required String domain,
      required double confidence,
      Value<String?> entity,
      Value<String?> label,
      required String payloadJson,
      Value<String?> dataSource,
      Value<bool> unresolved,
      Value<DateTime> createdAt,
    });
typedef $$RecognitionResultsTableUpdateCompanionBuilder =
    RecognitionResultsCompanion Function({
      Value<int> id,
      Value<int> captureId,
      Value<String> domain,
      Value<double> confidence,
      Value<String?> entity,
      Value<String?> label,
      Value<String> payloadJson,
      Value<String?> dataSource,
      Value<bool> unresolved,
      Value<DateTime> createdAt,
    });

final class $$RecognitionResultsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $RecognitionResultsTable,
          RecognitionResult
        > {
  $$RecognitionResultsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CapturesTable _captureIdTable(_$AppDatabase db) =>
      db.captures.createAlias('recognition_results__capture_id__captures__id');

  $$CapturesTableProcessedTableManager get captureId {
    final $_column = $_itemColumn<int>('capture_id')!;

    final manager = $$CapturesTableTableManager(
      $_db,
      $_db.captures,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_captureIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RecognitionResultsTableFilterComposer
    extends Composer<_$AppDatabase, $RecognitionResultsTable> {
  $$RecognitionResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get domain => $composableBuilder(
    column: $table.domain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dataSource => $composableBuilder(
    column: $table.dataSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unresolved => $composableBuilder(
    column: $table.unresolved,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CapturesTableFilterComposer get captureId {
    final $$CapturesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableFilterComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecognitionResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecognitionResultsTable> {
  $$RecognitionResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get domain => $composableBuilder(
    column: $table.domain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dataSource => $composableBuilder(
    column: $table.dataSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unresolved => $composableBuilder(
    column: $table.unresolved,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CapturesTableOrderingComposer get captureId {
    final $$CapturesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableOrderingComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecognitionResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecognitionResultsTable> {
  $$RecognitionResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get domain =>
      $composableBuilder(column: $table.domain, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dataSource => $composableBuilder(
    column: $table.dataSource,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get unresolved => $composableBuilder(
    column: $table.unresolved,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CapturesTableAnnotationComposer get captureId {
    final $$CapturesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableAnnotationComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecognitionResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecognitionResultsTable,
          RecognitionResult,
          $$RecognitionResultsTableFilterComposer,
          $$RecognitionResultsTableOrderingComposer,
          $$RecognitionResultsTableAnnotationComposer,
          $$RecognitionResultsTableCreateCompanionBuilder,
          $$RecognitionResultsTableUpdateCompanionBuilder,
          (RecognitionResult, $$RecognitionResultsTableReferences),
          RecognitionResult,
          PrefetchHooks Function({bool captureId})
        > {
  $$RecognitionResultsTableTableManager(
    _$AppDatabase db,
    $RecognitionResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecognitionResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecognitionResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecognitionResultsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> captureId = const Value.absent(),
                Value<String> domain = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String?> entity = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String?> dataSource = const Value.absent(),
                Value<bool> unresolved = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => RecognitionResultsCompanion(
                id: id,
                captureId: captureId,
                domain: domain,
                confidence: confidence,
                entity: entity,
                label: label,
                payloadJson: payloadJson,
                dataSource: dataSource,
                unresolved: unresolved,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int captureId,
                required String domain,
                required double confidence,
                Value<String?> entity = const Value.absent(),
                Value<String?> label = const Value.absent(),
                required String payloadJson,
                Value<String?> dataSource = const Value.absent(),
                Value<bool> unresolved = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => RecognitionResultsCompanion.insert(
                id: id,
                captureId: captureId,
                domain: domain,
                confidence: confidence,
                entity: entity,
                label: label,
                payloadJson: payloadJson,
                dataSource: dataSource,
                unresolved: unresolved,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecognitionResultsTable, RecognitionResult>(
                    table,
                  ),
                  $$RecognitionResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({captureId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (captureId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.captureId,
                        referencedTable: $$RecognitionResultsTableReferences
                            ._captureIdTable(db),
                        referencedColumn: $$RecognitionResultsTableReferences
                            ._captureIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RecognitionResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecognitionResultsTable,
      RecognitionResult,
      $$RecognitionResultsTableFilterComposer,
      $$RecognitionResultsTableOrderingComposer,
      $$RecognitionResultsTableAnnotationComposer,
      $$RecognitionResultsTableCreateCompanionBuilder,
      $$RecognitionResultsTableUpdateCompanionBuilder,
      (RecognitionResult, $$RecognitionResultsTableReferences),
      RecognitionResult,
      PrefetchHooks Function({bool captureId})
    >;
typedef $$ConversationMessagesTableCreateCompanionBuilder =
    ConversationMessagesCompanion Function({
      Value<int> id,
      required int captureId,
      required String role,
      required String message,
      Value<double?> confidence,
      Value<DateTime> createdAt,
    });
typedef $$ConversationMessagesTableUpdateCompanionBuilder =
    ConversationMessagesCompanion Function({
      Value<int> id,
      Value<int> captureId,
      Value<String> role,
      Value<String> message,
      Value<double?> confidence,
      Value<DateTime> createdAt,
    });

final class $$ConversationMessagesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ConversationMessagesTable,
          ConversationMessage
        > {
  $$ConversationMessagesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CapturesTable _captureIdTable(_$AppDatabase db) => db.captures
      .createAlias('conversation_messages__capture_id__captures__id');

  $$CapturesTableProcessedTableManager get captureId {
    final $_column = $_itemColumn<int>('capture_id')!;

    final manager = $$CapturesTableTableManager(
      $_db,
      $_db.captures,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_captureIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ConversationMessagesTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationMessagesTable> {
  $$ConversationMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CapturesTableFilterComposer get captureId {
    final $$CapturesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableFilterComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationMessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationMessagesTable> {
  $$ConversationMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CapturesTableOrderingComposer get captureId {
    final $$CapturesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableOrderingComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationMessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationMessagesTable> {
  $$ConversationMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CapturesTableAnnotationComposer get captureId {
    final $$CapturesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableAnnotationComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationMessagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversationMessagesTable,
          ConversationMessage,
          $$ConversationMessagesTableFilterComposer,
          $$ConversationMessagesTableOrderingComposer,
          $$ConversationMessagesTableAnnotationComposer,
          $$ConversationMessagesTableCreateCompanionBuilder,
          $$ConversationMessagesTableUpdateCompanionBuilder,
          (ConversationMessage, $$ConversationMessagesTableReferences),
          ConversationMessage,
          PrefetchHooks Function({bool captureId})
        > {
  $$ConversationMessagesTableTableManager(
    _$AppDatabase db,
    $ConversationMessagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationMessagesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ConversationMessagesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> captureId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ConversationMessagesCompanion(
                id: id,
                captureId: captureId,
                role: role,
                message: message,
                confidence: confidence,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int captureId,
                required String role,
                required String message,
                Value<double?> confidence = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ConversationMessagesCompanion.insert(
                id: id,
                captureId: captureId,
                role: role,
                message: message,
                confidence: confidence,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConversationMessagesTable, ConversationMessage>(
                    table,
                  ),
                  $$ConversationMessagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({captureId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (captureId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.captureId,
                        referencedTable: $$ConversationMessagesTableReferences
                            ._captureIdTable(db),
                        referencedColumn: $$ConversationMessagesTableReferences
                            ._captureIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ConversationMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversationMessagesTable,
      ConversationMessage,
      $$ConversationMessagesTableFilterComposer,
      $$ConversationMessagesTableOrderingComposer,
      $$ConversationMessagesTableAnnotationComposer,
      $$ConversationMessagesTableCreateCompanionBuilder,
      $$ConversationMessagesTableUpdateCompanionBuilder,
      (ConversationMessage, $$ConversationMessagesTableReferences),
      ConversationMessage,
      PrefetchHooks Function({bool captureId})
    >;
typedef $$ApiCachesTableCreateCompanionBuilder = ApiCachesCompanion Function({
  required String cacheKey,
  required String provider,
  required String responseJson,
  required DateTime expiresAt,
  Value<int> rowid,
});
typedef $$ApiCachesTableUpdateCompanionBuilder = ApiCachesCompanion Function({
  Value<String> cacheKey,
  Value<String> provider,
  Value<String> responseJson,
  Value<DateTime> expiresAt,
  Value<int> rowid,
});

class $$ApiCachesTableFilterComposer
    extends Composer<_$AppDatabase, $ApiCachesTable> {
  $$ApiCachesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get responseJson => $composableBuilder(
    column: $table.responseJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ApiCachesTableOrderingComposer
    extends Composer<_$AppDatabase, $ApiCachesTable> {
  $$ApiCachesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get responseJson => $composableBuilder(
    column: $table.responseJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ApiCachesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ApiCachesTable> {
  $$ApiCachesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get responseJson => $composableBuilder(
    column: $table.responseJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);
}

class $$ApiCachesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ApiCachesTable,
          ApiCache,
          $$ApiCachesTableFilterComposer,
          $$ApiCachesTableOrderingComposer,
          $$ApiCachesTableAnnotationComposer,
          $$ApiCachesTableCreateCompanionBuilder,
          $$ApiCachesTableUpdateCompanionBuilder,
          (ApiCache, BaseReferences<_$AppDatabase, $ApiCachesTable, ApiCache>),
          ApiCache,
          PrefetchHooks Function()
        > {
  $$ApiCachesTableTableManager(_$AppDatabase db, $ApiCachesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ApiCachesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ApiCachesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ApiCachesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cacheKey = const Value.absent(),
                Value<String> provider = const Value.absent(),
                Value<String> responseJson = const Value.absent(),
                Value<DateTime> expiresAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ApiCachesCompanion(
                cacheKey: cacheKey,
                provider: provider,
                responseJson: responseJson,
                expiresAt: expiresAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cacheKey,
                required String provider,
                required String responseJson,
                required DateTime expiresAt,
                Value<int> rowid = const Value.absent(),
              }) => ApiCachesCompanion.insert(
                cacheKey: cacheKey,
                provider: provider,
                responseJson: responseJson,
                expiresAt: expiresAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ApiCachesTable, ApiCache>(table),
                  BaseReferences<_$AppDatabase, $ApiCachesTable, ApiCache>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ApiCachesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ApiCachesTable,
      ApiCache,
      $$ApiCachesTableFilterComposer,
      $$ApiCachesTableOrderingComposer,
      $$ApiCachesTableAnnotationComposer,
      $$ApiCachesTableCreateCompanionBuilder,
      $$ApiCachesTableUpdateCompanionBuilder,
      (ApiCache, BaseReferences<_$AppDatabase, $ApiCachesTable, ApiCache>),
      ApiCache,
      PrefetchHooks Function()
    >;
typedef $$CostLogsTableCreateCompanionBuilder = CostLogsCompanion Function({
  Value<int> id,
  required String endpoint,
  required String modelTier,
  required double cost,
  required int latencyMs,
  Value<DateTime> createdAt,
});
typedef $$CostLogsTableUpdateCompanionBuilder = CostLogsCompanion Function({
  Value<int> id,
  Value<String> endpoint,
  Value<String> modelTier,
  Value<double> cost,
  Value<int> latencyMs,
  Value<DateTime> createdAt,
});

class $$CostLogsTableFilterComposer
    extends Composer<_$AppDatabase, $CostLogsTable> {
  $$CostLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelTier => $composableBuilder(
    column: $table.modelTier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get cost => $composableBuilder(
    column: $table.cost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CostLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $CostLogsTable> {
  $$CostLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelTier => $composableBuilder(
    column: $table.modelTier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get cost => $composableBuilder(
    column: $table.cost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CostLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CostLogsTable> {
  $$CostLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get endpoint =>
      $composableBuilder(column: $table.endpoint, builder: (column) => column);

  GeneratedColumn<String> get modelTier =>
      $composableBuilder(column: $table.modelTier, builder: (column) => column);

  GeneratedColumn<double> get cost =>
      $composableBuilder(column: $table.cost, builder: (column) => column);

  GeneratedColumn<int> get latencyMs =>
      $composableBuilder(column: $table.latencyMs, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CostLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CostLogsTable,
          CostLog,
          $$CostLogsTableFilterComposer,
          $$CostLogsTableOrderingComposer,
          $$CostLogsTableAnnotationComposer,
          $$CostLogsTableCreateCompanionBuilder,
          $$CostLogsTableUpdateCompanionBuilder,
          (CostLog, BaseReferences<_$AppDatabase, $CostLogsTable, CostLog>),
          CostLog,
          PrefetchHooks Function()
        > {
  $$CostLogsTableTableManager(_$AppDatabase db, $CostLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CostLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CostLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CostLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> endpoint = const Value.absent(),
                Value<String> modelTier = const Value.absent(),
                Value<double> cost = const Value.absent(),
                Value<int> latencyMs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CostLogsCompanion(
                id: id,
                endpoint: endpoint,
                modelTier: modelTier,
                cost: cost,
                latencyMs: latencyMs,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String endpoint,
                required String modelTier,
                required double cost,
                required int latencyMs,
                Value<DateTime> createdAt = const Value.absent(),
              }) => CostLogsCompanion.insert(
                id: id,
                endpoint: endpoint,
                modelTier: modelTier,
                cost: cost,
                latencyMs: latencyMs,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CostLogsTable, CostLog>(table),
                  BaseReferences<_$AppDatabase, $CostLogsTable, CostLog>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CostLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CostLogsTable,
      CostLog,
      $$CostLogsTableFilterComposer,
      $$CostLogsTableOrderingComposer,
      $$CostLogsTableAnnotationComposer,
      $$CostLogsTableCreateCompanionBuilder,
      $$CostLogsTableUpdateCompanionBuilder,
      (CostLog, BaseReferences<_$AppDatabase, $CostLogsTable, CostLog>),
      CostLog,
      PrefetchHooks Function()
    >;
typedef $$ConsentRecordsTableCreateCompanionBuilder =
    ConsentRecordsCompanion Function({
      Value<int> id,
      required String userId,
      required bool granted,
      required String scope,
      Value<DateTime> updatedAt,
    });
typedef $$ConsentRecordsTableUpdateCompanionBuilder =
    ConsentRecordsCompanion Function({
      Value<int> id,
      Value<String> userId,
      Value<bool> granted,
      Value<String> scope,
      Value<DateTime> updatedAt,
    });

class $$ConsentRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $ConsentRecordsTable> {
  $$ConsentRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get granted => $composableBuilder(
    column: $table.granted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConsentRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConsentRecordsTable> {
  $$ConsentRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get granted => $composableBuilder(
    column: $table.granted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConsentRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConsentRecordsTable> {
  $$ConsentRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<bool> get granted =>
      $composableBuilder(column: $table.granted, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ConsentRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConsentRecordsTable,
          ConsentRecord,
          $$ConsentRecordsTableFilterComposer,
          $$ConsentRecordsTableOrderingComposer,
          $$ConsentRecordsTableAnnotationComposer,
          $$ConsentRecordsTableCreateCompanionBuilder,
          $$ConsentRecordsTableUpdateCompanionBuilder,
          (
            ConsentRecord,
            BaseReferences<_$AppDatabase, $ConsentRecordsTable, ConsentRecord>,
          ),
          ConsentRecord,
          PrefetchHooks Function()
        > {
  $$ConsentRecordsTableTableManager(
    _$AppDatabase db,
    $ConsentRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsentRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsentRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConsentRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<bool> granted = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ConsentRecordsCompanion(
                id: id,
                userId: userId,
                granted: granted,
                scope: scope,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String userId,
                required bool granted,
                required String scope,
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ConsentRecordsCompanion.insert(
                id: id,
                userId: userId,
                granted: granted,
                scope: scope,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConsentRecordsTable, ConsentRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ConsentRecordsTable,
                    ConsentRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConsentRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConsentRecordsTable,
      ConsentRecord,
      $$ConsentRecordsTableFilterComposer,
      $$ConsentRecordsTableOrderingComposer,
      $$ConsentRecordsTableAnnotationComposer,
      $$ConsentRecordsTableCreateCompanionBuilder,
      $$ConsentRecordsTableUpdateCompanionBuilder,
      (
        ConsentRecord,
        BaseReferences<_$AppDatabase, $ConsentRecordsTable, ConsentRecord>,
      ),
      ConsentRecord,
      PrefetchHooks Function()
    >;
typedef $$RoutingDecisionLogsTableCreateCompanionBuilder =
    RoutingDecisionLogsCompanion Function({
      Value<int> id,
      Value<int?> captureId,
      required String userId,
      Value<String?> strategy,
      Value<double?> topConfidence,
      required double threshold,
      required String action,
      required String selectedDomainsJson,
      Value<bool> overridden,
      Value<double?> latencyMs,
      Value<double?> costUsd,
      Value<DateTime> createdAt,
    });
typedef $$RoutingDecisionLogsTableUpdateCompanionBuilder =
    RoutingDecisionLogsCompanion Function({
      Value<int> id,
      Value<int?> captureId,
      Value<String> userId,
      Value<String?> strategy,
      Value<double?> topConfidence,
      Value<double> threshold,
      Value<String> action,
      Value<String> selectedDomainsJson,
      Value<bool> overridden,
      Value<double?> latencyMs,
      Value<double?> costUsd,
      Value<DateTime> createdAt,
    });

final class $$RoutingDecisionLogsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $RoutingDecisionLogsTable,
          RoutingDecisionLog
        > {
  $$RoutingDecisionLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CapturesTable _captureIdTable(_$AppDatabase db) => db.captures
      .createAlias('routing_decision_logs__capture_id__captures__id');

  $$CapturesTableProcessedTableManager? get captureId {
    final $_column = $_itemColumn<int>('capture_id');
    if ($_column == null) return null;
    final manager = $$CapturesTableTableManager(
      $_db,
      $_db.captures,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_captureIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RoutingDecisionLogsTableFilterComposer
    extends Composer<_$AppDatabase, $RoutingDecisionLogsTable> {
  $$RoutingDecisionLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get strategy => $composableBuilder(
    column: $table.strategy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get topConfidence => $composableBuilder(
    column: $table.topConfidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get threshold => $composableBuilder(
    column: $table.threshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectedDomainsJson => $composableBuilder(
    column: $table.selectedDomainsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get overridden => $composableBuilder(
    column: $table.overridden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get costUsd => $composableBuilder(
    column: $table.costUsd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CapturesTableFilterComposer get captureId {
    final $$CapturesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableFilterComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoutingDecisionLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $RoutingDecisionLogsTable> {
  $$RoutingDecisionLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get strategy => $composableBuilder(
    column: $table.strategy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get topConfidence => $composableBuilder(
    column: $table.topConfidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get threshold => $composableBuilder(
    column: $table.threshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectedDomainsJson => $composableBuilder(
    column: $table.selectedDomainsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get overridden => $composableBuilder(
    column: $table.overridden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latencyMs => $composableBuilder(
    column: $table.latencyMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get costUsd => $composableBuilder(
    column: $table.costUsd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CapturesTableOrderingComposer get captureId {
    final $$CapturesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableOrderingComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoutingDecisionLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoutingDecisionLogsTable> {
  $$RoutingDecisionLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get strategy =>
      $composableBuilder(column: $table.strategy, builder: (column) => column);

  GeneratedColumn<double> get topConfidence => $composableBuilder(
    column: $table.topConfidence,
    builder: (column) => column,
  );

  GeneratedColumn<double> get threshold =>
      $composableBuilder(column: $table.threshold, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get selectedDomainsJson => $composableBuilder(
    column: $table.selectedDomainsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get overridden => $composableBuilder(
    column: $table.overridden,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latencyMs =>
      $composableBuilder(column: $table.latencyMs, builder: (column) => column);

  GeneratedColumn<double> get costUsd =>
      $composableBuilder(column: $table.costUsd, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CapturesTableAnnotationComposer get captureId {
    final $$CapturesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.captureId,
      referencedTable: $db.captures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CapturesTableAnnotationComposer(
            $db: $db,
            $table: $db.captures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RoutingDecisionLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RoutingDecisionLogsTable,
          RoutingDecisionLog,
          $$RoutingDecisionLogsTableFilterComposer,
          $$RoutingDecisionLogsTableOrderingComposer,
          $$RoutingDecisionLogsTableAnnotationComposer,
          $$RoutingDecisionLogsTableCreateCompanionBuilder,
          $$RoutingDecisionLogsTableUpdateCompanionBuilder,
          (RoutingDecisionLog, $$RoutingDecisionLogsTableReferences),
          RoutingDecisionLog,
          PrefetchHooks Function({bool captureId})
        > {
  $$RoutingDecisionLogsTableTableManager(
    _$AppDatabase db,
    $RoutingDecisionLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoutingDecisionLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoutingDecisionLogsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RoutingDecisionLogsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> captureId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> strategy = const Value.absent(),
                Value<double?> topConfidence = const Value.absent(),
                Value<double> threshold = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> selectedDomainsJson = const Value.absent(),
                Value<bool> overridden = const Value.absent(),
                Value<double?> latencyMs = const Value.absent(),
                Value<double?> costUsd = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => RoutingDecisionLogsCompanion(
                id: id,
                captureId: captureId,
                userId: userId,
                strategy: strategy,
                topConfidence: topConfidence,
                threshold: threshold,
                action: action,
                selectedDomainsJson: selectedDomainsJson,
                overridden: overridden,
                latencyMs: latencyMs,
                costUsd: costUsd,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> captureId = const Value.absent(),
                required String userId,
                Value<String?> strategy = const Value.absent(),
                Value<double?> topConfidence = const Value.absent(),
                required double threshold,
                required String action,
                required String selectedDomainsJson,
                Value<bool> overridden = const Value.absent(),
                Value<double?> latencyMs = const Value.absent(),
                Value<double?> costUsd = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => RoutingDecisionLogsCompanion.insert(
                id: id,
                captureId: captureId,
                userId: userId,
                strategy: strategy,
                topConfidence: topConfidence,
                threshold: threshold,
                action: action,
                selectedDomainsJson: selectedDomainsJson,
                overridden: overridden,
                latencyMs: latencyMs,
                costUsd: costUsd,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RoutingDecisionLogsTable, RoutingDecisionLog>(
                    table,
                  ),
                  $$RoutingDecisionLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({captureId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (captureId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.captureId,
                        referencedTable: $$RoutingDecisionLogsTableReferences
                            ._captureIdTable(db),
                        referencedColumn: $$RoutingDecisionLogsTableReferences
                            ._captureIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RoutingDecisionLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RoutingDecisionLogsTable,
      RoutingDecisionLog,
      $$RoutingDecisionLogsTableFilterComposer,
      $$RoutingDecisionLogsTableOrderingComposer,
      $$RoutingDecisionLogsTableAnnotationComposer,
      $$RoutingDecisionLogsTableCreateCompanionBuilder,
      $$RoutingDecisionLogsTableUpdateCompanionBuilder,
      (RoutingDecisionLog, $$RoutingDecisionLogsTableReferences),
      RoutingDecisionLog,
      PrefetchHooks Function({bool captureId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UserProfilesTableTableManager get userProfiles =>
      $$UserProfilesTableTableManager(_db, _db.userProfiles);
  $$CapturesTableTableManager get captures =>
      $$CapturesTableTableManager(_db, _db.captures);
  $$RecognitionResultsTableTableManager get recognitionResults =>
      $$RecognitionResultsTableTableManager(_db, _db.recognitionResults);
  $$ConversationMessagesTableTableManager get conversationMessages =>
      $$ConversationMessagesTableTableManager(_db, _db.conversationMessages);
  $$ApiCachesTableTableManager get apiCaches =>
      $$ApiCachesTableTableManager(_db, _db.apiCaches);
  $$CostLogsTableTableManager get costLogs =>
      $$CostLogsTableTableManager(_db, _db.costLogs);
  $$ConsentRecordsTableTableManager get consentRecords =>
      $$ConsentRecordsTableTableManager(_db, _db.consentRecords);
  $$RoutingDecisionLogsTableTableManager get routingDecisionLogs =>
      $$RoutingDecisionLogsTableTableManager(_db, _db.routingDecisionLogs);
}
