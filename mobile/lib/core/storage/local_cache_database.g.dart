// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_cache_database.dart';

// ignore_for_file: type=lint
class $CacheScopesTable extends CacheScopes
    with TableInfo<$CacheScopesTable, CacheScope> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CacheScopesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _environmentMeta = const VerificationMeta(
    'environment',
  );
  @override
  late final GeneratedColumn<String> environment = GeneratedColumn<String>(
    'environment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeKeyMeta = const VerificationMeta(
    'scopeKey',
  );
  @override
  late final GeneratedColumn<String> scopeKey = GeneratedColumn<String>(
    'scope_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCountMeta = const VerificationMeta(
    'itemCount',
  );
  @override
  late final GeneratedColumn<int> itemCount = GeneratedColumn<int>(
    'item_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    environment,
    accountId,
    role,
    collection,
    scopeKey,
    syncedAt,
    itemCount,
    lastErrorCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cache_scopes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CacheScope> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('environment')) {
      context.handle(
        _environmentMeta,
        environment.isAcceptableOrUnknown(
          data['environment']!,
          _environmentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_environmentMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionMeta);
    }
    if (data.containsKey('scope_key')) {
      context.handle(
        _scopeKeyMeta,
        scopeKey.isAcceptableOrUnknown(data['scope_key']!, _scopeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeKeyMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    if (data.containsKey('item_count')) {
      context.handle(
        _itemCountMeta,
        itemCount.isAcceptableOrUnknown(data['item_count']!, _itemCountMeta),
      );
    } else if (isInserting) {
      context.missing(_itemCountMeta);
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CacheScope map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CacheScope(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      environment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}environment'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      scopeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_key'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
      itemCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_count'],
      )!,
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
    );
  }

  @override
  $CacheScopesTable createAlias(String alias) {
    return $CacheScopesTable(attachedDatabase, alias);
  }
}

class CacheScope extends DataClass implements Insertable<CacheScope> {
  final String id;
  final String environment;
  final String accountId;
  final String role;
  final String collection;
  final String scopeKey;
  final DateTime syncedAt;
  final int itemCount;
  final String? lastErrorCode;
  const CacheScope({
    required this.id,
    required this.environment,
    required this.accountId,
    required this.role,
    required this.collection,
    required this.scopeKey,
    required this.syncedAt,
    required this.itemCount,
    this.lastErrorCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['environment'] = Variable<String>(environment);
    map['account_id'] = Variable<String>(accountId);
    map['role'] = Variable<String>(role);
    map['collection'] = Variable<String>(collection);
    map['scope_key'] = Variable<String>(scopeKey);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    map['item_count'] = Variable<int>(itemCount);
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    return map;
  }

  CacheScopesCompanion toCompanion(bool nullToAbsent) {
    return CacheScopesCompanion(
      id: Value(id),
      environment: Value(environment),
      accountId: Value(accountId),
      role: Value(role),
      collection: Value(collection),
      scopeKey: Value(scopeKey),
      syncedAt: Value(syncedAt),
      itemCount: Value(itemCount),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
    );
  }

  factory CacheScope.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CacheScope(
      id: serializer.fromJson<String>(json['id']),
      environment: serializer.fromJson<String>(json['environment']),
      accountId: serializer.fromJson<String>(json['accountId']),
      role: serializer.fromJson<String>(json['role']),
      collection: serializer.fromJson<String>(json['collection']),
      scopeKey: serializer.fromJson<String>(json['scopeKey']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
      itemCount: serializer.fromJson<int>(json['itemCount']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'environment': serializer.toJson<String>(environment),
      'accountId': serializer.toJson<String>(accountId),
      'role': serializer.toJson<String>(role),
      'collection': serializer.toJson<String>(collection),
      'scopeKey': serializer.toJson<String>(scopeKey),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
      'itemCount': serializer.toJson<int>(itemCount),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
    };
  }

  CacheScope copyWith({
    String? id,
    String? environment,
    String? accountId,
    String? role,
    String? collection,
    String? scopeKey,
    DateTime? syncedAt,
    int? itemCount,
    Value<String?> lastErrorCode = const Value.absent(),
  }) => CacheScope(
    id: id ?? this.id,
    environment: environment ?? this.environment,
    accountId: accountId ?? this.accountId,
    role: role ?? this.role,
    collection: collection ?? this.collection,
    scopeKey: scopeKey ?? this.scopeKey,
    syncedAt: syncedAt ?? this.syncedAt,
    itemCount: itemCount ?? this.itemCount,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
  );
  CacheScope copyWithCompanion(CacheScopesCompanion data) {
    return CacheScope(
      id: data.id.present ? data.id.value : this.id,
      environment: data.environment.present
          ? data.environment.value
          : this.environment,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      role: data.role.present ? data.role.value : this.role,
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      scopeKey: data.scopeKey.present ? data.scopeKey.value : this.scopeKey,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      itemCount: data.itemCount.present ? data.itemCount.value : this.itemCount,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CacheScope(')
          ..write('id: $id, ')
          ..write('environment: $environment, ')
          ..write('accountId: $accountId, ')
          ..write('role: $role, ')
          ..write('collection: $collection, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('itemCount: $itemCount, ')
          ..write('lastErrorCode: $lastErrorCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    environment,
    accountId,
    role,
    collection,
    scopeKey,
    syncedAt,
    itemCount,
    lastErrorCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CacheScope &&
          other.id == this.id &&
          other.environment == this.environment &&
          other.accountId == this.accountId &&
          other.role == this.role &&
          other.collection == this.collection &&
          other.scopeKey == this.scopeKey &&
          other.syncedAt == this.syncedAt &&
          other.itemCount == this.itemCount &&
          other.lastErrorCode == this.lastErrorCode);
}

class CacheScopesCompanion extends UpdateCompanion<CacheScope> {
  final Value<String> id;
  final Value<String> environment;
  final Value<String> accountId;
  final Value<String> role;
  final Value<String> collection;
  final Value<String> scopeKey;
  final Value<DateTime> syncedAt;
  final Value<int> itemCount;
  final Value<String?> lastErrorCode;
  final Value<int> rowid;
  const CacheScopesCompanion({
    this.id = const Value.absent(),
    this.environment = const Value.absent(),
    this.accountId = const Value.absent(),
    this.role = const Value.absent(),
    this.collection = const Value.absent(),
    this.scopeKey = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.itemCount = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CacheScopesCompanion.insert({
    required String id,
    required String environment,
    required String accountId,
    required String role,
    required String collection,
    required String scopeKey,
    required DateTime syncedAt,
    required int itemCount,
    this.lastErrorCode = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       environment = Value(environment),
       accountId = Value(accountId),
       role = Value(role),
       collection = Value(collection),
       scopeKey = Value(scopeKey),
       syncedAt = Value(syncedAt),
       itemCount = Value(itemCount);
  static Insertable<CacheScope> custom({
    Expression<String>? id,
    Expression<String>? environment,
    Expression<String>? accountId,
    Expression<String>? role,
    Expression<String>? collection,
    Expression<String>? scopeKey,
    Expression<DateTime>? syncedAt,
    Expression<int>? itemCount,
    Expression<String>? lastErrorCode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (environment != null) 'environment': environment,
      if (accountId != null) 'account_id': accountId,
      if (role != null) 'role': role,
      if (collection != null) 'collection': collection,
      if (scopeKey != null) 'scope_key': scopeKey,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (itemCount != null) 'item_count': itemCount,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CacheScopesCompanion copyWith({
    Value<String>? id,
    Value<String>? environment,
    Value<String>? accountId,
    Value<String>? role,
    Value<String>? collection,
    Value<String>? scopeKey,
    Value<DateTime>? syncedAt,
    Value<int>? itemCount,
    Value<String?>? lastErrorCode,
    Value<int>? rowid,
  }) {
    return CacheScopesCompanion(
      id: id ?? this.id,
      environment: environment ?? this.environment,
      accountId: accountId ?? this.accountId,
      role: role ?? this.role,
      collection: collection ?? this.collection,
      scopeKey: scopeKey ?? this.scopeKey,
      syncedAt: syncedAt ?? this.syncedAt,
      itemCount: itemCount ?? this.itemCount,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (environment.present) {
      map['environment'] = Variable<String>(environment.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (scopeKey.present) {
      map['scope_key'] = Variable<String>(scopeKey.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (itemCount.present) {
      map['item_count'] = Variable<int>(itemCount.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CacheScopesCompanion(')
          ..write('id: $id, ')
          ..write('environment: $environment, ')
          ..write('accountId: $accountId, ')
          ..write('role: $role, ')
          ..write('collection: $collection, ')
          ..write('scopeKey: $scopeKey, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('itemCount: $itemCount, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedSnapshotsTable extends CachedSnapshots
    with TableInfo<$CachedSnapshotsTable, CachedSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeIdMeta = const VerificationMeta(
    'scopeId',
  );
  @override
  late final GeneratedColumn<String> scopeId = GeneratedColumn<String>(
    'scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cache_scopes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  @override
  List<GeneratedColumn> get $columns => [
    scopeId,
    itemId,
    sortOrder,
    payloadJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope_id')) {
      context.handle(
        _scopeIdMeta,
        scopeId.isAcceptableOrUnknown(data['scope_id']!, _scopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scopeId, itemId};
  @override
  CachedSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedSnapshot(
      scopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
    );
  }

  @override
  $CachedSnapshotsTable createAlias(String alias) {
    return $CachedSnapshotsTable(attachedDatabase, alias);
  }
}

class CachedSnapshot extends DataClass implements Insertable<CachedSnapshot> {
  final String scopeId;
  final String itemId;
  final int sortOrder;
  final String payloadJson;
  const CachedSnapshot({
    required this.scopeId,
    required this.itemId,
    required this.sortOrder,
    required this.payloadJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope_id'] = Variable<String>(scopeId);
    map['item_id'] = Variable<String>(itemId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['payload_json'] = Variable<String>(payloadJson);
    return map;
  }

  CachedSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return CachedSnapshotsCompanion(
      scopeId: Value(scopeId),
      itemId: Value(itemId),
      sortOrder: Value(sortOrder),
      payloadJson: Value(payloadJson),
    );
  }

  factory CachedSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedSnapshot(
      scopeId: serializer.fromJson<String>(json['scopeId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scopeId': serializer.toJson<String>(scopeId),
      'itemId': serializer.toJson<String>(itemId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'payloadJson': serializer.toJson<String>(payloadJson),
    };
  }

  CachedSnapshot copyWith({
    String? scopeId,
    String? itemId,
    int? sortOrder,
    String? payloadJson,
  }) => CachedSnapshot(
    scopeId: scopeId ?? this.scopeId,
    itemId: itemId ?? this.itemId,
    sortOrder: sortOrder ?? this.sortOrder,
    payloadJson: payloadJson ?? this.payloadJson,
  );
  CachedSnapshot copyWithCompanion(CachedSnapshotsCompanion data) {
    return CachedSnapshot(
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedSnapshot(')
          ..write('scopeId: $scopeId, ')
          ..write('itemId: $itemId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('payloadJson: $payloadJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scopeId, itemId, sortOrder, payloadJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedSnapshot &&
          other.scopeId == this.scopeId &&
          other.itemId == this.itemId &&
          other.sortOrder == this.sortOrder &&
          other.payloadJson == this.payloadJson);
}

class CachedSnapshotsCompanion extends UpdateCompanion<CachedSnapshot> {
  final Value<String> scopeId;
  final Value<String> itemId;
  final Value<int> sortOrder;
  final Value<String> payloadJson;
  final Value<int> rowid;
  const CachedSnapshotsCompanion({
    this.scopeId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedSnapshotsCompanion.insert({
    required String scopeId,
    required String itemId,
    required int sortOrder,
    required String payloadJson,
    this.rowid = const Value.absent(),
  }) : scopeId = Value(scopeId),
       itemId = Value(itemId),
       sortOrder = Value(sortOrder),
       payloadJson = Value(payloadJson);
  static Insertable<CachedSnapshot> custom({
    Expression<String>? scopeId,
    Expression<String>? itemId,
    Expression<int>? sortOrder,
    Expression<String>? payloadJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scopeId != null) 'scope_id': scopeId,
      if (itemId != null) 'item_id': itemId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedSnapshotsCompanion copyWith({
    Value<String>? scopeId,
    Value<String>? itemId,
    Value<int>? sortOrder,
    Value<String>? payloadJson,
    Value<int>? rowid,
  }) {
    return CachedSnapshotsCompanion(
      scopeId: scopeId ?? this.scopeId,
      itemId: itemId ?? this.itemId,
      sortOrder: sortOrder ?? this.sortOrder,
      payloadJson: payloadJson ?? this.payloadJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scopeId.present) {
      map['scope_id'] = Variable<String>(scopeId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedSnapshotsCompanion(')
          ..write('scopeId: $scopeId, ')
          ..write('itemId: $itemId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalCacheDatabase extends GeneratedDatabase {
  _$LocalCacheDatabase(QueryExecutor e) : super(e);
  $LocalCacheDatabaseManager get managers => $LocalCacheDatabaseManager(this);
  late final $CacheScopesTable cacheScopes = $CacheScopesTable(this);
  late final $CachedSnapshotsTable cachedSnapshots = $CachedSnapshotsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cacheScopes,
    cachedSnapshots,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cache_scopes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('cached_snapshots', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$CacheScopesTableCreateCompanionBuilder =
    CacheScopesCompanion Function({
      required String id,
      required String environment,
      required String accountId,
      required String role,
      required String collection,
      required String scopeKey,
      required DateTime syncedAt,
      required int itemCount,
      Value<String?> lastErrorCode,
      Value<int> rowid,
    });
typedef $$CacheScopesTableUpdateCompanionBuilder =
    CacheScopesCompanion Function({
      Value<String> id,
      Value<String> environment,
      Value<String> accountId,
      Value<String> role,
      Value<String> collection,
      Value<String> scopeKey,
      Value<DateTime> syncedAt,
      Value<int> itemCount,
      Value<String?> lastErrorCode,
      Value<int> rowid,
    });

final class $$CacheScopesTableReferences
    extends
        BaseReferences<_$LocalCacheDatabase, $CacheScopesTable, CacheScope> {
  $$CacheScopesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CachedSnapshotsTable, List<CachedSnapshot>>
  _cachedSnapshotsRefsTable(_$LocalCacheDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.cachedSnapshots,
        aliasName: 'cache_scopes__id__cached_snapshots__scope_id',
      );

  $$CachedSnapshotsTableProcessedTableManager get cachedSnapshotsRefs {
    final manager = $$CachedSnapshotsTableTableManager(
      $_db,
      $_db.cachedSnapshots,
    ).filter((f) => f.scopeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _cachedSnapshotsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CacheScopesTableFilterComposer
    extends Composer<_$LocalCacheDatabase, $CacheScopesTable> {
  $$CacheScopesTableFilterComposer({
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

  ColumnFilters<String> get environment => $composableBuilder(
    column: $table.environment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itemCount => $composableBuilder(
    column: $table.itemCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> cachedSnapshotsRefs(
    Expression<bool> Function($$CachedSnapshotsTableFilterComposer f) f,
  ) {
    final $$CachedSnapshotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cachedSnapshots,
      getReferencedColumn: (t) => t.scopeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CachedSnapshotsTableFilterComposer(
            $db: $db,
            $table: $db.cachedSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CacheScopesTableOrderingComposer
    extends Composer<_$LocalCacheDatabase, $CacheScopesTable> {
  $$CacheScopesTableOrderingComposer({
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

  ColumnOrderings<String> get environment => $composableBuilder(
    column: $table.environment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopeKey => $composableBuilder(
    column: $table.scopeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itemCount => $composableBuilder(
    column: $table.itemCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CacheScopesTableAnnotationComposer
    extends Composer<_$LocalCacheDatabase, $CacheScopesTable> {
  $$CacheScopesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get environment => $composableBuilder(
    column: $table.environment,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scopeKey =>
      $composableBuilder(column: $table.scopeKey, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get itemCount =>
      $composableBuilder(column: $table.itemCount, builder: (column) => column);

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );

  Expression<T> cachedSnapshotsRefs<T extends Object>(
    Expression<T> Function($$CachedSnapshotsTableAnnotationComposer a) f,
  ) {
    final $$CachedSnapshotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cachedSnapshots,
      getReferencedColumn: (t) => t.scopeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CachedSnapshotsTableAnnotationComposer(
            $db: $db,
            $table: $db.cachedSnapshots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CacheScopesTableTableManager
    extends
        RootTableManager<
          _$LocalCacheDatabase,
          $CacheScopesTable,
          CacheScope,
          $$CacheScopesTableFilterComposer,
          $$CacheScopesTableOrderingComposer,
          $$CacheScopesTableAnnotationComposer,
          $$CacheScopesTableCreateCompanionBuilder,
          $$CacheScopesTableUpdateCompanionBuilder,
          (CacheScope, $$CacheScopesTableReferences),
          CacheScope,
          PrefetchHooks Function({bool cachedSnapshotsRefs})
        > {
  $$CacheScopesTableTableManager(
    _$LocalCacheDatabase db,
    $CacheScopesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CacheScopesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CacheScopesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CacheScopesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> environment = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> collection = const Value.absent(),
                Value<String> scopeKey = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> itemCount = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CacheScopesCompanion(
                id: id,
                environment: environment,
                accountId: accountId,
                role: role,
                collection: collection,
                scopeKey: scopeKey,
                syncedAt: syncedAt,
                itemCount: itemCount,
                lastErrorCode: lastErrorCode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String environment,
                required String accountId,
                required String role,
                required String collection,
                required String scopeKey,
                required DateTime syncedAt,
                required int itemCount,
                Value<String?> lastErrorCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CacheScopesCompanion.insert(
                id: id,
                environment: environment,
                accountId: accountId,
                role: role,
                collection: collection,
                scopeKey: scopeKey,
                syncedAt: syncedAt,
                itemCount: itemCount,
                lastErrorCode: lastErrorCode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CacheScopesTable, CacheScope>(table),
                  $$CacheScopesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cachedSnapshotsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (cachedSnapshotsRefs) db.cachedSnapshots,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (cachedSnapshotsRefs)
                    await $_getPrefetchedDataByColumns<
                      CacheScope,
                      $CacheScopesTable,
                      CachedSnapshot,
                      $CachedSnapshotsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CacheScopesTableReferences
                          ._cachedSnapshotsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CacheScopesTableReferences(
                            db,
                            table,
                            p0,
                          ).cachedSnapshotsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'scope_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CacheScopesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalCacheDatabase,
      $CacheScopesTable,
      CacheScope,
      $$CacheScopesTableFilterComposer,
      $$CacheScopesTableOrderingComposer,
      $$CacheScopesTableAnnotationComposer,
      $$CacheScopesTableCreateCompanionBuilder,
      $$CacheScopesTableUpdateCompanionBuilder,
      (CacheScope, $$CacheScopesTableReferences),
      CacheScope,
      PrefetchHooks Function({bool cachedSnapshotsRefs})
    >;
typedef $$CachedSnapshotsTableCreateCompanionBuilder =
    CachedSnapshotsCompanion Function({
      required String scopeId,
      required String itemId,
      required int sortOrder,
      required String payloadJson,
      Value<int> rowid,
    });
typedef $$CachedSnapshotsTableUpdateCompanionBuilder =
    CachedSnapshotsCompanion Function({
      Value<String> scopeId,
      Value<String> itemId,
      Value<int> sortOrder,
      Value<String> payloadJson,
      Value<int> rowid,
    });

final class $$CachedSnapshotsTableReferences
    extends
        BaseReferences<
          _$LocalCacheDatabase,
          $CachedSnapshotsTable,
          CachedSnapshot
        > {
  $$CachedSnapshotsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CacheScopesTable _scopeIdTable(_$LocalCacheDatabase db) => db
      .cacheScopes
      .createAlias('cached_snapshots__scope_id__cache_scopes__id');

  $$CacheScopesTableProcessedTableManager get scopeId {
    final $_column = $_itemColumn<String>('scope_id')!;

    final manager = $$CacheScopesTableTableManager(
      $_db,
      $_db.cacheScopes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scopeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CachedSnapshotsTableFilterComposer
    extends Composer<_$LocalCacheDatabase, $CachedSnapshotsTable> {
  $$CachedSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  $$CacheScopesTableFilterComposer get scopeId {
    final $$CacheScopesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scopeId,
      referencedTable: $db.cacheScopes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CacheScopesTableFilterComposer(
            $db: $db,
            $table: $db.cacheScopes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CachedSnapshotsTableOrderingComposer
    extends Composer<_$LocalCacheDatabase, $CachedSnapshotsTable> {
  $$CachedSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$CacheScopesTableOrderingComposer get scopeId {
    final $$CacheScopesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scopeId,
      referencedTable: $db.cacheScopes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CacheScopesTableOrderingComposer(
            $db: $db,
            $table: $db.cacheScopes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CachedSnapshotsTableAnnotationComposer
    extends Composer<_$LocalCacheDatabase, $CachedSnapshotsTable> {
  $$CachedSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  $$CacheScopesTableAnnotationComposer get scopeId {
    final $$CacheScopesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scopeId,
      referencedTable: $db.cacheScopes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CacheScopesTableAnnotationComposer(
            $db: $db,
            $table: $db.cacheScopes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CachedSnapshotsTableTableManager
    extends
        RootTableManager<
          _$LocalCacheDatabase,
          $CachedSnapshotsTable,
          CachedSnapshot,
          $$CachedSnapshotsTableFilterComposer,
          $$CachedSnapshotsTableOrderingComposer,
          $$CachedSnapshotsTableAnnotationComposer,
          $$CachedSnapshotsTableCreateCompanionBuilder,
          $$CachedSnapshotsTableUpdateCompanionBuilder,
          (CachedSnapshot, $$CachedSnapshotsTableReferences),
          CachedSnapshot,
          PrefetchHooks Function({bool scopeId})
        > {
  $$CachedSnapshotsTableTableManager(
    _$LocalCacheDatabase db,
    $CachedSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scopeId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedSnapshotsCompanion(
                scopeId: scopeId,
                itemId: itemId,
                sortOrder: sortOrder,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scopeId,
                required String itemId,
                required int sortOrder,
                required String payloadJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedSnapshotsCompanion.insert(
                scopeId: scopeId,
                itemId: itemId,
                sortOrder: sortOrder,
                payloadJson: payloadJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedSnapshotsTable, CachedSnapshot>(table),
                  $$CachedSnapshotsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scopeId = false}) {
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
                    if (scopeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.scopeId,
                        referencedTable: $$CachedSnapshotsTableReferences
                            ._scopeIdTable(db),
                        referencedColumn: $$CachedSnapshotsTableReferences
                            ._scopeIdTable(db)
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

typedef $$CachedSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalCacheDatabase,
      $CachedSnapshotsTable,
      CachedSnapshot,
      $$CachedSnapshotsTableFilterComposer,
      $$CachedSnapshotsTableOrderingComposer,
      $$CachedSnapshotsTableAnnotationComposer,
      $$CachedSnapshotsTableCreateCompanionBuilder,
      $$CachedSnapshotsTableUpdateCompanionBuilder,
      (CachedSnapshot, $$CachedSnapshotsTableReferences),
      CachedSnapshot,
      PrefetchHooks Function({bool scopeId})
    >;

class $LocalCacheDatabaseManager {
  final _$LocalCacheDatabase _db;
  $LocalCacheDatabaseManager(this._db);
  $$CacheScopesTableTableManager get cacheScopes =>
      $$CacheScopesTableTableManager(_db, _db.cacheScopes);
  $$CachedSnapshotsTableTableManager get cachedSnapshots =>
      $$CachedSnapshotsTableTableManager(_db, _db.cachedSnapshots);
}
