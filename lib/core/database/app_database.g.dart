// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalMetaTable extends LocalMeta
    with TableInfo<$LocalMetaTable, LocalMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMetaData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $LocalMetaTable createAlias(String alias) {
    return $LocalMetaTable(attachedDatabase, alias);
  }
}

class LocalMetaData extends DataClass implements Insertable<LocalMetaData> {
  final String key;
  final String value;
  const LocalMetaData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  LocalMetaCompanion toCompanion(bool nullToAbsent) {
    return LocalMetaCompanion(key: Value(key), value: Value(value));
  }

  factory LocalMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMetaData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  LocalMetaData copyWith({String? key, String? value}) =>
      LocalMetaData(key: key ?? this.key, value: value ?? this.value);
  LocalMetaData copyWithCompanion(LocalMetaCompanion data) {
    return LocalMetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetaData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMetaData &&
          other.key == this.key &&
          other.value == this.value);
}

class LocalMetaCompanion extends UpdateCompanion<LocalMetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const LocalMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<LocalMetaData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return LocalMetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxEntriesTable extends OutboxEntries
    with TableInfo<$OutboxEntriesTable, OutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _clientOpIdMeta = const VerificationMeta(
    'clientOpId',
  );
  @override
  late final GeneratedColumn<String> clientOpId = GeneratedColumn<String>(
    'client_op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseRevisionMeta = const VerificationMeta(
    'baseRevision',
  );
  @override
  late final GeneratedColumn<int> baseRevision = GeneratedColumn<int>(
    'base_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clientOpId,
    entity,
    entityId,
    operation,
    baseRevision,
    payload,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('client_op_id')) {
      context.handle(
        _clientOpIdMeta,
        clientOpId.isAcceptableOrUnknown(
          data['client_op_id']!,
          _clientOpIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clientOpIdMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('base_revision')) {
      context.handle(
        _baseRevisionMeta,
        baseRevision.isAcceptableOrUnknown(
          data['base_revision']!,
          _baseRevisionMeta,
        ),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clientOpId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_op_id'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      baseRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_revision'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OutboxEntriesTable createAlias(String alias) {
    return $OutboxEntriesTable(attachedDatabase, alias);
  }
}

class OutboxEntry extends DataClass implements Insertable<OutboxEntry> {
  final int id;
  final String clientOpId;
  final String entity;
  final String entityId;
  final String operation;
  final int baseRevision;
  final String payload;
  final DateTime createdAt;
  const OutboxEntry({
    required this.id,
    required this.clientOpId,
    required this.entity,
    required this.entityId,
    required this.operation,
    required this.baseRevision,
    required this.payload,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['client_op_id'] = Variable<String>(clientOpId);
    map['entity'] = Variable<String>(entity);
    map['entity_id'] = Variable<String>(entityId);
    map['operation'] = Variable<String>(operation);
    map['base_revision'] = Variable<int>(baseRevision);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OutboxEntriesCompanion toCompanion(bool nullToAbsent) {
    return OutboxEntriesCompanion(
      id: Value(id),
      clientOpId: Value(clientOpId),
      entity: Value(entity),
      entityId: Value(entityId),
      operation: Value(operation),
      baseRevision: Value(baseRevision),
      payload: Value(payload),
      createdAt: Value(createdAt),
    );
  }

  factory OutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxEntry(
      id: serializer.fromJson<int>(json['id']),
      clientOpId: serializer.fromJson<String>(json['clientOpId']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entityId']),
      operation: serializer.fromJson<String>(json['operation']),
      baseRevision: serializer.fromJson<int>(json['baseRevision']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clientOpId': serializer.toJson<String>(clientOpId),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<String>(entityId),
      'operation': serializer.toJson<String>(operation),
      'baseRevision': serializer.toJson<int>(baseRevision),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OutboxEntry copyWith({
    int? id,
    String? clientOpId,
    String? entity,
    String? entityId,
    String? operation,
    int? baseRevision,
    String? payload,
    DateTime? createdAt,
  }) => OutboxEntry(
    id: id ?? this.id,
    clientOpId: clientOpId ?? this.clientOpId,
    entity: entity ?? this.entity,
    entityId: entityId ?? this.entityId,
    operation: operation ?? this.operation,
    baseRevision: baseRevision ?? this.baseRevision,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
  );
  OutboxEntry copyWithCompanion(OutboxEntriesCompanion data) {
    return OutboxEntry(
      id: data.id.present ? data.id.value : this.id,
      clientOpId: data.clientOpId.present
          ? data.clientOpId.value
          : this.clientOpId,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      operation: data.operation.present ? data.operation.value : this.operation,
      baseRevision: data.baseRevision.present
          ? data.baseRevision.value
          : this.baseRevision,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntry(')
          ..write('id: $id, ')
          ..write('clientOpId: $clientOpId, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('baseRevision: $baseRevision, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    clientOpId,
    entity,
    entityId,
    operation,
    baseRevision,
    payload,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxEntry &&
          other.id == this.id &&
          other.clientOpId == this.clientOpId &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.operation == this.operation &&
          other.baseRevision == this.baseRevision &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt);
}

class OutboxEntriesCompanion extends UpdateCompanion<OutboxEntry> {
  final Value<int> id;
  final Value<String> clientOpId;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> operation;
  final Value<int> baseRevision;
  final Value<String> payload;
  final Value<DateTime> createdAt;
  const OutboxEntriesCompanion({
    this.id = const Value.absent(),
    this.clientOpId = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.operation = const Value.absent(),
    this.baseRevision = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  OutboxEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String clientOpId,
    required String entity,
    required String entityId,
    required String operation,
    this.baseRevision = const Value.absent(),
    required String payload,
    required DateTime createdAt,
  }) : clientOpId = Value(clientOpId),
       entity = Value(entity),
       entityId = Value(entityId),
       operation = Value(operation),
       payload = Value(payload),
       createdAt = Value(createdAt);
  static Insertable<OutboxEntry> custom({
    Expression<int>? id,
    Expression<String>? clientOpId,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? operation,
    Expression<int>? baseRevision,
    Expression<String>? payload,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clientOpId != null) 'client_op_id': clientOpId,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (operation != null) 'operation': operation,
      if (baseRevision != null) 'base_revision': baseRevision,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  OutboxEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? clientOpId,
    Value<String>? entity,
    Value<String>? entityId,
    Value<String>? operation,
    Value<int>? baseRevision,
    Value<String>? payload,
    Value<DateTime>? createdAt,
  }) {
    return OutboxEntriesCompanion(
      id: id ?? this.id,
      clientOpId: clientOpId ?? this.clientOpId,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      baseRevision: baseRevision ?? this.baseRevision,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clientOpId.present) {
      map['client_op_id'] = Variable<String>(clientOpId.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (baseRevision.present) {
      map['base_revision'] = Variable<int>(baseRevision.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxEntriesCompanion(')
          ..write('id: $id, ')
          ..write('clientOpId: $clientOpId, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('operation: $operation, ')
          ..write('baseRevision: $baseRevision, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SyncConflictsTable extends SyncConflicts
    with TableInfo<$SyncConflictsTable, SyncConflict> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncConflictsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localPayloadMeta = const VerificationMeta(
    'localPayload',
  );
  @override
  late final GeneratedColumn<String> localPayload = GeneratedColumn<String>(
    'local_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverPayloadMeta = const VerificationMeta(
    'serverPayload',
  );
  @override
  late final GeneratedColumn<String> serverPayload = GeneratedColumn<String>(
    'server_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entity,
    entityId,
    localPayload,
    serverPayload,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_conflicts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncConflict> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('local_payload')) {
      context.handle(
        _localPayloadMeta,
        localPayload.isAcceptableOrUnknown(
          data['local_payload']!,
          _localPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localPayloadMeta);
    }
    if (data.containsKey('server_payload')) {
      context.handle(
        _serverPayloadMeta,
        serverPayload.isAcceptableOrUnknown(
          data['server_payload']!,
          _serverPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverPayloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncConflict map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncConflict(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      localPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_payload'],
      )!,
      serverPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncConflictsTable createAlias(String alias) {
    return $SyncConflictsTable(attachedDatabase, alias);
  }
}

class SyncConflict extends DataClass implements Insertable<SyncConflict> {
  final int id;
  final String entity;
  final String entityId;
  final String localPayload;
  final String serverPayload;
  final DateTime createdAt;
  const SyncConflict({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.localPayload,
    required this.serverPayload,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entity'] = Variable<String>(entity);
    map['entity_id'] = Variable<String>(entityId);
    map['local_payload'] = Variable<String>(localPayload);
    map['server_payload'] = Variable<String>(serverPayload);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncConflictsCompanion toCompanion(bool nullToAbsent) {
    return SyncConflictsCompanion(
      id: Value(id),
      entity: Value(entity),
      entityId: Value(entityId),
      localPayload: Value(localPayload),
      serverPayload: Value(serverPayload),
      createdAt: Value(createdAt),
    );
  }

  factory SyncConflict.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncConflict(
      id: serializer.fromJson<int>(json['id']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entityId']),
      localPayload: serializer.fromJson<String>(json['localPayload']),
      serverPayload: serializer.fromJson<String>(json['serverPayload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<String>(entityId),
      'localPayload': serializer.toJson<String>(localPayload),
      'serverPayload': serializer.toJson<String>(serverPayload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncConflict copyWith({
    int? id,
    String? entity,
    String? entityId,
    String? localPayload,
    String? serverPayload,
    DateTime? createdAt,
  }) => SyncConflict(
    id: id ?? this.id,
    entity: entity ?? this.entity,
    entityId: entityId ?? this.entityId,
    localPayload: localPayload ?? this.localPayload,
    serverPayload: serverPayload ?? this.serverPayload,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncConflict copyWithCompanion(SyncConflictsCompanion data) {
    return SyncConflict(
      id: data.id.present ? data.id.value : this.id,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      localPayload: data.localPayload.present
          ? data.localPayload.value
          : this.localPayload,
      serverPayload: data.serverPayload.present
          ? data.serverPayload.value
          : this.serverPayload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflict(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('localPayload: $localPayload, ')
          ..write('serverPayload: $serverPayload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entity, entityId, localPayload, serverPayload, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncConflict &&
          other.id == this.id &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.localPayload == this.localPayload &&
          other.serverPayload == this.serverPayload &&
          other.createdAt == this.createdAt);
}

class SyncConflictsCompanion extends UpdateCompanion<SyncConflict> {
  final Value<int> id;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> localPayload;
  final Value<String> serverPayload;
  final Value<DateTime> createdAt;
  const SyncConflictsCompanion({
    this.id = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.localPayload = const Value.absent(),
    this.serverPayload = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncConflictsCompanion.insert({
    this.id = const Value.absent(),
    required String entity,
    required String entityId,
    required String localPayload,
    required String serverPayload,
    required DateTime createdAt,
  }) : entity = Value(entity),
       entityId = Value(entityId),
       localPayload = Value(localPayload),
       serverPayload = Value(serverPayload),
       createdAt = Value(createdAt);
  static Insertable<SyncConflict> custom({
    Expression<int>? id,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? localPayload,
    Expression<String>? serverPayload,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (localPayload != null) 'local_payload': localPayload,
      if (serverPayload != null) 'server_payload': serverPayload,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncConflictsCompanion copyWith({
    Value<int>? id,
    Value<String>? entity,
    Value<String>? entityId,
    Value<String>? localPayload,
    Value<String>? serverPayload,
    Value<DateTime>? createdAt,
  }) {
    return SyncConflictsCompanion(
      id: id ?? this.id,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      localPayload: localPayload ?? this.localPayload,
      serverPayload: serverPayload ?? this.serverPayload,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (localPayload.present) {
      map['local_payload'] = Variable<String>(localPayload.value);
    }
    if (serverPayload.present) {
      map['server_payload'] = Variable<String>(serverPayload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictsCompanion(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('localPayload: $localPayload, ')
          ..write('serverPayload: $serverPayload, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BerichteTable extends Berichte
    with TableInfo<$BerichteTable, BerichtZeile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BerichteTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kundeIdMeta = const VerificationMeta(
    'kundeId',
  );
  @override
  late final GeneratedColumn<String> kundeId = GeneratedColumn<String>(
    'kunde_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kundeNameMeta = const VerificationMeta(
    'kundeName',
  );
  @override
  late final GeneratedColumn<String> kundeName = GeneratedColumn<String>(
    'kunde_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bereichNameMeta = const VerificationMeta(
    'bereichName',
  );
  @override
  late final GeneratedColumn<String> bereichName = GeneratedColumn<String>(
    'bereich_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zeitraumVonMeta = const VerificationMeta(
    'zeitraumVon',
  );
  @override
  late final GeneratedColumn<DateTime> zeitraumVon = GeneratedColumn<DateTime>(
    'zeitraum_von',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _zeitraumBisMeta = const VerificationMeta(
    'zeitraumBis',
  );
  @override
  late final GeneratedColumn<DateTime> zeitraumBis = GeneratedColumn<DateTime>(
    'zeitraum_bis',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _erstelltAmMeta = const VerificationMeta(
    'erstelltAm',
  );
  @override
  late final GeneratedColumn<DateTime> erstelltAm = GeneratedColumn<DateTime>(
    'erstellt_am',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _datenMeta = const VerificationMeta('daten');
  @override
  late final GeneratedColumn<String> daten = GeneratedColumn<String>(
    'daten',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    serverId,
    kundeId,
    kundeName,
    bereichName,
    zeitraumVon,
    zeitraumBis,
    erstelltAm,
    daten,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'berichte';
  @override
  VerificationContext validateIntegrity(
    Insertable<BerichtZeile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('kunde_id')) {
      context.handle(
        _kundeIdMeta,
        kundeId.isAcceptableOrUnknown(data['kunde_id']!, _kundeIdMeta),
      );
    }
    if (data.containsKey('kunde_name')) {
      context.handle(
        _kundeNameMeta,
        kundeName.isAcceptableOrUnknown(data['kunde_name']!, _kundeNameMeta),
      );
    } else if (isInserting) {
      context.missing(_kundeNameMeta);
    }
    if (data.containsKey('bereich_name')) {
      context.handle(
        _bereichNameMeta,
        bereichName.isAcceptableOrUnknown(
          data['bereich_name']!,
          _bereichNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bereichNameMeta);
    }
    if (data.containsKey('zeitraum_von')) {
      context.handle(
        _zeitraumVonMeta,
        zeitraumVon.isAcceptableOrUnknown(
          data['zeitraum_von']!,
          _zeitraumVonMeta,
        ),
      );
    }
    if (data.containsKey('zeitraum_bis')) {
      context.handle(
        _zeitraumBisMeta,
        zeitraumBis.isAcceptableOrUnknown(
          data['zeitraum_bis']!,
          _zeitraumBisMeta,
        ),
      );
    }
    if (data.containsKey('erstellt_am')) {
      context.handle(
        _erstelltAmMeta,
        erstelltAm.isAcceptableOrUnknown(data['erstellt_am']!, _erstelltAmMeta),
      );
    } else if (isInserting) {
      context.missing(_erstelltAmMeta);
    }
    if (data.containsKey('daten')) {
      context.handle(
        _datenMeta,
        daten.isAcceptableOrUnknown(data['daten']!, _datenMeta),
      );
    } else if (isInserting) {
      context.missing(_datenMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BerichtZeile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BerichtZeile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      kundeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kunde_id'],
      ),
      kundeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kunde_name'],
      )!,
      bereichName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bereich_name'],
      )!,
      zeitraumVon: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}zeitraum_von'],
      ),
      zeitraumBis: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}zeitraum_bis'],
      ),
      erstelltAm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}erstellt_am'],
      )!,
      daten: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}daten'],
      )!,
    );
  }

  @override
  $BerichteTable createAlias(String alias) {
    return $BerichteTable(attachedDatabase, alias);
  }
}

class BerichtZeile extends DataClass implements Insertable<BerichtZeile> {
  final int id;

  /// Server-UUID des Berichts (Cache-Schlüssel beim Synchronisieren).
  final String? serverId;

  /// Server-ID des Kunden (für Suche/Filter).
  final String? kundeId;
  final String kundeName;
  final String bereichName;
  final DateTime? zeitraumVon;
  final DateTime? zeitraumBis;
  final DateTime erstelltAm;
  final String daten;
  const BerichtZeile({
    required this.id,
    this.serverId,
    this.kundeId,
    required this.kundeName,
    required this.bereichName,
    this.zeitraumVon,
    this.zeitraumBis,
    required this.erstelltAm,
    required this.daten,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    if (!nullToAbsent || kundeId != null) {
      map['kunde_id'] = Variable<String>(kundeId);
    }
    map['kunde_name'] = Variable<String>(kundeName);
    map['bereich_name'] = Variable<String>(bereichName);
    if (!nullToAbsent || zeitraumVon != null) {
      map['zeitraum_von'] = Variable<DateTime>(zeitraumVon);
    }
    if (!nullToAbsent || zeitraumBis != null) {
      map['zeitraum_bis'] = Variable<DateTime>(zeitraumBis);
    }
    map['erstellt_am'] = Variable<DateTime>(erstelltAm);
    map['daten'] = Variable<String>(daten);
    return map;
  }

  BerichteCompanion toCompanion(bool nullToAbsent) {
    return BerichteCompanion(
      id: Value(id),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      kundeId: kundeId == null && nullToAbsent
          ? const Value.absent()
          : Value(kundeId),
      kundeName: Value(kundeName),
      bereichName: Value(bereichName),
      zeitraumVon: zeitraumVon == null && nullToAbsent
          ? const Value.absent()
          : Value(zeitraumVon),
      zeitraumBis: zeitraumBis == null && nullToAbsent
          ? const Value.absent()
          : Value(zeitraumBis),
      erstelltAm: Value(erstelltAm),
      daten: Value(daten),
    );
  }

  factory BerichtZeile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BerichtZeile(
      id: serializer.fromJson<int>(json['id']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      kundeId: serializer.fromJson<String?>(json['kundeId']),
      kundeName: serializer.fromJson<String>(json['kundeName']),
      bereichName: serializer.fromJson<String>(json['bereichName']),
      zeitraumVon: serializer.fromJson<DateTime?>(json['zeitraumVon']),
      zeitraumBis: serializer.fromJson<DateTime?>(json['zeitraumBis']),
      erstelltAm: serializer.fromJson<DateTime>(json['erstelltAm']),
      daten: serializer.fromJson<String>(json['daten']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'serverId': serializer.toJson<String?>(serverId),
      'kundeId': serializer.toJson<String?>(kundeId),
      'kundeName': serializer.toJson<String>(kundeName),
      'bereichName': serializer.toJson<String>(bereichName),
      'zeitraumVon': serializer.toJson<DateTime?>(zeitraumVon),
      'zeitraumBis': serializer.toJson<DateTime?>(zeitraumBis),
      'erstelltAm': serializer.toJson<DateTime>(erstelltAm),
      'daten': serializer.toJson<String>(daten),
    };
  }

  BerichtZeile copyWith({
    int? id,
    Value<String?> serverId = const Value.absent(),
    Value<String?> kundeId = const Value.absent(),
    String? kundeName,
    String? bereichName,
    Value<DateTime?> zeitraumVon = const Value.absent(),
    Value<DateTime?> zeitraumBis = const Value.absent(),
    DateTime? erstelltAm,
    String? daten,
  }) => BerichtZeile(
    id: id ?? this.id,
    serverId: serverId.present ? serverId.value : this.serverId,
    kundeId: kundeId.present ? kundeId.value : this.kundeId,
    kundeName: kundeName ?? this.kundeName,
    bereichName: bereichName ?? this.bereichName,
    zeitraumVon: zeitraumVon.present ? zeitraumVon.value : this.zeitraumVon,
    zeitraumBis: zeitraumBis.present ? zeitraumBis.value : this.zeitraumBis,
    erstelltAm: erstelltAm ?? this.erstelltAm,
    daten: daten ?? this.daten,
  );
  BerichtZeile copyWithCompanion(BerichteCompanion data) {
    return BerichtZeile(
      id: data.id.present ? data.id.value : this.id,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      kundeId: data.kundeId.present ? data.kundeId.value : this.kundeId,
      kundeName: data.kundeName.present ? data.kundeName.value : this.kundeName,
      bereichName: data.bereichName.present
          ? data.bereichName.value
          : this.bereichName,
      zeitraumVon: data.zeitraumVon.present
          ? data.zeitraumVon.value
          : this.zeitraumVon,
      zeitraumBis: data.zeitraumBis.present
          ? data.zeitraumBis.value
          : this.zeitraumBis,
      erstelltAm: data.erstelltAm.present
          ? data.erstelltAm.value
          : this.erstelltAm,
      daten: data.daten.present ? data.daten.value : this.daten,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BerichtZeile(')
          ..write('id: $id, ')
          ..write('serverId: $serverId, ')
          ..write('kundeId: $kundeId, ')
          ..write('kundeName: $kundeName, ')
          ..write('bereichName: $bereichName, ')
          ..write('zeitraumVon: $zeitraumVon, ')
          ..write('zeitraumBis: $zeitraumBis, ')
          ..write('erstelltAm: $erstelltAm, ')
          ..write('daten: $daten')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    serverId,
    kundeId,
    kundeName,
    bereichName,
    zeitraumVon,
    zeitraumBis,
    erstelltAm,
    daten,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BerichtZeile &&
          other.id == this.id &&
          other.serverId == this.serverId &&
          other.kundeId == this.kundeId &&
          other.kundeName == this.kundeName &&
          other.bereichName == this.bereichName &&
          other.zeitraumVon == this.zeitraumVon &&
          other.zeitraumBis == this.zeitraumBis &&
          other.erstelltAm == this.erstelltAm &&
          other.daten == this.daten);
}

class BerichteCompanion extends UpdateCompanion<BerichtZeile> {
  final Value<int> id;
  final Value<String?> serverId;
  final Value<String?> kundeId;
  final Value<String> kundeName;
  final Value<String> bereichName;
  final Value<DateTime?> zeitraumVon;
  final Value<DateTime?> zeitraumBis;
  final Value<DateTime> erstelltAm;
  final Value<String> daten;
  const BerichteCompanion({
    this.id = const Value.absent(),
    this.serverId = const Value.absent(),
    this.kundeId = const Value.absent(),
    this.kundeName = const Value.absent(),
    this.bereichName = const Value.absent(),
    this.zeitraumVon = const Value.absent(),
    this.zeitraumBis = const Value.absent(),
    this.erstelltAm = const Value.absent(),
    this.daten = const Value.absent(),
  });
  BerichteCompanion.insert({
    this.id = const Value.absent(),
    this.serverId = const Value.absent(),
    this.kundeId = const Value.absent(),
    required String kundeName,
    required String bereichName,
    this.zeitraumVon = const Value.absent(),
    this.zeitraumBis = const Value.absent(),
    required DateTime erstelltAm,
    required String daten,
  }) : kundeName = Value(kundeName),
       bereichName = Value(bereichName),
       erstelltAm = Value(erstelltAm),
       daten = Value(daten);
  static Insertable<BerichtZeile> custom({
    Expression<int>? id,
    Expression<String>? serverId,
    Expression<String>? kundeId,
    Expression<String>? kundeName,
    Expression<String>? bereichName,
    Expression<DateTime>? zeitraumVon,
    Expression<DateTime>? zeitraumBis,
    Expression<DateTime>? erstelltAm,
    Expression<String>? daten,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serverId != null) 'server_id': serverId,
      if (kundeId != null) 'kunde_id': kundeId,
      if (kundeName != null) 'kunde_name': kundeName,
      if (bereichName != null) 'bereich_name': bereichName,
      if (zeitraumVon != null) 'zeitraum_von': zeitraumVon,
      if (zeitraumBis != null) 'zeitraum_bis': zeitraumBis,
      if (erstelltAm != null) 'erstellt_am': erstelltAm,
      if (daten != null) 'daten': daten,
    });
  }

  BerichteCompanion copyWith({
    Value<int>? id,
    Value<String?>? serverId,
    Value<String?>? kundeId,
    Value<String>? kundeName,
    Value<String>? bereichName,
    Value<DateTime?>? zeitraumVon,
    Value<DateTime?>? zeitraumBis,
    Value<DateTime>? erstelltAm,
    Value<String>? daten,
  }) {
    return BerichteCompanion(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      kundeId: kundeId ?? this.kundeId,
      kundeName: kundeName ?? this.kundeName,
      bereichName: bereichName ?? this.bereichName,
      zeitraumVon: zeitraumVon ?? this.zeitraumVon,
      zeitraumBis: zeitraumBis ?? this.zeitraumBis,
      erstelltAm: erstelltAm ?? this.erstelltAm,
      daten: daten ?? this.daten,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (kundeId.present) {
      map['kunde_id'] = Variable<String>(kundeId.value);
    }
    if (kundeName.present) {
      map['kunde_name'] = Variable<String>(kundeName.value);
    }
    if (bereichName.present) {
      map['bereich_name'] = Variable<String>(bereichName.value);
    }
    if (zeitraumVon.present) {
      map['zeitraum_von'] = Variable<DateTime>(zeitraumVon.value);
    }
    if (zeitraumBis.present) {
      map['zeitraum_bis'] = Variable<DateTime>(zeitraumBis.value);
    }
    if (erstelltAm.present) {
      map['erstellt_am'] = Variable<DateTime>(erstelltAm.value);
    }
    if (daten.present) {
      map['daten'] = Variable<String>(daten.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BerichteCompanion(')
          ..write('id: $id, ')
          ..write('serverId: $serverId, ')
          ..write('kundeId: $kundeId, ')
          ..write('kundeName: $kundeName, ')
          ..write('bereichName: $bereichName, ')
          ..write('zeitraumVon: $zeitraumVon, ')
          ..write('zeitraumBis: $zeitraumBis, ')
          ..write('erstelltAm: $erstelltAm, ')
          ..write('daten: $daten')
          ..write(')'))
        .toString();
  }
}

class $KomponentenFotosTable extends KomponentenFotos
    with TableInfo<$KomponentenFotosTable, KomponentenFotoZeile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KomponentenFotosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _komponenteIdMeta = const VerificationMeta(
    'komponenteId',
  );
  @override
  late final GeneratedColumn<String> komponenteId = GeneratedColumn<String>(
    'komponente_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverFotoIdMeta = const VerificationMeta(
    'serverFotoId',
  );
  @override
  late final GeneratedColumn<String> serverFotoId = GeneratedColumn<String>(
    'server_foto_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clientFotoIdMeta = const VerificationMeta(
    'clientFotoId',
  );
  @override
  late final GeneratedColumn<String> clientFotoId = GeneratedColumn<String>(
    'client_foto_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pfadMeta = const VerificationMeta('pfad');
  @override
  late final GeneratedColumn<String> pfad = GeneratedColumn<String>(
    'pfad',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _beschreibungMeta = const VerificationMeta(
    'beschreibung',
  );
  @override
  late final GeneratedColumn<String> beschreibung = GeneratedColumn<String>(
    'beschreibung',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypMeta = const VerificationMeta(
    'mimeTyp',
  );
  @override
  late final GeneratedColumn<String> mimeTyp = GeneratedColumn<String>(
    'mime_typ',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aufgenommenAmMeta = const VerificationMeta(
    'aufgenommenAm',
  );
  @override
  late final GeneratedColumn<DateTime> aufgenommenAm =
      GeneratedColumn<DateTime>(
        'aufgenommen_am',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _geloeschtMeta = const VerificationMeta(
    'geloescht',
  );
  @override
  late final GeneratedColumn<bool> geloescht = GeneratedColumn<bool>(
    'geloescht',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("geloescht" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    komponenteId,
    serverFotoId,
    clientFotoId,
    pfad,
    beschreibung,
    mimeTyp,
    aufgenommenAm,
    geloescht,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'komponenten_fotos';
  @override
  VerificationContext validateIntegrity(
    Insertable<KomponentenFotoZeile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('komponente_id')) {
      context.handle(
        _komponenteIdMeta,
        komponenteId.isAcceptableOrUnknown(
          data['komponente_id']!,
          _komponenteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_komponenteIdMeta);
    }
    if (data.containsKey('server_foto_id')) {
      context.handle(
        _serverFotoIdMeta,
        serverFotoId.isAcceptableOrUnknown(
          data['server_foto_id']!,
          _serverFotoIdMeta,
        ),
      );
    }
    if (data.containsKey('client_foto_id')) {
      context.handle(
        _clientFotoIdMeta,
        clientFotoId.isAcceptableOrUnknown(
          data['client_foto_id']!,
          _clientFotoIdMeta,
        ),
      );
    }
    if (data.containsKey('pfad')) {
      context.handle(
        _pfadMeta,
        pfad.isAcceptableOrUnknown(data['pfad']!, _pfadMeta),
      );
    } else if (isInserting) {
      context.missing(_pfadMeta);
    }
    if (data.containsKey('beschreibung')) {
      context.handle(
        _beschreibungMeta,
        beschreibung.isAcceptableOrUnknown(
          data['beschreibung']!,
          _beschreibungMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_beschreibungMeta);
    }
    if (data.containsKey('mime_typ')) {
      context.handle(
        _mimeTypMeta,
        mimeTyp.isAcceptableOrUnknown(data['mime_typ']!, _mimeTypMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypMeta);
    }
    if (data.containsKey('aufgenommen_am')) {
      context.handle(
        _aufgenommenAmMeta,
        aufgenommenAm.isAcceptableOrUnknown(
          data['aufgenommen_am']!,
          _aufgenommenAmMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aufgenommenAmMeta);
    }
    if (data.containsKey('geloescht')) {
      context.handle(
        _geloeschtMeta,
        geloescht.isAcceptableOrUnknown(data['geloescht']!, _geloeschtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KomponentenFotoZeile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KomponentenFotoZeile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      komponenteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}komponente_id'],
      )!,
      serverFotoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_foto_id'],
      ),
      clientFotoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_foto_id'],
      ),
      pfad: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pfad'],
      )!,
      beschreibung: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}beschreibung'],
      )!,
      mimeTyp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_typ'],
      )!,
      aufgenommenAm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}aufgenommen_am'],
      )!,
      geloescht: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}geloescht'],
      )!,
    );
  }

  @override
  $KomponentenFotosTable createAlias(String alias) {
    return $KomponentenFotosTable(attachedDatabase, alias);
  }
}

class KomponentenFotoZeile extends DataClass
    implements Insertable<KomponentenFotoZeile> {
  final int id;
  final String komponenteId;
  final String? serverFotoId;
  final String? clientFotoId;
  final String pfad;
  final String beschreibung;
  final String mimeTyp;
  final DateTime aufgenommenAm;

  /// Markiert ein gelöschtes Foto als Tombstone, damit ein vom Server
  /// nachgeladenes Foto nicht erneut erscheint.
  final bool geloescht;
  const KomponentenFotoZeile({
    required this.id,
    required this.komponenteId,
    this.serverFotoId,
    this.clientFotoId,
    required this.pfad,
    required this.beschreibung,
    required this.mimeTyp,
    required this.aufgenommenAm,
    required this.geloescht,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['komponente_id'] = Variable<String>(komponenteId);
    if (!nullToAbsent || serverFotoId != null) {
      map['server_foto_id'] = Variable<String>(serverFotoId);
    }
    if (!nullToAbsent || clientFotoId != null) {
      map['client_foto_id'] = Variable<String>(clientFotoId);
    }
    map['pfad'] = Variable<String>(pfad);
    map['beschreibung'] = Variable<String>(beschreibung);
    map['mime_typ'] = Variable<String>(mimeTyp);
    map['aufgenommen_am'] = Variable<DateTime>(aufgenommenAm);
    map['geloescht'] = Variable<bool>(geloescht);
    return map;
  }

  KomponentenFotosCompanion toCompanion(bool nullToAbsent) {
    return KomponentenFotosCompanion(
      id: Value(id),
      komponenteId: Value(komponenteId),
      serverFotoId: serverFotoId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverFotoId),
      clientFotoId: clientFotoId == null && nullToAbsent
          ? const Value.absent()
          : Value(clientFotoId),
      pfad: Value(pfad),
      beschreibung: Value(beschreibung),
      mimeTyp: Value(mimeTyp),
      aufgenommenAm: Value(aufgenommenAm),
      geloescht: Value(geloescht),
    );
  }

  factory KomponentenFotoZeile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KomponentenFotoZeile(
      id: serializer.fromJson<int>(json['id']),
      komponenteId: serializer.fromJson<String>(json['komponenteId']),
      serverFotoId: serializer.fromJson<String?>(json['serverFotoId']),
      clientFotoId: serializer.fromJson<String?>(json['clientFotoId']),
      pfad: serializer.fromJson<String>(json['pfad']),
      beschreibung: serializer.fromJson<String>(json['beschreibung']),
      mimeTyp: serializer.fromJson<String>(json['mimeTyp']),
      aufgenommenAm: serializer.fromJson<DateTime>(json['aufgenommenAm']),
      geloescht: serializer.fromJson<bool>(json['geloescht']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'komponenteId': serializer.toJson<String>(komponenteId),
      'serverFotoId': serializer.toJson<String?>(serverFotoId),
      'clientFotoId': serializer.toJson<String?>(clientFotoId),
      'pfad': serializer.toJson<String>(pfad),
      'beschreibung': serializer.toJson<String>(beschreibung),
      'mimeTyp': serializer.toJson<String>(mimeTyp),
      'aufgenommenAm': serializer.toJson<DateTime>(aufgenommenAm),
      'geloescht': serializer.toJson<bool>(geloescht),
    };
  }

  KomponentenFotoZeile copyWith({
    int? id,
    String? komponenteId,
    Value<String?> serverFotoId = const Value.absent(),
    Value<String?> clientFotoId = const Value.absent(),
    String? pfad,
    String? beschreibung,
    String? mimeTyp,
    DateTime? aufgenommenAm,
    bool? geloescht,
  }) => KomponentenFotoZeile(
    id: id ?? this.id,
    komponenteId: komponenteId ?? this.komponenteId,
    serverFotoId: serverFotoId.present ? serverFotoId.value : this.serverFotoId,
    clientFotoId: clientFotoId.present ? clientFotoId.value : this.clientFotoId,
    pfad: pfad ?? this.pfad,
    beschreibung: beschreibung ?? this.beschreibung,
    mimeTyp: mimeTyp ?? this.mimeTyp,
    aufgenommenAm: aufgenommenAm ?? this.aufgenommenAm,
    geloescht: geloescht ?? this.geloescht,
  );
  KomponentenFotoZeile copyWithCompanion(KomponentenFotosCompanion data) {
    return KomponentenFotoZeile(
      id: data.id.present ? data.id.value : this.id,
      komponenteId: data.komponenteId.present
          ? data.komponenteId.value
          : this.komponenteId,
      serverFotoId: data.serverFotoId.present
          ? data.serverFotoId.value
          : this.serverFotoId,
      clientFotoId: data.clientFotoId.present
          ? data.clientFotoId.value
          : this.clientFotoId,
      pfad: data.pfad.present ? data.pfad.value : this.pfad,
      beschreibung: data.beschreibung.present
          ? data.beschreibung.value
          : this.beschreibung,
      mimeTyp: data.mimeTyp.present ? data.mimeTyp.value : this.mimeTyp,
      aufgenommenAm: data.aufgenommenAm.present
          ? data.aufgenommenAm.value
          : this.aufgenommenAm,
      geloescht: data.geloescht.present ? data.geloescht.value : this.geloescht,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KomponentenFotoZeile(')
          ..write('id: $id, ')
          ..write('komponenteId: $komponenteId, ')
          ..write('serverFotoId: $serverFotoId, ')
          ..write('clientFotoId: $clientFotoId, ')
          ..write('pfad: $pfad, ')
          ..write('beschreibung: $beschreibung, ')
          ..write('mimeTyp: $mimeTyp, ')
          ..write('aufgenommenAm: $aufgenommenAm, ')
          ..write('geloescht: $geloescht')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    komponenteId,
    serverFotoId,
    clientFotoId,
    pfad,
    beschreibung,
    mimeTyp,
    aufgenommenAm,
    geloescht,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KomponentenFotoZeile &&
          other.id == this.id &&
          other.komponenteId == this.komponenteId &&
          other.serverFotoId == this.serverFotoId &&
          other.clientFotoId == this.clientFotoId &&
          other.pfad == this.pfad &&
          other.beschreibung == this.beschreibung &&
          other.mimeTyp == this.mimeTyp &&
          other.aufgenommenAm == this.aufgenommenAm &&
          other.geloescht == this.geloescht);
}

class KomponentenFotosCompanion extends UpdateCompanion<KomponentenFotoZeile> {
  final Value<int> id;
  final Value<String> komponenteId;
  final Value<String?> serverFotoId;
  final Value<String?> clientFotoId;
  final Value<String> pfad;
  final Value<String> beschreibung;
  final Value<String> mimeTyp;
  final Value<DateTime> aufgenommenAm;
  final Value<bool> geloescht;
  const KomponentenFotosCompanion({
    this.id = const Value.absent(),
    this.komponenteId = const Value.absent(),
    this.serverFotoId = const Value.absent(),
    this.clientFotoId = const Value.absent(),
    this.pfad = const Value.absent(),
    this.beschreibung = const Value.absent(),
    this.mimeTyp = const Value.absent(),
    this.aufgenommenAm = const Value.absent(),
    this.geloescht = const Value.absent(),
  });
  KomponentenFotosCompanion.insert({
    this.id = const Value.absent(),
    required String komponenteId,
    this.serverFotoId = const Value.absent(),
    this.clientFotoId = const Value.absent(),
    required String pfad,
    required String beschreibung,
    required String mimeTyp,
    required DateTime aufgenommenAm,
    this.geloescht = const Value.absent(),
  }) : komponenteId = Value(komponenteId),
       pfad = Value(pfad),
       beschreibung = Value(beschreibung),
       mimeTyp = Value(mimeTyp),
       aufgenommenAm = Value(aufgenommenAm);
  static Insertable<KomponentenFotoZeile> custom({
    Expression<int>? id,
    Expression<String>? komponenteId,
    Expression<String>? serverFotoId,
    Expression<String>? clientFotoId,
    Expression<String>? pfad,
    Expression<String>? beschreibung,
    Expression<String>? mimeTyp,
    Expression<DateTime>? aufgenommenAm,
    Expression<bool>? geloescht,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (komponenteId != null) 'komponente_id': komponenteId,
      if (serverFotoId != null) 'server_foto_id': serverFotoId,
      if (clientFotoId != null) 'client_foto_id': clientFotoId,
      if (pfad != null) 'pfad': pfad,
      if (beschreibung != null) 'beschreibung': beschreibung,
      if (mimeTyp != null) 'mime_typ': mimeTyp,
      if (aufgenommenAm != null) 'aufgenommen_am': aufgenommenAm,
      if (geloescht != null) 'geloescht': geloescht,
    });
  }

  KomponentenFotosCompanion copyWith({
    Value<int>? id,
    Value<String>? komponenteId,
    Value<String?>? serverFotoId,
    Value<String?>? clientFotoId,
    Value<String>? pfad,
    Value<String>? beschreibung,
    Value<String>? mimeTyp,
    Value<DateTime>? aufgenommenAm,
    Value<bool>? geloescht,
  }) {
    return KomponentenFotosCompanion(
      id: id ?? this.id,
      komponenteId: komponenteId ?? this.komponenteId,
      serverFotoId: serverFotoId ?? this.serverFotoId,
      clientFotoId: clientFotoId ?? this.clientFotoId,
      pfad: pfad ?? this.pfad,
      beschreibung: beschreibung ?? this.beschreibung,
      mimeTyp: mimeTyp ?? this.mimeTyp,
      aufgenommenAm: aufgenommenAm ?? this.aufgenommenAm,
      geloescht: geloescht ?? this.geloescht,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (komponenteId.present) {
      map['komponente_id'] = Variable<String>(komponenteId.value);
    }
    if (serverFotoId.present) {
      map['server_foto_id'] = Variable<String>(serverFotoId.value);
    }
    if (clientFotoId.present) {
      map['client_foto_id'] = Variable<String>(clientFotoId.value);
    }
    if (pfad.present) {
      map['pfad'] = Variable<String>(pfad.value);
    }
    if (beschreibung.present) {
      map['beschreibung'] = Variable<String>(beschreibung.value);
    }
    if (mimeTyp.present) {
      map['mime_typ'] = Variable<String>(mimeTyp.value);
    }
    if (aufgenommenAm.present) {
      map['aufgenommen_am'] = Variable<DateTime>(aufgenommenAm.value);
    }
    if (geloescht.present) {
      map['geloescht'] = Variable<bool>(geloescht.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KomponentenFotosCompanion(')
          ..write('id: $id, ')
          ..write('komponenteId: $komponenteId, ')
          ..write('serverFotoId: $serverFotoId, ')
          ..write('clientFotoId: $clientFotoId, ')
          ..write('pfad: $pfad, ')
          ..write('beschreibung: $beschreibung, ')
          ..write('mimeTyp: $mimeTyp, ')
          ..write('aufgenommenAm: $aufgenommenAm, ')
          ..write('geloescht: $geloescht')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalMetaTable localMeta = $LocalMetaTable(this);
  late final $OutboxEntriesTable outboxEntries = $OutboxEntriesTable(this);
  late final $SyncConflictsTable syncConflicts = $SyncConflictsTable(this);
  late final $BerichteTable berichte = $BerichteTable(this);
  late final $KomponentenFotosTable komponentenFotos = $KomponentenFotosTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localMeta,
    outboxEntries,
    syncConflicts,
    berichte,
    komponentenFotos,
  ];
}

typedef $$LocalMetaTableCreateCompanionBuilder = LocalMetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$LocalMetaTableUpdateCompanionBuilder = LocalMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$LocalMetaTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMetaTable> {
  $$LocalMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMetaTable> {
  $$LocalMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMetaTable> {
  $$LocalMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$LocalMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMetaTable,
          LocalMetaData,
          $$LocalMetaTableFilterComposer,
          $$LocalMetaTableOrderingComposer,
          $$LocalMetaTableAnnotationComposer,
          $$LocalMetaTableCreateCompanionBuilder,
          $$LocalMetaTableUpdateCompanionBuilder,
          (
            LocalMetaData,
            BaseReferences<_$AppDatabase, $LocalMetaTable, LocalMetaData>,
          ),
          LocalMetaData,
          PrefetchHooks Function()
        > {
  $$LocalMetaTableTableManager(_$AppDatabase db, $LocalMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => LocalMetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => LocalMetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMetaTable, LocalMetaData>(table),
                  BaseReferences<_$AppDatabase, $LocalMetaTable, LocalMetaData>(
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

typedef $$LocalMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMetaTable,
      LocalMetaData,
      $$LocalMetaTableFilterComposer,
      $$LocalMetaTableOrderingComposer,
      $$LocalMetaTableAnnotationComposer,
      $$LocalMetaTableCreateCompanionBuilder,
      $$LocalMetaTableUpdateCompanionBuilder,
      (
        LocalMetaData,
        BaseReferences<_$AppDatabase, $LocalMetaTable, LocalMetaData>,
      ),
      LocalMetaData,
      PrefetchHooks Function()
    >;
typedef $$OutboxEntriesTableCreateCompanionBuilder =
    OutboxEntriesCompanion Function({
      Value<int> id,
      required String clientOpId,
      required String entity,
      required String entityId,
      required String operation,
      Value<int> baseRevision,
      required String payload,
      required DateTime createdAt,
    });
typedef $$OutboxEntriesTableUpdateCompanionBuilder =
    OutboxEntriesCompanion Function({
      Value<int> id,
      Value<String> clientOpId,
      Value<String> entity,
      Value<String> entityId,
      Value<String> operation,
      Value<int> baseRevision,
      Value<String> payload,
      Value<DateTime> createdAt,
    });

class $$OutboxEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableFilterComposer({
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

  ColumnFilters<String> get clientOpId => $composableBuilder(
    column: $table.clientOpId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseRevision => $composableBuilder(
    column: $table.baseRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get clientOpId => $composableBuilder(
    column: $table.clientOpId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseRevision => $composableBuilder(
    column: $table.baseRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxEntriesTable> {
  $$OutboxEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clientOpId => $composableBuilder(
    column: $table.clientOpId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<int> get baseRevision => $composableBuilder(
    column: $table.baseRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$OutboxEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxEntriesTable,
          OutboxEntry,
          $$OutboxEntriesTableFilterComposer,
          $$OutboxEntriesTableOrderingComposer,
          $$OutboxEntriesTableAnnotationComposer,
          $$OutboxEntriesTableCreateCompanionBuilder,
          $$OutboxEntriesTableUpdateCompanionBuilder,
          (
            OutboxEntry,
            BaseReferences<_$AppDatabase, $OutboxEntriesTable, OutboxEntry>,
          ),
          OutboxEntry,
          PrefetchHooks Function()
        > {
  $$OutboxEntriesTableTableManager(_$AppDatabase db, $OutboxEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> clientOpId = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<int> baseRevision = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => OutboxEntriesCompanion(
                id: id,
                clientOpId: clientOpId,
                entity: entity,
                entityId: entityId,
                operation: operation,
                baseRevision: baseRevision,
                payload: payload,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String clientOpId,
                required String entity,
                required String entityId,
                required String operation,
                Value<int> baseRevision = const Value.absent(),
                required String payload,
                required DateTime createdAt,
              }) => OutboxEntriesCompanion.insert(
                id: id,
                clientOpId: clientOpId,
                entity: entity,
                entityId: entityId,
                operation: operation,
                baseRevision: baseRevision,
                payload: payload,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxEntriesTable, OutboxEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OutboxEntriesTable,
                    OutboxEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxEntriesTable,
      OutboxEntry,
      $$OutboxEntriesTableFilterComposer,
      $$OutboxEntriesTableOrderingComposer,
      $$OutboxEntriesTableAnnotationComposer,
      $$OutboxEntriesTableCreateCompanionBuilder,
      $$OutboxEntriesTableUpdateCompanionBuilder,
      (
        OutboxEntry,
        BaseReferences<_$AppDatabase, $OutboxEntriesTable, OutboxEntry>,
      ),
      OutboxEntry,
      PrefetchHooks Function()
    >;
typedef $$SyncConflictsTableCreateCompanionBuilder =
    SyncConflictsCompanion Function({
      Value<int> id,
      required String entity,
      required String entityId,
      required String localPayload,
      required String serverPayload,
      required DateTime createdAt,
    });
typedef $$SyncConflictsTableUpdateCompanionBuilder =
    SyncConflictsCompanion Function({
      Value<int> id,
      Value<String> entity,
      Value<String> entityId,
      Value<String> localPayload,
      Value<String> serverPayload,
      Value<DateTime> createdAt,
    });

class $$SyncConflictsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableFilterComposer({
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

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPayload => $composableBuilder(
    column: $table.localPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverPayload => $composableBuilder(
    column: $table.serverPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncConflictsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableOrderingComposer({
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

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPayload => $composableBuilder(
    column: $table.localPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverPayload => $composableBuilder(
    column: $table.serverPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncConflictsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get localPayload => $composableBuilder(
    column: $table.localPayload,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverPayload => $composableBuilder(
    column: $table.serverPayload,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncConflictsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncConflictsTable,
          SyncConflict,
          $$SyncConflictsTableFilterComposer,
          $$SyncConflictsTableOrderingComposer,
          $$SyncConflictsTableAnnotationComposer,
          $$SyncConflictsTableCreateCompanionBuilder,
          $$SyncConflictsTableUpdateCompanionBuilder,
          (
            SyncConflict,
            BaseReferences<_$AppDatabase, $SyncConflictsTable, SyncConflict>,
          ),
          SyncConflict,
          PrefetchHooks Function()
        > {
  $$SyncConflictsTableTableManager(_$AppDatabase db, $SyncConflictsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> localPayload = const Value.absent(),
                Value<String> serverPayload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncConflictsCompanion(
                id: id,
                entity: entity,
                entityId: entityId,
                localPayload: localPayload,
                serverPayload: serverPayload,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String entity,
                required String entityId,
                required String localPayload,
                required String serverPayload,
                required DateTime createdAt,
              }) => SyncConflictsCompanion.insert(
                id: id,
                entity: entity,
                entityId: entityId,
                localPayload: localPayload,
                serverPayload: serverPayload,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncConflictsTable, SyncConflict>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncConflictsTable,
                    SyncConflict
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncConflictsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncConflictsTable,
      SyncConflict,
      $$SyncConflictsTableFilterComposer,
      $$SyncConflictsTableOrderingComposer,
      $$SyncConflictsTableAnnotationComposer,
      $$SyncConflictsTableCreateCompanionBuilder,
      $$SyncConflictsTableUpdateCompanionBuilder,
      (
        SyncConflict,
        BaseReferences<_$AppDatabase, $SyncConflictsTable, SyncConflict>,
      ),
      SyncConflict,
      PrefetchHooks Function()
    >;
typedef $$BerichteTableCreateCompanionBuilder = BerichteCompanion Function({
  Value<int> id,
  Value<String?> serverId,
  Value<String?> kundeId,
  required String kundeName,
  required String bereichName,
  Value<DateTime?> zeitraumVon,
  Value<DateTime?> zeitraumBis,
  required DateTime erstelltAm,
  required String daten,
});
typedef $$BerichteTableUpdateCompanionBuilder = BerichteCompanion Function({
  Value<int> id,
  Value<String?> serverId,
  Value<String?> kundeId,
  Value<String> kundeName,
  Value<String> bereichName,
  Value<DateTime?> zeitraumVon,
  Value<DateTime?> zeitraumBis,
  Value<DateTime> erstelltAm,
  Value<String> daten,
});

class $$BerichteTableFilterComposer
    extends Composer<_$AppDatabase, $BerichteTable> {
  $$BerichteTableFilterComposer({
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

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kundeId => $composableBuilder(
    column: $table.kundeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kundeName => $composableBuilder(
    column: $table.kundeName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bereichName => $composableBuilder(
    column: $table.bereichName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get zeitraumVon => $composableBuilder(
    column: $table.zeitraumVon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get zeitraumBis => $composableBuilder(
    column: $table.zeitraumBis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get erstelltAm => $composableBuilder(
    column: $table.erstelltAm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get daten => $composableBuilder(
    column: $table.daten,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BerichteTableOrderingComposer
    extends Composer<_$AppDatabase, $BerichteTable> {
  $$BerichteTableOrderingComposer({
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

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kundeId => $composableBuilder(
    column: $table.kundeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kundeName => $composableBuilder(
    column: $table.kundeName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bereichName => $composableBuilder(
    column: $table.bereichName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get zeitraumVon => $composableBuilder(
    column: $table.zeitraumVon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get zeitraumBis => $composableBuilder(
    column: $table.zeitraumBis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get erstelltAm => $composableBuilder(
    column: $table.erstelltAm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get daten => $composableBuilder(
    column: $table.daten,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BerichteTableAnnotationComposer
    extends Composer<_$AppDatabase, $BerichteTable> {
  $$BerichteTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get kundeId =>
      $composableBuilder(column: $table.kundeId, builder: (column) => column);

  GeneratedColumn<String> get kundeName =>
      $composableBuilder(column: $table.kundeName, builder: (column) => column);

  GeneratedColumn<String> get bereichName => $composableBuilder(
    column: $table.bereichName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get zeitraumVon => $composableBuilder(
    column: $table.zeitraumVon,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get zeitraumBis => $composableBuilder(
    column: $table.zeitraumBis,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get erstelltAm => $composableBuilder(
    column: $table.erstelltAm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get daten =>
      $composableBuilder(column: $table.daten, builder: (column) => column);
}

class $$BerichteTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BerichteTable,
          BerichtZeile,
          $$BerichteTableFilterComposer,
          $$BerichteTableOrderingComposer,
          $$BerichteTableAnnotationComposer,
          $$BerichteTableCreateCompanionBuilder,
          $$BerichteTableUpdateCompanionBuilder,
          (
            BerichtZeile,
            BaseReferences<_$AppDatabase, $BerichteTable, BerichtZeile>,
          ),
          BerichtZeile,
          PrefetchHooks Function()
        > {
  $$BerichteTableTableManager(_$AppDatabase db, $BerichteTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BerichteTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BerichteTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BerichteTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> kundeId = const Value.absent(),
                Value<String> kundeName = const Value.absent(),
                Value<String> bereichName = const Value.absent(),
                Value<DateTime?> zeitraumVon = const Value.absent(),
                Value<DateTime?> zeitraumBis = const Value.absent(),
                Value<DateTime> erstelltAm = const Value.absent(),
                Value<String> daten = const Value.absent(),
              }) => BerichteCompanion(
                id: id,
                serverId: serverId,
                kundeId: kundeId,
                kundeName: kundeName,
                bereichName: bereichName,
                zeitraumVon: zeitraumVon,
                zeitraumBis: zeitraumBis,
                erstelltAm: erstelltAm,
                daten: daten,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> kundeId = const Value.absent(),
                required String kundeName,
                required String bereichName,
                Value<DateTime?> zeitraumVon = const Value.absent(),
                Value<DateTime?> zeitraumBis = const Value.absent(),
                required DateTime erstelltAm,
                required String daten,
              }) => BerichteCompanion.insert(
                id: id,
                serverId: serverId,
                kundeId: kundeId,
                kundeName: kundeName,
                bereichName: bereichName,
                zeitraumVon: zeitraumVon,
                zeitraumBis: zeitraumBis,
                erstelltAm: erstelltAm,
                daten: daten,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BerichteTable, BerichtZeile>(table),
                  BaseReferences<_$AppDatabase, $BerichteTable, BerichtZeile>(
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

typedef $$BerichteTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BerichteTable,
      BerichtZeile,
      $$BerichteTableFilterComposer,
      $$BerichteTableOrderingComposer,
      $$BerichteTableAnnotationComposer,
      $$BerichteTableCreateCompanionBuilder,
      $$BerichteTableUpdateCompanionBuilder,
      (
        BerichtZeile,
        BaseReferences<_$AppDatabase, $BerichteTable, BerichtZeile>,
      ),
      BerichtZeile,
      PrefetchHooks Function()
    >;
typedef $$KomponentenFotosTableCreateCompanionBuilder =
    KomponentenFotosCompanion Function({
      Value<int> id,
      required String komponenteId,
      Value<String?> serverFotoId,
      Value<String?> clientFotoId,
      required String pfad,
      required String beschreibung,
      required String mimeTyp,
      required DateTime aufgenommenAm,
      Value<bool> geloescht,
    });
typedef $$KomponentenFotosTableUpdateCompanionBuilder =
    KomponentenFotosCompanion Function({
      Value<int> id,
      Value<String> komponenteId,
      Value<String?> serverFotoId,
      Value<String?> clientFotoId,
      Value<String> pfad,
      Value<String> beschreibung,
      Value<String> mimeTyp,
      Value<DateTime> aufgenommenAm,
      Value<bool> geloescht,
    });

class $$KomponentenFotosTableFilterComposer
    extends Composer<_$AppDatabase, $KomponentenFotosTable> {
  $$KomponentenFotosTableFilterComposer({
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

  ColumnFilters<String> get komponenteId => $composableBuilder(
    column: $table.komponenteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverFotoId => $composableBuilder(
    column: $table.serverFotoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientFotoId => $composableBuilder(
    column: $table.clientFotoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pfad => $composableBuilder(
    column: $table.pfad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get beschreibung => $composableBuilder(
    column: $table.beschreibung,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeTyp => $composableBuilder(
    column: $table.mimeTyp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get aufgenommenAm => $composableBuilder(
    column: $table.aufgenommenAm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get geloescht => $composableBuilder(
    column: $table.geloescht,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KomponentenFotosTableOrderingComposer
    extends Composer<_$AppDatabase, $KomponentenFotosTable> {
  $$KomponentenFotosTableOrderingComposer({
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

  ColumnOrderings<String> get komponenteId => $composableBuilder(
    column: $table.komponenteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverFotoId => $composableBuilder(
    column: $table.serverFotoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientFotoId => $composableBuilder(
    column: $table.clientFotoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pfad => $composableBuilder(
    column: $table.pfad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get beschreibung => $composableBuilder(
    column: $table.beschreibung,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeTyp => $composableBuilder(
    column: $table.mimeTyp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get aufgenommenAm => $composableBuilder(
    column: $table.aufgenommenAm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get geloescht => $composableBuilder(
    column: $table.geloescht,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KomponentenFotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $KomponentenFotosTable> {
  $$KomponentenFotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get komponenteId => $composableBuilder(
    column: $table.komponenteId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverFotoId => $composableBuilder(
    column: $table.serverFotoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get clientFotoId => $composableBuilder(
    column: $table.clientFotoId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pfad =>
      $composableBuilder(column: $table.pfad, builder: (column) => column);

  GeneratedColumn<String> get beschreibung => $composableBuilder(
    column: $table.beschreibung,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeTyp =>
      $composableBuilder(column: $table.mimeTyp, builder: (column) => column);

  GeneratedColumn<DateTime> get aufgenommenAm => $composableBuilder(
    column: $table.aufgenommenAm,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get geloescht =>
      $composableBuilder(column: $table.geloescht, builder: (column) => column);
}

class $$KomponentenFotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KomponentenFotosTable,
          KomponentenFotoZeile,
          $$KomponentenFotosTableFilterComposer,
          $$KomponentenFotosTableOrderingComposer,
          $$KomponentenFotosTableAnnotationComposer,
          $$KomponentenFotosTableCreateCompanionBuilder,
          $$KomponentenFotosTableUpdateCompanionBuilder,
          (
            KomponentenFotoZeile,
            BaseReferences<
              _$AppDatabase,
              $KomponentenFotosTable,
              KomponentenFotoZeile
            >,
          ),
          KomponentenFotoZeile,
          PrefetchHooks Function()
        > {
  $$KomponentenFotosTableTableManager(
    _$AppDatabase db,
    $KomponentenFotosTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KomponentenFotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KomponentenFotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KomponentenFotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> komponenteId = const Value.absent(),
                Value<String?> serverFotoId = const Value.absent(),
                Value<String?> clientFotoId = const Value.absent(),
                Value<String> pfad = const Value.absent(),
                Value<String> beschreibung = const Value.absent(),
                Value<String> mimeTyp = const Value.absent(),
                Value<DateTime> aufgenommenAm = const Value.absent(),
                Value<bool> geloescht = const Value.absent(),
              }) => KomponentenFotosCompanion(
                id: id,
                komponenteId: komponenteId,
                serverFotoId: serverFotoId,
                clientFotoId: clientFotoId,
                pfad: pfad,
                beschreibung: beschreibung,
                mimeTyp: mimeTyp,
                aufgenommenAm: aufgenommenAm,
                geloescht: geloescht,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String komponenteId,
                Value<String?> serverFotoId = const Value.absent(),
                Value<String?> clientFotoId = const Value.absent(),
                required String pfad,
                required String beschreibung,
                required String mimeTyp,
                required DateTime aufgenommenAm,
                Value<bool> geloescht = const Value.absent(),
              }) => KomponentenFotosCompanion.insert(
                id: id,
                komponenteId: komponenteId,
                serverFotoId: serverFotoId,
                clientFotoId: clientFotoId,
                pfad: pfad,
                beschreibung: beschreibung,
                mimeTyp: mimeTyp,
                aufgenommenAm: aufgenommenAm,
                geloescht: geloescht,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KomponentenFotosTable, KomponentenFotoZeile>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $KomponentenFotosTable,
                    KomponentenFotoZeile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KomponentenFotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KomponentenFotosTable,
      KomponentenFotoZeile,
      $$KomponentenFotosTableFilterComposer,
      $$KomponentenFotosTableOrderingComposer,
      $$KomponentenFotosTableAnnotationComposer,
      $$KomponentenFotosTableCreateCompanionBuilder,
      $$KomponentenFotosTableUpdateCompanionBuilder,
      (
        KomponentenFotoZeile,
        BaseReferences<
          _$AppDatabase,
          $KomponentenFotosTable,
          KomponentenFotoZeile
        >,
      ),
      KomponentenFotoZeile,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalMetaTableTableManager get localMeta =>
      $$LocalMetaTableTableManager(_db, _db.localMeta);
  $$OutboxEntriesTableTableManager get outboxEntries =>
      $$OutboxEntriesTableTableManager(_db, _db.outboxEntries);
  $$SyncConflictsTableTableManager get syncConflicts =>
      $$SyncConflictsTableTableManager(_db, _db.syncConflicts);
  $$BerichteTableTableManager get berichte =>
      $$BerichteTableTableManager(_db, _db.berichte);
  $$KomponentenFotosTableTableManager get komponentenFotos =>
      $$KomponentenFotosTableTableManager(_db, _db.komponentenFotos);
}
