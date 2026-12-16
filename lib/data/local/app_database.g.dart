// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UnitsOfMeasureTableTable extends UnitsOfMeasureTable
    with TableInfo<$UnitsOfMeasureTableTable, UnitOfMeasureRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnitsOfMeasureTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dimensionMeta = const VerificationMeta(
    'dimension',
  );
  @override
  late final GeneratedColumn<String> dimension = GeneratedColumn<String>(
    'dimension',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitCategoryMeta = const VerificationMeta(
    'unitCategory',
  );
  @override
  late final GeneratedColumn<String> unitCategory = GeneratedColumn<String>(
    'unit_category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PHYSICAL'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    code,
    name,
    dimension,
    unitCategory,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'units_of_measure';
  @override
  VerificationContext validateIntegrity(
    Insertable<UnitOfMeasureRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('dimension')) {
      context.handle(
        _dimensionMeta,
        dimension.isAcceptableOrUnknown(data['dimension']!, _dimensionMeta),
      );
    } else if (isInserting) {
      context.missing(_dimensionMeta);
    }
    if (data.containsKey('unit_category')) {
      context.handle(
        _unitCategoryMeta,
        unitCategory.isAcceptableOrUnknown(
          data['unit_category']!,
          _unitCategoryMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UnitOfMeasureRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UnitOfMeasureRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      dimension: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dimension'],
      )!,
      unitCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_category'],
      )!,
    );
  }

  @override
  $UnitsOfMeasureTableTable createAlias(String alias) {
    return $UnitsOfMeasureTableTable(attachedDatabase, alias);
  }
}

class UnitOfMeasureRow extends DataClass
    implements Insertable<UnitOfMeasureRow> {
  final String id;
  final String code;
  final String name;
  final String dimension;
  final String unitCategory;
  const UnitOfMeasureRow({
    required this.id,
    required this.code,
    required this.name,
    required this.dimension,
    required this.unitCategory,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['dimension'] = Variable<String>(dimension);
    map['unit_category'] = Variable<String>(unitCategory);
    return map;
  }

  UnitsOfMeasureTableCompanion toCompanion(bool nullToAbsent) {
    return UnitsOfMeasureTableCompanion(
      id: Value(id),
      code: Value(code),
      name: Value(name),
      dimension: Value(dimension),
      unitCategory: Value(unitCategory),
    );
  }

  factory UnitOfMeasureRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UnitOfMeasureRow(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      dimension: serializer.fromJson<String>(json['dimension']),
      unitCategory: serializer.fromJson<String>(json['unitCategory']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'dimension': serializer.toJson<String>(dimension),
      'unitCategory': serializer.toJson<String>(unitCategory),
    };
  }

  UnitOfMeasureRow copyWith({
    String? id,
    String? code,
    String? name,
    String? dimension,
    String? unitCategory,
  }) => UnitOfMeasureRow(
    id: id ?? this.id,
    code: code ?? this.code,
    name: name ?? this.name,
    dimension: dimension ?? this.dimension,
    unitCategory: unitCategory ?? this.unitCategory,
  );
  UnitOfMeasureRow copyWithCompanion(UnitsOfMeasureTableCompanion data) {
    return UnitOfMeasureRow(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      dimension: data.dimension.present ? data.dimension.value : this.dimension,
      unitCategory: data.unitCategory.present
          ? data.unitCategory.value
          : this.unitCategory,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UnitOfMeasureRow(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('dimension: $dimension, ')
          ..write('unitCategory: $unitCategory')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, name, dimension, unitCategory);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UnitOfMeasureRow &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.dimension == this.dimension &&
          other.unitCategory == this.unitCategory);
}

class UnitsOfMeasureTableCompanion extends UpdateCompanion<UnitOfMeasureRow> {
  final Value<String> id;
  final Value<String> code;
  final Value<String> name;
  final Value<String> dimension;
  final Value<String> unitCategory;
  final Value<int> rowid;
  const UnitsOfMeasureTableCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.dimension = const Value.absent(),
    this.unitCategory = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UnitsOfMeasureTableCompanion.insert({
    required String id,
    required String code,
    required String name,
    required String dimension,
    this.unitCategory = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       code = Value(code),
       name = Value(name),
       dimension = Value(dimension);
  static Insertable<UnitOfMeasureRow> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? dimension,
    Expression<String>? unitCategory,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (dimension != null) 'dimension': dimension,
      if (unitCategory != null) 'unit_category': unitCategory,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UnitsOfMeasureTableCompanion copyWith({
    Value<String>? id,
    Value<String>? code,
    Value<String>? name,
    Value<String>? dimension,
    Value<String>? unitCategory,
    Value<int>? rowid,
  }) {
    return UnitsOfMeasureTableCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      dimension: dimension ?? this.dimension,
      unitCategory: unitCategory ?? this.unitCategory,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (dimension.present) {
      map['dimension'] = Variable<String>(dimension.value);
    }
    if (unitCategory.present) {
      map['unit_category'] = Variable<String>(unitCategory.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnitsOfMeasureTableCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('dimension: $dimension, ')
          ..write('unitCategory: $unitCategory, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WorkspacesTableTable extends WorkspacesTable
    with TableInfo<$WorkspacesTableTable, WorkspaceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkspacesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('USD'),
  );
  static const VerificationMeta _operationalStateMeta = const VerificationMeta(
    'operationalState',
  );
  @override
  late final GeneratedColumn<String> operationalState = GeneratedColumn<String>(
    'operational_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ACTIVE'),
  );
  static const VerificationMeta _auditRetentionStateMeta =
      const VerificationMeta('auditRetentionState');
  @override
  late final GeneratedColumn<String> auditRetentionState =
      GeneratedColumn<String>(
        'audit_retention_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('RETAINED'),
      );
  static const VerificationMeta _localLifecycleStateMeta =
      const VerificationMeta('localLifecycleState');
  @override
  late final GeneratedColumn<String> localLifecycleState =
      GeneratedColumn<String>(
        'local_lifecycle_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('SYNCED_ACTIVE'),
      );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    code,
    currencyCode,
    operationalState,
    auditRetentionState,
    localLifecycleState,
    version,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workspaces';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkspaceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('operational_state')) {
      context.handle(
        _operationalStateMeta,
        operationalState.isAcceptableOrUnknown(
          data['operational_state']!,
          _operationalStateMeta,
        ),
      );
    }
    if (data.containsKey('audit_retention_state')) {
      context.handle(
        _auditRetentionStateMeta,
        auditRetentionState.isAcceptableOrUnknown(
          data['audit_retention_state']!,
          _auditRetentionStateMeta,
        ),
      );
    }
    if (data.containsKey('local_lifecycle_state')) {
      context.handle(
        _localLifecycleStateMeta,
        localLifecycleState.isAcceptableOrUnknown(
          data['local_lifecycle_state']!,
          _localLifecycleStateMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkspaceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkspaceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      operationalState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operational_state'],
      )!,
      auditRetentionState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_retention_state'],
      )!,
      localLifecycleState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_lifecycle_state'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $WorkspacesTableTable createAlias(String alias) {
    return $WorkspacesTableTable(attachedDatabase, alias);
  }
}

class WorkspaceRow extends DataClass implements Insertable<WorkspaceRow> {
  final String id;
  final String name;
  final String code;
  final String currencyCode;
  final String operationalState;
  final String auditRetentionState;
  final String localLifecycleState;
  final int version;
  final String createdAt;
  final String updatedAt;
  const WorkspaceRow({
    required this.id,
    required this.name,
    required this.code,
    required this.currencyCode,
    required this.operationalState,
    required this.auditRetentionState,
    required this.localLifecycleState,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['code'] = Variable<String>(code);
    map['currency_code'] = Variable<String>(currencyCode);
    map['operational_state'] = Variable<String>(operationalState);
    map['audit_retention_state'] = Variable<String>(auditRetentionState);
    map['local_lifecycle_state'] = Variable<String>(localLifecycleState);
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  WorkspacesTableCompanion toCompanion(bool nullToAbsent) {
    return WorkspacesTableCompanion(
      id: Value(id),
      name: Value(name),
      code: Value(code),
      currencyCode: Value(currencyCode),
      operationalState: Value(operationalState),
      auditRetentionState: Value(auditRetentionState),
      localLifecycleState: Value(localLifecycleState),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory WorkspaceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkspaceRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      code: serializer.fromJson<String>(json['code']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      operationalState: serializer.fromJson<String>(json['operationalState']),
      auditRetentionState: serializer.fromJson<String>(
        json['auditRetentionState'],
      ),
      localLifecycleState: serializer.fromJson<String>(
        json['localLifecycleState'],
      ),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'code': serializer.toJson<String>(code),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'operationalState': serializer.toJson<String>(operationalState),
      'auditRetentionState': serializer.toJson<String>(auditRetentionState),
      'localLifecycleState': serializer.toJson<String>(localLifecycleState),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  WorkspaceRow copyWith({
    String? id,
    String? name,
    String? code,
    String? currencyCode,
    String? operationalState,
    String? auditRetentionState,
    String? localLifecycleState,
    int? version,
    String? createdAt,
    String? updatedAt,
  }) => WorkspaceRow(
    id: id ?? this.id,
    name: name ?? this.name,
    code: code ?? this.code,
    currencyCode: currencyCode ?? this.currencyCode,
    operationalState: operationalState ?? this.operationalState,
    auditRetentionState: auditRetentionState ?? this.auditRetentionState,
    localLifecycleState: localLifecycleState ?? this.localLifecycleState,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  WorkspaceRow copyWithCompanion(WorkspacesTableCompanion data) {
    return WorkspaceRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      code: data.code.present ? data.code.value : this.code,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      operationalState: data.operationalState.present
          ? data.operationalState.value
          : this.operationalState,
      auditRetentionState: data.auditRetentionState.present
          ? data.auditRetentionState.value
          : this.auditRetentionState,
      localLifecycleState: data.localLifecycleState.present
          ? data.localLifecycleState.value
          : this.localLifecycleState,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('operationalState: $operationalState, ')
          ..write('auditRetentionState: $auditRetentionState, ')
          ..write('localLifecycleState: $localLifecycleState, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    code,
    currencyCode,
    operationalState,
    auditRetentionState,
    localLifecycleState,
    version,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkspaceRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.code == this.code &&
          other.currencyCode == this.currencyCode &&
          other.operationalState == this.operationalState &&
          other.auditRetentionState == this.auditRetentionState &&
          other.localLifecycleState == this.localLifecycleState &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class WorkspacesTableCompanion extends UpdateCompanion<WorkspaceRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> code;
  final Value<String> currencyCode;
  final Value<String> operationalState;
  final Value<String> auditRetentionState;
  final Value<String> localLifecycleState;
  final Value<int> version;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const WorkspacesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.code = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.operationalState = const Value.absent(),
    this.auditRetentionState = const Value.absent(),
    this.localLifecycleState = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkspacesTableCompanion.insert({
    required String id,
    required String name,
    required String code,
    this.currencyCode = const Value.absent(),
    this.operationalState = const Value.absent(),
    this.auditRetentionState = const Value.absent(),
    this.localLifecycleState = const Value.absent(),
    this.version = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       code = Value(code),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkspaceRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? code,
    Expression<String>? currencyCode,
    Expression<String>? operationalState,
    Expression<String>? auditRetentionState,
    Expression<String>? localLifecycleState,
    Expression<int>? version,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (code != null) 'code': code,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (operationalState != null) 'operational_state': operationalState,
      if (auditRetentionState != null)
        'audit_retention_state': auditRetentionState,
      if (localLifecycleState != null)
        'local_lifecycle_state': localLifecycleState,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkspacesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? code,
    Value<String>? currencyCode,
    Value<String>? operationalState,
    Value<String>? auditRetentionState,
    Value<String>? localLifecycleState,
    Value<int>? version,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return WorkspacesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      currencyCode: currencyCode ?? this.currencyCode,
      operationalState: operationalState ?? this.operationalState,
      auditRetentionState: auditRetentionState ?? this.auditRetentionState,
      localLifecycleState: localLifecycleState ?? this.localLifecycleState,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (operationalState.present) {
      map['operational_state'] = Variable<String>(operationalState.value);
    }
    if (auditRetentionState.present) {
      map['audit_retention_state'] = Variable<String>(
        auditRetentionState.value,
      );
    }
    if (localLifecycleState.present) {
      map['local_lifecycle_state'] = Variable<String>(
        localLifecycleState.value,
      );
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkspacesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('operationalState: $operationalState, ')
          ..write('auditRetentionState: $auditRetentionState, ')
          ..write('localLifecycleState: $localLifecycleState, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WarehousesTableTable extends WarehousesTable
    with TableInfo<$WarehousesTableTable, WarehouseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WarehousesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ACTIVE'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    code,
    name,
    address,
    status,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'warehouses';
  @override
  VerificationContext validateIntegrity(
    Insertable<WarehouseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workspaceId, code},
  ];
  @override
  WarehouseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WarehouseRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $WarehousesTableTable createAlias(String alias) {
    return $WarehousesTableTable(attachedDatabase, alias);
  }
}

class WarehouseRow extends DataClass implements Insertable<WarehouseRow> {
  final String id;
  final String workspaceId;
  final String code;
  final String name;
  final String address;
  final String status;
  final int version;
  final String updatedAt;
  const WarehouseRow({
    required this.id,
    required this.workspaceId,
    required this.code,
    required this.name,
    required this.address,
    required this.status,
    required this.version,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['address'] = Variable<String>(address);
    map['status'] = Variable<String>(status);
    map['version'] = Variable<int>(version);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  WarehousesTableCompanion toCompanion(bool nullToAbsent) {
    return WarehousesTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      code: Value(code),
      name: Value(name),
      address: Value(address),
      status: Value(status),
      version: Value(version),
      updatedAt: Value(updatedAt),
    );
  }

  factory WarehouseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WarehouseRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String>(json['address']),
      status: serializer.fromJson<String>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String>(address),
      'status': serializer.toJson<String>(status),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  WarehouseRow copyWith({
    String? id,
    String? workspaceId,
    String? code,
    String? name,
    String? address,
    String? status,
    int? version,
    String? updatedAt,
  }) => WarehouseRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    code: code ?? this.code,
    name: name ?? this.name,
    address: address ?? this.address,
    status: status ?? this.status,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  WarehouseRow copyWithCompanion(WarehousesTableCompanion data) {
    return WarehouseRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WarehouseRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    code,
    name,
    address,
    status,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WarehouseRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.code == this.code &&
          other.name == this.name &&
          other.address == this.address &&
          other.status == this.status &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class WarehousesTableCompanion extends UpdateCompanion<WarehouseRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> code;
  final Value<String> name;
  final Value<String> address;
  final Value<String> status;
  final Value<int> version;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const WarehousesTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WarehousesTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String code,
    required String name,
    this.address = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       code = Value(code),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<WarehouseRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? address,
    Expression<String>? status,
    Expression<int>? version,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WarehousesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? code,
    Value<String>? name,
    Value<String>? address,
    Value<String>? status,
    Value<int>? version,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return WarehousesTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      code: code ?? this.code,
      name: name ?? this.name,
      address: address ?? this.address,
      status: status ?? this.status,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WarehousesTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StorageLocationsTableTable extends StorageLocationsTable
    with TableInfo<$StorageLocationsTableTable, StorageLocationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StorageLocationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _warehouseIdMeta = const VerificationMeta(
    'warehouseId',
  );
  @override
  late final GeneratedColumn<String> warehouseId = GeneratedColumn<String>(
    'warehouse_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES warehouses (id)',
    ),
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneMeta = const VerificationMeta('zone');
  @override
  late final GeneratedColumn<String> zone = GeneratedColumn<String>(
    'zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('GENERAL'),
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ACTIVE'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    warehouseId,
    code,
    name,
    zone,
    latitude,
    longitude,
    status,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'storage_locations';
  @override
  VerificationContext validateIntegrity(
    Insertable<StorageLocationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('warehouse_id')) {
      context.handle(
        _warehouseIdMeta,
        warehouseId.isAcceptableOrUnknown(
          data['warehouse_id']!,
          _warehouseIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_warehouseIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('zone')) {
      context.handle(
        _zoneMeta,
        zone.isAcceptableOrUnknown(data['zone']!, _zoneMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workspaceId, code},
  ];
  @override
  StorageLocationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StorageLocationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      warehouseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}warehouse_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      zone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StorageLocationsTableTable createAlias(String alias) {
    return $StorageLocationsTableTable(attachedDatabase, alias);
  }
}

class StorageLocationRow extends DataClass
    implements Insertable<StorageLocationRow> {
  final String id;
  final String workspaceId;
  final String warehouseId;
  final String code;
  final String name;
  final String zone;
  final double? latitude;
  final double? longitude;
  final String status;
  final int version;
  final String updatedAt;
  const StorageLocationRow({
    required this.id,
    required this.workspaceId,
    required this.warehouseId,
    required this.code,
    required this.name,
    required this.zone,
    this.latitude,
    this.longitude,
    required this.status,
    required this.version,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['warehouse_id'] = Variable<String>(warehouseId);
    map['code'] = Variable<String>(code);
    map['name'] = Variable<String>(name);
    map['zone'] = Variable<String>(zone);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    map['status'] = Variable<String>(status);
    map['version'] = Variable<int>(version);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  StorageLocationsTableCompanion toCompanion(bool nullToAbsent) {
    return StorageLocationsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      warehouseId: Value(warehouseId),
      code: Value(code),
      name: Value(name),
      zone: Value(zone),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      status: Value(status),
      version: Value(version),
      updatedAt: Value(updatedAt),
    );
  }

  factory StorageLocationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StorageLocationRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      warehouseId: serializer.fromJson<String>(json['warehouseId']),
      code: serializer.fromJson<String>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      zone: serializer.fromJson<String>(json['zone']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      status: serializer.fromJson<String>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'warehouseId': serializer.toJson<String>(warehouseId),
      'code': serializer.toJson<String>(code),
      'name': serializer.toJson<String>(name),
      'zone': serializer.toJson<String>(zone),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'status': serializer.toJson<String>(status),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  StorageLocationRow copyWith({
    String? id,
    String? workspaceId,
    String? warehouseId,
    String? code,
    String? name,
    String? zone,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    String? status,
    int? version,
    String? updatedAt,
  }) => StorageLocationRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    warehouseId: warehouseId ?? this.warehouseId,
    code: code ?? this.code,
    name: name ?? this.name,
    zone: zone ?? this.zone,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    status: status ?? this.status,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StorageLocationRow copyWithCompanion(StorageLocationsTableCompanion data) {
    return StorageLocationRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      warehouseId: data.warehouseId.present
          ? data.warehouseId.value
          : this.warehouseId,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      zone: data.zone.present ? data.zone.value : this.zone,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StorageLocationRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('warehouseId: $warehouseId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('zone: $zone, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    warehouseId,
    code,
    name,
    zone,
    latitude,
    longitude,
    status,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StorageLocationRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.warehouseId == this.warehouseId &&
          other.code == this.code &&
          other.name == this.name &&
          other.zone == this.zone &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.status == this.status &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class StorageLocationsTableCompanion
    extends UpdateCompanion<StorageLocationRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> warehouseId;
  final Value<String> code;
  final Value<String> name;
  final Value<String> zone;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String> status;
  final Value<int> version;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const StorageLocationsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.warehouseId = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.zone = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StorageLocationsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String warehouseId,
    required String code,
    required String name,
    this.zone = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       warehouseId = Value(warehouseId),
       code = Value(code),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<StorageLocationRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? warehouseId,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? zone,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? status,
    Expression<int>? version,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (warehouseId != null) 'warehouse_id': warehouseId,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (zone != null) 'zone': zone,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StorageLocationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? warehouseId,
    Value<String>? code,
    Value<String>? name,
    Value<String>? zone,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String>? status,
    Value<int>? version,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return StorageLocationsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      warehouseId: warehouseId ?? this.warehouseId,
      code: code ?? this.code,
      name: name ?? this.name,
      zone: zone ?? this.zone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      status: status ?? this.status,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (warehouseId.present) {
      map['warehouse_id'] = Variable<String>(warehouseId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (zone.present) {
      map['zone'] = Variable<String>(zone.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StorageLocationsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('warehouseId: $warehouseId, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('zone: $zone, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomRolesTableTable extends CustomRolesTable
    with TableInfo<$CustomRolesTableTable, CustomRoleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomRolesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _permissionsJsonMeta = const VerificationMeta(
    'permissionsJson',
  );
  @override
  late final GeneratedColumn<String> permissionsJson = GeneratedColumn<String>(
    'permissions_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    description,
    permissionsJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_roles';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomRoleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('permissions_json')) {
      context.handle(
        _permissionsJsonMeta,
        permissionsJson.isAcceptableOrUnknown(
          data['permissions_json']!,
          _permissionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_permissionsJsonMeta);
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workspaceId, name},
  ];
  @override
  CustomRoleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomRoleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      permissionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permissions_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CustomRolesTableTable createAlias(String alias) {
    return $CustomRolesTableTable(attachedDatabase, alias);
  }
}

class CustomRoleRow extends DataClass implements Insertable<CustomRoleRow> {
  final String id;
  final String workspaceId;
  final String name;
  final String description;
  final String permissionsJson;
  final String createdAt;
  const CustomRoleRow({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.description,
    required this.permissionsJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['permissions_json'] = Variable<String>(permissionsJson);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  CustomRolesTableCompanion toCompanion(bool nullToAbsent) {
    return CustomRolesTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      description: Value(description),
      permissionsJson: Value(permissionsJson),
      createdAt: Value(createdAt),
    );
  }

  factory CustomRoleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomRoleRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      permissionsJson: serializer.fromJson<String>(json['permissionsJson']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'permissionsJson': serializer.toJson<String>(permissionsJson),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  CustomRoleRow copyWith({
    String? id,
    String? workspaceId,
    String? name,
    String? description,
    String? permissionsJson,
    String? createdAt,
  }) => CustomRoleRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    description: description ?? this.description,
    permissionsJson: permissionsJson ?? this.permissionsJson,
    createdAt: createdAt ?? this.createdAt,
  );
  CustomRoleRow copyWithCompanion(CustomRolesTableCompanion data) {
    return CustomRoleRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      permissionsJson: data.permissionsJson.present
          ? data.permissionsJson.value
          : this.permissionsJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomRoleRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    description,
    permissionsJson,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomRoleRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.description == this.description &&
          other.permissionsJson == this.permissionsJson &&
          other.createdAt == this.createdAt);
}

class CustomRolesTableCompanion extends UpdateCompanion<CustomRoleRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<String> description;
  final Value<String> permissionsJson;
  final Value<String> createdAt;
  final Value<int> rowid;
  const CustomRolesTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.permissionsJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomRolesTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    this.description = const Value.absent(),
    required String permissionsJson,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       permissionsJson = Value(permissionsJson),
       createdAt = Value(createdAt);
  static Insertable<CustomRoleRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? permissionsJson,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (permissionsJson != null) 'permissions_json': permissionsJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomRolesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<String>? description,
    Value<String>? permissionsJson,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return CustomRolesTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      description: description ?? this.description,
      permissionsJson: permissionsJson ?? this.permissionsJson,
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
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (permissionsJson.present) {
      map['permissions_json'] = Variable<String>(permissionsJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomRolesTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WorkspaceMembershipsTableTable extends WorkspaceMembershipsTable
    with TableInfo<$WorkspaceMembershipsTableTable, WorkspaceMembershipRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkspaceMembershipsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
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
  static const VerificationMeta _userDisplayNameMeta = const VerificationMeta(
    'userDisplayName',
  );
  @override
  late final GeneratedColumn<String> userDisplayName = GeneratedColumn<String>(
    'user_display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userEmailMeta = const VerificationMeta(
    'userEmail',
  );
  @override
  late final GeneratedColumn<String> userEmail = GeneratedColumn<String>(
    'user_email',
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
  static const VerificationMeta _customRoleNameMeta = const VerificationMeta(
    'customRoleName',
  );
  @override
  late final GeneratedColumn<String> customRoleName = GeneratedColumn<String>(
    'custom_role_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _joinedAtMeta = const VerificationMeta(
    'joinedAt',
  );
  @override
  late final GeneratedColumn<String> joinedAt = GeneratedColumn<String>(
    'joined_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revokedAtMeta = const VerificationMeta(
    'revokedAt',
  );
  @override
  late final GeneratedColumn<String> revokedAt = GeneratedColumn<String>(
    'revoked_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    userId,
    userDisplayName,
    userEmail,
    role,
    customRoleName,
    status,
    version,
    joinedAt,
    revokedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workspace_memberships';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkspaceMembershipRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('user_display_name')) {
      context.handle(
        _userDisplayNameMeta,
        userDisplayName.isAcceptableOrUnknown(
          data['user_display_name']!,
          _userDisplayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_userDisplayNameMeta);
    }
    if (data.containsKey('user_email')) {
      context.handle(
        _userEmailMeta,
        userEmail.isAcceptableOrUnknown(data['user_email']!, _userEmailMeta),
      );
    } else if (isInserting) {
      context.missing(_userEmailMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('custom_role_name')) {
      context.handle(
        _customRoleNameMeta,
        customRoleName.isAcceptableOrUnknown(
          data['custom_role_name']!,
          _customRoleNameMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('joined_at')) {
      context.handle(
        _joinedAtMeta,
        joinedAt.isAcceptableOrUnknown(data['joined_at']!, _joinedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_joinedAtMeta);
    }
    if (data.containsKey('revoked_at')) {
      context.handle(
        _revokedAtMeta,
        revokedAt.isAcceptableOrUnknown(data['revoked_at']!, _revokedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkspaceMembershipRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkspaceMembershipRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      userDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_display_name'],
      )!,
      userEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_email'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      customRoleName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_role_name'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      joinedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}joined_at'],
      )!,
      revokedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revoked_at'],
      ),
    );
  }

  @override
  $WorkspaceMembershipsTableTable createAlias(String alias) {
    return $WorkspaceMembershipsTableTable(attachedDatabase, alias);
  }
}

class WorkspaceMembershipRow extends DataClass
    implements Insertable<WorkspaceMembershipRow> {
  final String id;
  final String workspaceId;
  final String userId;
  final String userDisplayName;
  final String userEmail;
  final String role;
  final String? customRoleName;
  final String status;
  final int version;
  final String joinedAt;
  final String? revokedAt;
  const WorkspaceMembershipRow({
    required this.id,
    required this.workspaceId,
    required this.userId,
    required this.userDisplayName,
    required this.userEmail,
    required this.role,
    this.customRoleName,
    required this.status,
    required this.version,
    required this.joinedAt,
    this.revokedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['user_id'] = Variable<String>(userId);
    map['user_display_name'] = Variable<String>(userDisplayName);
    map['user_email'] = Variable<String>(userEmail);
    map['role'] = Variable<String>(role);
    if (!nullToAbsent || customRoleName != null) {
      map['custom_role_name'] = Variable<String>(customRoleName);
    }
    map['status'] = Variable<String>(status);
    map['version'] = Variable<int>(version);
    map['joined_at'] = Variable<String>(joinedAt);
    if (!nullToAbsent || revokedAt != null) {
      map['revoked_at'] = Variable<String>(revokedAt);
    }
    return map;
  }

  WorkspaceMembershipsTableCompanion toCompanion(bool nullToAbsent) {
    return WorkspaceMembershipsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      userId: Value(userId),
      userDisplayName: Value(userDisplayName),
      userEmail: Value(userEmail),
      role: Value(role),
      customRoleName: customRoleName == null && nullToAbsent
          ? const Value.absent()
          : Value(customRoleName),
      status: Value(status),
      version: Value(version),
      joinedAt: Value(joinedAt),
      revokedAt: revokedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(revokedAt),
    );
  }

  factory WorkspaceMembershipRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkspaceMembershipRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      userId: serializer.fromJson<String>(json['userId']),
      userDisplayName: serializer.fromJson<String>(json['userDisplayName']),
      userEmail: serializer.fromJson<String>(json['userEmail']),
      role: serializer.fromJson<String>(json['role']),
      customRoleName: serializer.fromJson<String?>(json['customRoleName']),
      status: serializer.fromJson<String>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      joinedAt: serializer.fromJson<String>(json['joinedAt']),
      revokedAt: serializer.fromJson<String?>(json['revokedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'userId': serializer.toJson<String>(userId),
      'userDisplayName': serializer.toJson<String>(userDisplayName),
      'userEmail': serializer.toJson<String>(userEmail),
      'role': serializer.toJson<String>(role),
      'customRoleName': serializer.toJson<String?>(customRoleName),
      'status': serializer.toJson<String>(status),
      'version': serializer.toJson<int>(version),
      'joinedAt': serializer.toJson<String>(joinedAt),
      'revokedAt': serializer.toJson<String?>(revokedAt),
    };
  }

  WorkspaceMembershipRow copyWith({
    String? id,
    String? workspaceId,
    String? userId,
    String? userDisplayName,
    String? userEmail,
    String? role,
    Value<String?> customRoleName = const Value.absent(),
    String? status,
    int? version,
    String? joinedAt,
    Value<String?> revokedAt = const Value.absent(),
  }) => WorkspaceMembershipRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    userId: userId ?? this.userId,
    userDisplayName: userDisplayName ?? this.userDisplayName,
    userEmail: userEmail ?? this.userEmail,
    role: role ?? this.role,
    customRoleName: customRoleName.present
        ? customRoleName.value
        : this.customRoleName,
    status: status ?? this.status,
    version: version ?? this.version,
    joinedAt: joinedAt ?? this.joinedAt,
    revokedAt: revokedAt.present ? revokedAt.value : this.revokedAt,
  );
  WorkspaceMembershipRow copyWithCompanion(
    WorkspaceMembershipsTableCompanion data,
  ) {
    return WorkspaceMembershipRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      userDisplayName: data.userDisplayName.present
          ? data.userDisplayName.value
          : this.userDisplayName,
      userEmail: data.userEmail.present ? data.userEmail.value : this.userEmail,
      role: data.role.present ? data.role.value : this.role,
      customRoleName: data.customRoleName.present
          ? data.customRoleName.value
          : this.customRoleName,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      joinedAt: data.joinedAt.present ? data.joinedAt.value : this.joinedAt,
      revokedAt: data.revokedAt.present ? data.revokedAt.value : this.revokedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceMembershipRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('userId: $userId, ')
          ..write('userDisplayName: $userDisplayName, ')
          ..write('userEmail: $userEmail, ')
          ..write('role: $role, ')
          ..write('customRoleName: $customRoleName, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('joinedAt: $joinedAt, ')
          ..write('revokedAt: $revokedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    userId,
    userDisplayName,
    userEmail,
    role,
    customRoleName,
    status,
    version,
    joinedAt,
    revokedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkspaceMembershipRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.userId == this.userId &&
          other.userDisplayName == this.userDisplayName &&
          other.userEmail == this.userEmail &&
          other.role == this.role &&
          other.customRoleName == this.customRoleName &&
          other.status == this.status &&
          other.version == this.version &&
          other.joinedAt == this.joinedAt &&
          other.revokedAt == this.revokedAt);
}

class WorkspaceMembershipsTableCompanion
    extends UpdateCompanion<WorkspaceMembershipRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> userId;
  final Value<String> userDisplayName;
  final Value<String> userEmail;
  final Value<String> role;
  final Value<String?> customRoleName;
  final Value<String> status;
  final Value<int> version;
  final Value<String> joinedAt;
  final Value<String?> revokedAt;
  final Value<int> rowid;
  const WorkspaceMembershipsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.userDisplayName = const Value.absent(),
    this.userEmail = const Value.absent(),
    this.role = const Value.absent(),
    this.customRoleName = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.joinedAt = const Value.absent(),
    this.revokedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkspaceMembershipsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String userId,
    required String userDisplayName,
    required String userEmail,
    required String role,
    this.customRoleName = const Value.absent(),
    required String status,
    this.version = const Value.absent(),
    required String joinedAt,
    this.revokedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       userId = Value(userId),
       userDisplayName = Value(userDisplayName),
       userEmail = Value(userEmail),
       role = Value(role),
       status = Value(status),
       joinedAt = Value(joinedAt);
  static Insertable<WorkspaceMembershipRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? userId,
    Expression<String>? userDisplayName,
    Expression<String>? userEmail,
    Expression<String>? role,
    Expression<String>? customRoleName,
    Expression<String>? status,
    Expression<int>? version,
    Expression<String>? joinedAt,
    Expression<String>? revokedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (userId != null) 'user_id': userId,
      if (userDisplayName != null) 'user_display_name': userDisplayName,
      if (userEmail != null) 'user_email': userEmail,
      if (role != null) 'role': role,
      if (customRoleName != null) 'custom_role_name': customRoleName,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (joinedAt != null) 'joined_at': joinedAt,
      if (revokedAt != null) 'revoked_at': revokedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkspaceMembershipsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? userId,
    Value<String>? userDisplayName,
    Value<String>? userEmail,
    Value<String>? role,
    Value<String?>? customRoleName,
    Value<String>? status,
    Value<int>? version,
    Value<String>? joinedAt,
    Value<String?>? revokedAt,
    Value<int>? rowid,
  }) {
    return WorkspaceMembershipsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      userId: userId ?? this.userId,
      userDisplayName: userDisplayName ?? this.userDisplayName,
      userEmail: userEmail ?? this.userEmail,
      role: role ?? this.role,
      customRoleName: customRoleName ?? this.customRoleName,
      status: status ?? this.status,
      version: version ?? this.version,
      joinedAt: joinedAt ?? this.joinedAt,
      revokedAt: revokedAt ?? this.revokedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (userDisplayName.present) {
      map['user_display_name'] = Variable<String>(userDisplayName.value);
    }
    if (userEmail.present) {
      map['user_email'] = Variable<String>(userEmail.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (customRoleName.present) {
      map['custom_role_name'] = Variable<String>(customRoleName.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (joinedAt.present) {
      map['joined_at'] = Variable<String>(joinedAt.value);
    }
    if (revokedAt.present) {
      map['revoked_at'] = Variable<String>(revokedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceMembershipsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('userId: $userId, ')
          ..write('userDisplayName: $userDisplayName, ')
          ..write('userEmail: $userEmail, ')
          ..write('role: $role, ')
          ..write('customRoleName: $customRoleName, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('joinedAt: $joinedAt, ')
          ..write('revokedAt: $revokedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTableTable extends CategoriesTable
    with TableInfo<$CategoriesTableTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    description,
    isArchived,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workspaceId, name},
  ];
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CategoriesTableTable createAlias(String alias) {
    return $CategoriesTableTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String id;
  final String workspaceId;
  final String name;
  final String description;
  final bool isArchived;
  final int version;
  final String updatedAt;
  const CategoryRow({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.description,
    required this.isArchived,
    required this.version,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['is_archived'] = Variable<bool>(isArchived);
    map['version'] = Variable<int>(version);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  CategoriesTableCompanion toCompanion(bool nullToAbsent) {
    return CategoriesTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      description: Value(description),
      isArchived: Value(isArchived),
      version: Value(version),
      updatedAt: Value(updatedAt),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'isArchived': serializer.toJson<bool>(isArchived),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? workspaceId,
    String? name,
    String? description,
    bool? isArchived,
    int? version,
    String? updatedAt,
  }) => CategoryRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    description: description ?? this.description,
    isArchived: isArchived ?? this.isArchived,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CategoryRow copyWithCompanion(CategoriesTableCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('isArchived: $isArchived, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    description,
    isArchived,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.description == this.description &&
          other.isArchived == this.isArchived &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class CategoriesTableCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<String> description;
  final Value<bool> isArchived;
  final Value<int> version;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const CategoriesTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    this.description = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.version = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<bool>? isArchived,
    Expression<int>? version,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (isArchived != null) 'is_archived': isArchived,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<String>? description,
    Value<bool>? isArchived,
    Value<int>? version,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return CategoriesTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      description: description ?? this.description,
      isArchived: isArchived ?? this.isArchived,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('isArchived: $isArchived, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductsTableTable extends ProductsTable
    with TableInfo<$ProductsTableTable, ProductRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _primaryBarcodeMeta = const VerificationMeta(
    'primaryBarcode',
  );
  @override
  late final GeneratedColumn<String> primaryBarcode = GeneratedColumn<String>(
    'primary_barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseUomIdMeta = const VerificationMeta(
    'baseUomId',
  );
  @override
  late final GeneratedColumn<String> baseUomId = GeneratedColumn<String>(
    'base_uom_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUomCodeMeta = const VerificationMeta(
    'baseUomCode',
  );
  @override
  late final GeneratedColumn<String> baseUomCode = GeneratedColumn<String>(
    'base_uom_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseDimensionMeta = const VerificationMeta(
    'baseDimension',
  );
  @override
  late final GeneratedColumn<String> baseDimension = GeneratedColumn<String>(
    'base_dimension',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBatchTrackedMeta = const VerificationMeta(
    'isBatchTracked',
  );
  @override
  late final GeneratedColumn<bool> isBatchTracked = GeneratedColumn<bool>(
    'is_batch_tracked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_batch_tracked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _allowFractionalMeta = const VerificationMeta(
    'allowFractional',
  );
  @override
  late final GeneratedColumn<bool> allowFractional = GeneratedColumn<bool>(
    'allow_fractional',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_fractional" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _maxDecimalPlacesMeta = const VerificationMeta(
    'maxDecimalPlaces',
  );
  @override
  late final GeneratedColumn<int> maxDecimalPlaces = GeneratedColumn<int>(
    'max_decimal_places',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lowStockThresholdScaledMeta =
      const VerificationMeta('lowStockThresholdScaled');
  @override
  late final GeneratedColumn<int> lowStockThresholdScaled =
      GeneratedColumn<int>(
        'low_stock_threshold_scaled',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(10000000),
      );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    categoryId,
    sku,
    name,
    primaryBarcode,
    baseUomId,
    baseUomCode,
    baseDimension,
    isBatchTracked,
    allowFractional,
    maxDecimalPlaces,
    lowStockThresholdScaled,
    isArchived,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'products';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('primary_barcode')) {
      context.handle(
        _primaryBarcodeMeta,
        primaryBarcode.isAcceptableOrUnknown(
          data['primary_barcode']!,
          _primaryBarcodeMeta,
        ),
      );
    }
    if (data.containsKey('base_uom_id')) {
      context.handle(
        _baseUomIdMeta,
        baseUomId.isAcceptableOrUnknown(data['base_uom_id']!, _baseUomIdMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUomIdMeta);
    }
    if (data.containsKey('base_uom_code')) {
      context.handle(
        _baseUomCodeMeta,
        baseUomCode.isAcceptableOrUnknown(
          data['base_uom_code']!,
          _baseUomCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseUomCodeMeta);
    }
    if (data.containsKey('base_dimension')) {
      context.handle(
        _baseDimensionMeta,
        baseDimension.isAcceptableOrUnknown(
          data['base_dimension']!,
          _baseDimensionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseDimensionMeta);
    }
    if (data.containsKey('is_batch_tracked')) {
      context.handle(
        _isBatchTrackedMeta,
        isBatchTracked.isAcceptableOrUnknown(
          data['is_batch_tracked']!,
          _isBatchTrackedMeta,
        ),
      );
    }
    if (data.containsKey('allow_fractional')) {
      context.handle(
        _allowFractionalMeta,
        allowFractional.isAcceptableOrUnknown(
          data['allow_fractional']!,
          _allowFractionalMeta,
        ),
      );
    }
    if (data.containsKey('max_decimal_places')) {
      context.handle(
        _maxDecimalPlacesMeta,
        maxDecimalPlaces.isAcceptableOrUnknown(
          data['max_decimal_places']!,
          _maxDecimalPlacesMeta,
        ),
      );
    }
    if (data.containsKey('low_stock_threshold_scaled')) {
      context.handle(
        _lowStockThresholdScaledMeta,
        lowStockThresholdScaled.isAcceptableOrUnknown(
          data['low_stock_threshold_scaled']!,
          _lowStockThresholdScaledMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workspaceId, sku},
  ];
  @override
  ProductRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      primaryBarcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_barcode'],
      ),
      baseUomId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_uom_id'],
      )!,
      baseUomCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_uom_code'],
      )!,
      baseDimension: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_dimension'],
      )!,
      isBatchTracked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_batch_tracked'],
      )!,
      allowFractional: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_fractional'],
      )!,
      maxDecimalPlaces: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_decimal_places'],
      )!,
      lowStockThresholdScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}low_stock_threshold_scaled'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProductsTableTable createAlias(String alias) {
    return $ProductsTableTable(attachedDatabase, alias);
  }
}

class ProductRow extends DataClass implements Insertable<ProductRow> {
  final String id;
  final String workspaceId;
  final String? categoryId;
  final String sku;
  final String name;
  final String? primaryBarcode;
  final String baseUomId;
  final String baseUomCode;
  final String baseDimension;
  final bool isBatchTracked;
  final bool allowFractional;
  final int maxDecimalPlaces;
  final int lowStockThresholdScaled;
  final bool isArchived;
  final int version;
  final String updatedAt;
  const ProductRow({
    required this.id,
    required this.workspaceId,
    this.categoryId,
    required this.sku,
    required this.name,
    this.primaryBarcode,
    required this.baseUomId,
    required this.baseUomCode,
    required this.baseDimension,
    required this.isBatchTracked,
    required this.allowFractional,
    required this.maxDecimalPlaces,
    required this.lowStockThresholdScaled,
    required this.isArchived,
    required this.version,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['sku'] = Variable<String>(sku);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || primaryBarcode != null) {
      map['primary_barcode'] = Variable<String>(primaryBarcode);
    }
    map['base_uom_id'] = Variable<String>(baseUomId);
    map['base_uom_code'] = Variable<String>(baseUomCode);
    map['base_dimension'] = Variable<String>(baseDimension);
    map['is_batch_tracked'] = Variable<bool>(isBatchTracked);
    map['allow_fractional'] = Variable<bool>(allowFractional);
    map['max_decimal_places'] = Variable<int>(maxDecimalPlaces);
    map['low_stock_threshold_scaled'] = Variable<int>(lowStockThresholdScaled);
    map['is_archived'] = Variable<bool>(isArchived);
    map['version'] = Variable<int>(version);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  ProductsTableCompanion toCompanion(bool nullToAbsent) {
    return ProductsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      sku: Value(sku),
      name: Value(name),
      primaryBarcode: primaryBarcode == null && nullToAbsent
          ? const Value.absent()
          : Value(primaryBarcode),
      baseUomId: Value(baseUomId),
      baseUomCode: Value(baseUomCode),
      baseDimension: Value(baseDimension),
      isBatchTracked: Value(isBatchTracked),
      allowFractional: Value(allowFractional),
      maxDecimalPlaces: Value(maxDecimalPlaces),
      lowStockThresholdScaled: Value(lowStockThresholdScaled),
      isArchived: Value(isArchived),
      version: Value(version),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProductRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      sku: serializer.fromJson<String>(json['sku']),
      name: serializer.fromJson<String>(json['name']),
      primaryBarcode: serializer.fromJson<String?>(json['primaryBarcode']),
      baseUomId: serializer.fromJson<String>(json['baseUomId']),
      baseUomCode: serializer.fromJson<String>(json['baseUomCode']),
      baseDimension: serializer.fromJson<String>(json['baseDimension']),
      isBatchTracked: serializer.fromJson<bool>(json['isBatchTracked']),
      allowFractional: serializer.fromJson<bool>(json['allowFractional']),
      maxDecimalPlaces: serializer.fromJson<int>(json['maxDecimalPlaces']),
      lowStockThresholdScaled: serializer.fromJson<int>(
        json['lowStockThresholdScaled'],
      ),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'sku': serializer.toJson<String>(sku),
      'name': serializer.toJson<String>(name),
      'primaryBarcode': serializer.toJson<String?>(primaryBarcode),
      'baseUomId': serializer.toJson<String>(baseUomId),
      'baseUomCode': serializer.toJson<String>(baseUomCode),
      'baseDimension': serializer.toJson<String>(baseDimension),
      'isBatchTracked': serializer.toJson<bool>(isBatchTracked),
      'allowFractional': serializer.toJson<bool>(allowFractional),
      'maxDecimalPlaces': serializer.toJson<int>(maxDecimalPlaces),
      'lowStockThresholdScaled': serializer.toJson<int>(
        lowStockThresholdScaled,
      ),
      'isArchived': serializer.toJson<bool>(isArchived),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  ProductRow copyWith({
    String? id,
    String? workspaceId,
    Value<String?> categoryId = const Value.absent(),
    String? sku,
    String? name,
    Value<String?> primaryBarcode = const Value.absent(),
    String? baseUomId,
    String? baseUomCode,
    String? baseDimension,
    bool? isBatchTracked,
    bool? allowFractional,
    int? maxDecimalPlaces,
    int? lowStockThresholdScaled,
    bool? isArchived,
    int? version,
    String? updatedAt,
  }) => ProductRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    sku: sku ?? this.sku,
    name: name ?? this.name,
    primaryBarcode: primaryBarcode.present
        ? primaryBarcode.value
        : this.primaryBarcode,
    baseUomId: baseUomId ?? this.baseUomId,
    baseUomCode: baseUomCode ?? this.baseUomCode,
    baseDimension: baseDimension ?? this.baseDimension,
    isBatchTracked: isBatchTracked ?? this.isBatchTracked,
    allowFractional: allowFractional ?? this.allowFractional,
    maxDecimalPlaces: maxDecimalPlaces ?? this.maxDecimalPlaces,
    lowStockThresholdScaled:
        lowStockThresholdScaled ?? this.lowStockThresholdScaled,
    isArchived: isArchived ?? this.isArchived,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProductRow copyWithCompanion(ProductsTableCompanion data) {
    return ProductRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      sku: data.sku.present ? data.sku.value : this.sku,
      name: data.name.present ? data.name.value : this.name,
      primaryBarcode: data.primaryBarcode.present
          ? data.primaryBarcode.value
          : this.primaryBarcode,
      baseUomId: data.baseUomId.present ? data.baseUomId.value : this.baseUomId,
      baseUomCode: data.baseUomCode.present
          ? data.baseUomCode.value
          : this.baseUomCode,
      baseDimension: data.baseDimension.present
          ? data.baseDimension.value
          : this.baseDimension,
      isBatchTracked: data.isBatchTracked.present
          ? data.isBatchTracked.value
          : this.isBatchTracked,
      allowFractional: data.allowFractional.present
          ? data.allowFractional.value
          : this.allowFractional,
      maxDecimalPlaces: data.maxDecimalPlaces.present
          ? data.maxDecimalPlaces.value
          : this.maxDecimalPlaces,
      lowStockThresholdScaled: data.lowStockThresholdScaled.present
          ? data.lowStockThresholdScaled.value
          : this.lowStockThresholdScaled,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('categoryId: $categoryId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('primaryBarcode: $primaryBarcode, ')
          ..write('baseUomId: $baseUomId, ')
          ..write('baseUomCode: $baseUomCode, ')
          ..write('baseDimension: $baseDimension, ')
          ..write('isBatchTracked: $isBatchTracked, ')
          ..write('allowFractional: $allowFractional, ')
          ..write('maxDecimalPlaces: $maxDecimalPlaces, ')
          ..write('lowStockThresholdScaled: $lowStockThresholdScaled, ')
          ..write('isArchived: $isArchived, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    categoryId,
    sku,
    name,
    primaryBarcode,
    baseUomId,
    baseUomCode,
    baseDimension,
    isBatchTracked,
    allowFractional,
    maxDecimalPlaces,
    lowStockThresholdScaled,
    isArchived,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.categoryId == this.categoryId &&
          other.sku == this.sku &&
          other.name == this.name &&
          other.primaryBarcode == this.primaryBarcode &&
          other.baseUomId == this.baseUomId &&
          other.baseUomCode == this.baseUomCode &&
          other.baseDimension == this.baseDimension &&
          other.isBatchTracked == this.isBatchTracked &&
          other.allowFractional == this.allowFractional &&
          other.maxDecimalPlaces == this.maxDecimalPlaces &&
          other.lowStockThresholdScaled == this.lowStockThresholdScaled &&
          other.isArchived == this.isArchived &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class ProductsTableCompanion extends UpdateCompanion<ProductRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String?> categoryId;
  final Value<String> sku;
  final Value<String> name;
  final Value<String?> primaryBarcode;
  final Value<String> baseUomId;
  final Value<String> baseUomCode;
  final Value<String> baseDimension;
  final Value<bool> isBatchTracked;
  final Value<bool> allowFractional;
  final Value<int> maxDecimalPlaces;
  final Value<int> lowStockThresholdScaled;
  final Value<bool> isArchived;
  final Value<int> version;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const ProductsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.sku = const Value.absent(),
    this.name = const Value.absent(),
    this.primaryBarcode = const Value.absent(),
    this.baseUomId = const Value.absent(),
    this.baseUomCode = const Value.absent(),
    this.baseDimension = const Value.absent(),
    this.isBatchTracked = const Value.absent(),
    this.allowFractional = const Value.absent(),
    this.maxDecimalPlaces = const Value.absent(),
    this.lowStockThresholdScaled = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductsTableCompanion.insert({
    required String id,
    required String workspaceId,
    this.categoryId = const Value.absent(),
    required String sku,
    required String name,
    this.primaryBarcode = const Value.absent(),
    required String baseUomId,
    required String baseUomCode,
    required String baseDimension,
    this.isBatchTracked = const Value.absent(),
    this.allowFractional = const Value.absent(),
    this.maxDecimalPlaces = const Value.absent(),
    this.lowStockThresholdScaled = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.version = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       sku = Value(sku),
       name = Value(name),
       baseUomId = Value(baseUomId),
       baseUomCode = Value(baseUomCode),
       baseDimension = Value(baseDimension),
       updatedAt = Value(updatedAt);
  static Insertable<ProductRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? categoryId,
    Expression<String>? sku,
    Expression<String>? name,
    Expression<String>? primaryBarcode,
    Expression<String>? baseUomId,
    Expression<String>? baseUomCode,
    Expression<String>? baseDimension,
    Expression<bool>? isBatchTracked,
    Expression<bool>? allowFractional,
    Expression<int>? maxDecimalPlaces,
    Expression<int>? lowStockThresholdScaled,
    Expression<bool>? isArchived,
    Expression<int>? version,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (categoryId != null) 'category_id': categoryId,
      if (sku != null) 'sku': sku,
      if (name != null) 'name': name,
      if (primaryBarcode != null) 'primary_barcode': primaryBarcode,
      if (baseUomId != null) 'base_uom_id': baseUomId,
      if (baseUomCode != null) 'base_uom_code': baseUomCode,
      if (baseDimension != null) 'base_dimension': baseDimension,
      if (isBatchTracked != null) 'is_batch_tracked': isBatchTracked,
      if (allowFractional != null) 'allow_fractional': allowFractional,
      if (maxDecimalPlaces != null) 'max_decimal_places': maxDecimalPlaces,
      if (lowStockThresholdScaled != null)
        'low_stock_threshold_scaled': lowStockThresholdScaled,
      if (isArchived != null) 'is_archived': isArchived,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String?>? categoryId,
    Value<String>? sku,
    Value<String>? name,
    Value<String?>? primaryBarcode,
    Value<String>? baseUomId,
    Value<String>? baseUomCode,
    Value<String>? baseDimension,
    Value<bool>? isBatchTracked,
    Value<bool>? allowFractional,
    Value<int>? maxDecimalPlaces,
    Value<int>? lowStockThresholdScaled,
    Value<bool>? isArchived,
    Value<int>? version,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return ProductsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      categoryId: categoryId ?? this.categoryId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      primaryBarcode: primaryBarcode ?? this.primaryBarcode,
      baseUomId: baseUomId ?? this.baseUomId,
      baseUomCode: baseUomCode ?? this.baseUomCode,
      baseDimension: baseDimension ?? this.baseDimension,
      isBatchTracked: isBatchTracked ?? this.isBatchTracked,
      allowFractional: allowFractional ?? this.allowFractional,
      maxDecimalPlaces: maxDecimalPlaces ?? this.maxDecimalPlaces,
      lowStockThresholdScaled:
          lowStockThresholdScaled ?? this.lowStockThresholdScaled,
      isArchived: isArchived ?? this.isArchived,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (primaryBarcode.present) {
      map['primary_barcode'] = Variable<String>(primaryBarcode.value);
    }
    if (baseUomId.present) {
      map['base_uom_id'] = Variable<String>(baseUomId.value);
    }
    if (baseUomCode.present) {
      map['base_uom_code'] = Variable<String>(baseUomCode.value);
    }
    if (baseDimension.present) {
      map['base_dimension'] = Variable<String>(baseDimension.value);
    }
    if (isBatchTracked.present) {
      map['is_batch_tracked'] = Variable<bool>(isBatchTracked.value);
    }
    if (allowFractional.present) {
      map['allow_fractional'] = Variable<bool>(allowFractional.value);
    }
    if (maxDecimalPlaces.present) {
      map['max_decimal_places'] = Variable<int>(maxDecimalPlaces.value);
    }
    if (lowStockThresholdScaled.present) {
      map['low_stock_threshold_scaled'] = Variable<int>(
        lowStockThresholdScaled.value,
      );
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('categoryId: $categoryId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('primaryBarcode: $primaryBarcode, ')
          ..write('baseUomId: $baseUomId, ')
          ..write('baseUomCode: $baseUomCode, ')
          ..write('baseDimension: $baseDimension, ')
          ..write('isBatchTracked: $isBatchTracked, ')
          ..write('allowFractional: $allowFractional, ')
          ..write('maxDecimalPlaces: $maxDecimalPlaces, ')
          ..write('lowStockThresholdScaled: $lowStockThresholdScaled, ')
          ..write('isArchived: $isArchived, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductPackagingConfigsTableTable extends ProductPackagingConfigsTable
    with
        TableInfo<
          $ProductPackagingConfigsTableTable,
          ProductPackagingConfigRow
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductPackagingConfigsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _packageCodeMeta = const VerificationMeta(
    'packageCode',
  );
  @override
  late final GeneratedColumn<String> packageCode = GeneratedColumn<String>(
    'package_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversionNumeratorMeta =
      const VerificationMeta('conversionNumerator');
  @override
  late final GeneratedColumn<int> conversionNumerator = GeneratedColumn<int>(
    'conversion_numerator',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversionDenominatorMeta =
      const VerificationMeta('conversionDenominator');
  @override
  late final GeneratedColumn<int> conversionDenominator = GeneratedColumn<int>(
    'conversion_denominator',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  @override
  late final GeneratedColumn<String> effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    productId,
    packageCode,
    conversionNumerator,
    conversionDenominator,
    version,
    isActive,
    effectiveFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_packaging_configurations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductPackagingConfigRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('package_code')) {
      context.handle(
        _packageCodeMeta,
        packageCode.isAcceptableOrUnknown(
          data['package_code']!,
          _packageCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_packageCodeMeta);
    }
    if (data.containsKey('conversion_numerator')) {
      context.handle(
        _conversionNumeratorMeta,
        conversionNumerator.isAcceptableOrUnknown(
          data['conversion_numerator']!,
          _conversionNumeratorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversionNumeratorMeta);
    }
    if (data.containsKey('conversion_denominator')) {
      context.handle(
        _conversionDenominatorMeta,
        conversionDenominator.isAcceptableOrUnknown(
          data['conversion_denominator']!,
          _conversionDenominatorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversionDenominatorMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductPackagingConfigRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductPackagingConfigRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      packageCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_code'],
      )!,
      conversionNumerator: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conversion_numerator'],
      )!,
      conversionDenominator: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conversion_denominator'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_from'],
      )!,
    );
  }

  @override
  $ProductPackagingConfigsTableTable createAlias(String alias) {
    return $ProductPackagingConfigsTableTable(attachedDatabase, alias);
  }
}

class ProductPackagingConfigRow extends DataClass
    implements Insertable<ProductPackagingConfigRow> {
  final String id;
  final String workspaceId;
  final String productId;
  final String packageCode;
  final int conversionNumerator;
  final int conversionDenominator;
  final int version;
  final bool isActive;
  final String effectiveFrom;
  const ProductPackagingConfigRow({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.packageCode,
    required this.conversionNumerator,
    required this.conversionDenominator,
    required this.version,
    required this.isActive,
    required this.effectiveFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['product_id'] = Variable<String>(productId);
    map['package_code'] = Variable<String>(packageCode);
    map['conversion_numerator'] = Variable<int>(conversionNumerator);
    map['conversion_denominator'] = Variable<int>(conversionDenominator);
    map['version'] = Variable<int>(version);
    map['is_active'] = Variable<bool>(isActive);
    map['effective_from'] = Variable<String>(effectiveFrom);
    return map;
  }

  ProductPackagingConfigsTableCompanion toCompanion(bool nullToAbsent) {
    return ProductPackagingConfigsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      productId: Value(productId),
      packageCode: Value(packageCode),
      conversionNumerator: Value(conversionNumerator),
      conversionDenominator: Value(conversionDenominator),
      version: Value(version),
      isActive: Value(isActive),
      effectiveFrom: Value(effectiveFrom),
    );
  }

  factory ProductPackagingConfigRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductPackagingConfigRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      productId: serializer.fromJson<String>(json['productId']),
      packageCode: serializer.fromJson<String>(json['packageCode']),
      conversionNumerator: serializer.fromJson<int>(
        json['conversionNumerator'],
      ),
      conversionDenominator: serializer.fromJson<int>(
        json['conversionDenominator'],
      ),
      version: serializer.fromJson<int>(json['version']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      effectiveFrom: serializer.fromJson<String>(json['effectiveFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'productId': serializer.toJson<String>(productId),
      'packageCode': serializer.toJson<String>(packageCode),
      'conversionNumerator': serializer.toJson<int>(conversionNumerator),
      'conversionDenominator': serializer.toJson<int>(conversionDenominator),
      'version': serializer.toJson<int>(version),
      'isActive': serializer.toJson<bool>(isActive),
      'effectiveFrom': serializer.toJson<String>(effectiveFrom),
    };
  }

  ProductPackagingConfigRow copyWith({
    String? id,
    String? workspaceId,
    String? productId,
    String? packageCode,
    int? conversionNumerator,
    int? conversionDenominator,
    int? version,
    bool? isActive,
    String? effectiveFrom,
  }) => ProductPackagingConfigRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    productId: productId ?? this.productId,
    packageCode: packageCode ?? this.packageCode,
    conversionNumerator: conversionNumerator ?? this.conversionNumerator,
    conversionDenominator: conversionDenominator ?? this.conversionDenominator,
    version: version ?? this.version,
    isActive: isActive ?? this.isActive,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
  );
  ProductPackagingConfigRow copyWithCompanion(
    ProductPackagingConfigsTableCompanion data,
  ) {
    return ProductPackagingConfigRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      productId: data.productId.present ? data.productId.value : this.productId,
      packageCode: data.packageCode.present
          ? data.packageCode.value
          : this.packageCode,
      conversionNumerator: data.conversionNumerator.present
          ? data.conversionNumerator.value
          : this.conversionNumerator,
      conversionDenominator: data.conversionDenominator.present
          ? data.conversionDenominator.value
          : this.conversionDenominator,
      version: data.version.present ? data.version.value : this.version,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductPackagingConfigRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('packageCode: $packageCode, ')
          ..write('conversionNumerator: $conversionNumerator, ')
          ..write('conversionDenominator: $conversionDenominator, ')
          ..write('version: $version, ')
          ..write('isActive: $isActive, ')
          ..write('effectiveFrom: $effectiveFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    productId,
    packageCode,
    conversionNumerator,
    conversionDenominator,
    version,
    isActive,
    effectiveFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductPackagingConfigRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.productId == this.productId &&
          other.packageCode == this.packageCode &&
          other.conversionNumerator == this.conversionNumerator &&
          other.conversionDenominator == this.conversionDenominator &&
          other.version == this.version &&
          other.isActive == this.isActive &&
          other.effectiveFrom == this.effectiveFrom);
}

class ProductPackagingConfigsTableCompanion
    extends UpdateCompanion<ProductPackagingConfigRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> productId;
  final Value<String> packageCode;
  final Value<int> conversionNumerator;
  final Value<int> conversionDenominator;
  final Value<int> version;
  final Value<bool> isActive;
  final Value<String> effectiveFrom;
  final Value<int> rowid;
  const ProductPackagingConfigsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.productId = const Value.absent(),
    this.packageCode = const Value.absent(),
    this.conversionNumerator = const Value.absent(),
    this.conversionDenominator = const Value.absent(),
    this.version = const Value.absent(),
    this.isActive = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductPackagingConfigsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String productId,
    required String packageCode,
    required int conversionNumerator,
    required int conversionDenominator,
    this.version = const Value.absent(),
    this.isActive = const Value.absent(),
    required String effectiveFrom,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       productId = Value(productId),
       packageCode = Value(packageCode),
       conversionNumerator = Value(conversionNumerator),
       conversionDenominator = Value(conversionDenominator),
       effectiveFrom = Value(effectiveFrom);
  static Insertable<ProductPackagingConfigRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? productId,
    Expression<String>? packageCode,
    Expression<int>? conversionNumerator,
    Expression<int>? conversionDenominator,
    Expression<int>? version,
    Expression<bool>? isActive,
    Expression<String>? effectiveFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (productId != null) 'product_id': productId,
      if (packageCode != null) 'package_code': packageCode,
      if (conversionNumerator != null)
        'conversion_numerator': conversionNumerator,
      if (conversionDenominator != null)
        'conversion_denominator': conversionDenominator,
      if (version != null) 'version': version,
      if (isActive != null) 'is_active': isActive,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductPackagingConfigsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? productId,
    Value<String>? packageCode,
    Value<int>? conversionNumerator,
    Value<int>? conversionDenominator,
    Value<int>? version,
    Value<bool>? isActive,
    Value<String>? effectiveFrom,
    Value<int>? rowid,
  }) {
    return ProductPackagingConfigsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      productId: productId ?? this.productId,
      packageCode: packageCode ?? this.packageCode,
      conversionNumerator: conversionNumerator ?? this.conversionNumerator,
      conversionDenominator:
          conversionDenominator ?? this.conversionDenominator,
      version: version ?? this.version,
      isActive: isActive ?? this.isActive,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (packageCode.present) {
      map['package_code'] = Variable<String>(packageCode.value);
    }
    if (conversionNumerator.present) {
      map['conversion_numerator'] = Variable<int>(conversionNumerator.value);
    }
    if (conversionDenominator.present) {
      map['conversion_denominator'] = Variable<int>(
        conversionDenominator.value,
      );
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(effectiveFrom.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductPackagingConfigsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('packageCode: $packageCode, ')
          ..write('conversionNumerator: $conversionNumerator, ')
          ..write('conversionDenominator: $conversionDenominator, ')
          ..write('version: $version, ')
          ..write('isActive: $isActive, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhysicalBatchesTableTable extends PhysicalBatchesTable
    with TableInfo<$PhysicalBatchesTableTable, PhysicalBatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhysicalBatchesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _batchNumberMeta = const VerificationMeta(
    'batchNumber',
  );
  @override
  late final GeneratedColumn<String> batchNumber = GeneratedColumn<String>(
    'batch_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ACTIVE'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    productId,
    batchNumber,
    expiryDate,
    status,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'physical_batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<PhysicalBatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('batch_number')) {
      context.handle(
        _batchNumberMeta,
        batchNumber.isAcceptableOrUnknown(
          data['batch_number']!,
          _batchNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_batchNumberMeta);
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {workspaceId, productId, batchNumber},
  ];
  @override
  PhysicalBatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhysicalBatchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      batchNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_number'],
      )!,
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PhysicalBatchesTableTable createAlias(String alias) {
    return $PhysicalBatchesTableTable(attachedDatabase, alias);
  }
}

class PhysicalBatchRow extends DataClass
    implements Insertable<PhysicalBatchRow> {
  final String id;
  final String workspaceId;
  final String productId;
  final String batchNumber;
  final String? expiryDate;
  final String status;
  final int version;
  final String updatedAt;
  const PhysicalBatchRow({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.batchNumber,
    this.expiryDate,
    required this.status,
    required this.version,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['product_id'] = Variable<String>(productId);
    map['batch_number'] = Variable<String>(batchNumber);
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    map['status'] = Variable<String>(status);
    map['version'] = Variable<int>(version);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  PhysicalBatchesTableCompanion toCompanion(bool nullToAbsent) {
    return PhysicalBatchesTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      productId: Value(productId),
      batchNumber: Value(batchNumber),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      status: Value(status),
      version: Value(version),
      updatedAt: Value(updatedAt),
    );
  }

  factory PhysicalBatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhysicalBatchRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      productId: serializer.fromJson<String>(json['productId']),
      batchNumber: serializer.fromJson<String>(json['batchNumber']),
      expiryDate: serializer.fromJson<String?>(json['expiryDate']),
      status: serializer.fromJson<String>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'productId': serializer.toJson<String>(productId),
      'batchNumber': serializer.toJson<String>(batchNumber),
      'expiryDate': serializer.toJson<String?>(expiryDate),
      'status': serializer.toJson<String>(status),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  PhysicalBatchRow copyWith({
    String? id,
    String? workspaceId,
    String? productId,
    String? batchNumber,
    Value<String?> expiryDate = const Value.absent(),
    String? status,
    int? version,
    String? updatedAt,
  }) => PhysicalBatchRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    productId: productId ?? this.productId,
    batchNumber: batchNumber ?? this.batchNumber,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
    status: status ?? this.status,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PhysicalBatchRow copyWithCompanion(PhysicalBatchesTableCompanion data) {
    return PhysicalBatchRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      productId: data.productId.present ? data.productId.value : this.productId,
      batchNumber: data.batchNumber.present
          ? data.batchNumber.value
          : this.batchNumber,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhysicalBatchRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('batchNumber: $batchNumber, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    productId,
    batchNumber,
    expiryDate,
    status,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhysicalBatchRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.productId == this.productId &&
          other.batchNumber == this.batchNumber &&
          other.expiryDate == this.expiryDate &&
          other.status == this.status &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class PhysicalBatchesTableCompanion extends UpdateCompanion<PhysicalBatchRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> productId;
  final Value<String> batchNumber;
  final Value<String?> expiryDate;
  final Value<String> status;
  final Value<int> version;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const PhysicalBatchesTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.productId = const Value.absent(),
    this.batchNumber = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhysicalBatchesTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String productId,
    required String batchNumber,
    this.expiryDate = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       productId = Value(productId),
       batchNumber = Value(batchNumber),
       updatedAt = Value(updatedAt);
  static Insertable<PhysicalBatchRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? productId,
    Expression<String>? batchNumber,
    Expression<String>? expiryDate,
    Expression<String>? status,
    Expression<int>? version,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (productId != null) 'product_id': productId,
      if (batchNumber != null) 'batch_number': batchNumber,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhysicalBatchesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? productId,
    Value<String>? batchNumber,
    Value<String?>? expiryDate,
    Value<String>? status,
    Value<int>? version,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return PhysicalBatchesTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      productId: productId ?? this.productId,
      batchNumber: batchNumber ?? this.batchNumber,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (batchNumber.present) {
      map['batch_number'] = Variable<String>(batchNumber.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhysicalBatchesTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('batchNumber: $batchNumber, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoryBalancesTableTable extends InventoryBalancesTable
    with TableInfo<$InventoryBalancesTableTable, InventoryBalanceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryBalancesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  @override
  late final GeneratedColumn<String> locationId = GeneratedColumn<String>(
    'location_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES storage_locations (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _physicalBatchIdMeta = const VerificationMeta(
    'physicalBatchId',
  );
  @override
  late final GeneratedColumn<String> physicalBatchId = GeneratedColumn<String>(
    'physical_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityScaledMeta = const VerificationMeta(
    'quantityScaled',
  );
  @override
  late final GeneratedColumn<int> quantityScaled = GeneratedColumn<int>(
    'quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reservedQuantityScaledMeta =
      const VerificationMeta('reservedQuantityScaled');
  @override
  late final GeneratedColumn<int> reservedQuantityScaled = GeneratedColumn<int>(
    'reserved_quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    locationId,
    productId,
    physicalBatchId,
    quantityScaled,
    reservedQuantityScaled,
    version,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryBalanceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_locationIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('physical_batch_id')) {
      context.handle(
        _physicalBatchIdMeta,
        physicalBatchId.isAcceptableOrUnknown(
          data['physical_batch_id']!,
          _physicalBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('quantity_scaled')) {
      context.handle(
        _quantityScaledMeta,
        quantityScaled.isAcceptableOrUnknown(
          data['quantity_scaled']!,
          _quantityScaledMeta,
        ),
      );
    }
    if (data.containsKey('reserved_quantity_scaled')) {
      context.handle(
        _reservedQuantityScaledMeta,
        reservedQuantityScaled.isAcceptableOrUnknown(
          data['reserved_quantity_scaled']!,
          _reservedQuantityScaledMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InventoryBalanceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryBalanceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      physicalBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}physical_batch_id'],
      ),
      quantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity_scaled'],
      )!,
      reservedQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reserved_quantity_scaled'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $InventoryBalancesTableTable createAlias(String alias) {
    return $InventoryBalancesTableTable(attachedDatabase, alias);
  }
}

class InventoryBalanceRow extends DataClass
    implements Insertable<InventoryBalanceRow> {
  final String id;
  final String workspaceId;
  final String locationId;
  final String productId;
  final String? physicalBatchId;
  final int quantityScaled;
  final int reservedQuantityScaled;
  final int version;
  final String updatedAt;
  const InventoryBalanceRow({
    required this.id,
    required this.workspaceId,
    required this.locationId,
    required this.productId,
    this.physicalBatchId,
    required this.quantityScaled,
    required this.reservedQuantityScaled,
    required this.version,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['location_id'] = Variable<String>(locationId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || physicalBatchId != null) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId);
    }
    map['quantity_scaled'] = Variable<int>(quantityScaled);
    map['reserved_quantity_scaled'] = Variable<int>(reservedQuantityScaled);
    map['version'] = Variable<int>(version);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  InventoryBalancesTableCompanion toCompanion(bool nullToAbsent) {
    return InventoryBalancesTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      locationId: Value(locationId),
      productId: Value(productId),
      physicalBatchId: physicalBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(physicalBatchId),
      quantityScaled: Value(quantityScaled),
      reservedQuantityScaled: Value(reservedQuantityScaled),
      version: Value(version),
      updatedAt: Value(updatedAt),
    );
  }

  factory InventoryBalanceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryBalanceRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      locationId: serializer.fromJson<String>(json['locationId']),
      productId: serializer.fromJson<String>(json['productId']),
      physicalBatchId: serializer.fromJson<String?>(json['physicalBatchId']),
      quantityScaled: serializer.fromJson<int>(json['quantityScaled']),
      reservedQuantityScaled: serializer.fromJson<int>(
        json['reservedQuantityScaled'],
      ),
      version: serializer.fromJson<int>(json['version']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'locationId': serializer.toJson<String>(locationId),
      'productId': serializer.toJson<String>(productId),
      'physicalBatchId': serializer.toJson<String?>(physicalBatchId),
      'quantityScaled': serializer.toJson<int>(quantityScaled),
      'reservedQuantityScaled': serializer.toJson<int>(reservedQuantityScaled),
      'version': serializer.toJson<int>(version),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  InventoryBalanceRow copyWith({
    String? id,
    String? workspaceId,
    String? locationId,
    String? productId,
    Value<String?> physicalBatchId = const Value.absent(),
    int? quantityScaled,
    int? reservedQuantityScaled,
    int? version,
    String? updatedAt,
  }) => InventoryBalanceRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    locationId: locationId ?? this.locationId,
    productId: productId ?? this.productId,
    physicalBatchId: physicalBatchId.present
        ? physicalBatchId.value
        : this.physicalBatchId,
    quantityScaled: quantityScaled ?? this.quantityScaled,
    reservedQuantityScaled:
        reservedQuantityScaled ?? this.reservedQuantityScaled,
    version: version ?? this.version,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  InventoryBalanceRow copyWithCompanion(InventoryBalancesTableCompanion data) {
    return InventoryBalanceRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      productId: data.productId.present ? data.productId.value : this.productId,
      physicalBatchId: data.physicalBatchId.present
          ? data.physicalBatchId.value
          : this.physicalBatchId,
      quantityScaled: data.quantityScaled.present
          ? data.quantityScaled.value
          : this.quantityScaled,
      reservedQuantityScaled: data.reservedQuantityScaled.present
          ? data.reservedQuantityScaled.value
          : this.reservedQuantityScaled,
      version: data.version.present ? data.version.value : this.version,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryBalanceRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('locationId: $locationId, ')
          ..write('productId: $productId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write('quantityScaled: $quantityScaled, ')
          ..write('reservedQuantityScaled: $reservedQuantityScaled, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    locationId,
    productId,
    physicalBatchId,
    quantityScaled,
    reservedQuantityScaled,
    version,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryBalanceRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.locationId == this.locationId &&
          other.productId == this.productId &&
          other.physicalBatchId == this.physicalBatchId &&
          other.quantityScaled == this.quantityScaled &&
          other.reservedQuantityScaled == this.reservedQuantityScaled &&
          other.version == this.version &&
          other.updatedAt == this.updatedAt);
}

class InventoryBalancesTableCompanion
    extends UpdateCompanion<InventoryBalanceRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> locationId;
  final Value<String> productId;
  final Value<String?> physicalBatchId;
  final Value<int> quantityScaled;
  final Value<int> reservedQuantityScaled;
  final Value<int> version;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const InventoryBalancesTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.locationId = const Value.absent(),
    this.productId = const Value.absent(),
    this.physicalBatchId = const Value.absent(),
    this.quantityScaled = const Value.absent(),
    this.reservedQuantityScaled = const Value.absent(),
    this.version = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryBalancesTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String locationId,
    required String productId,
    this.physicalBatchId = const Value.absent(),
    this.quantityScaled = const Value.absent(),
    this.reservedQuantityScaled = const Value.absent(),
    this.version = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       locationId = Value(locationId),
       productId = Value(productId),
       updatedAt = Value(updatedAt);
  static Insertable<InventoryBalanceRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? locationId,
    Expression<String>? productId,
    Expression<String>? physicalBatchId,
    Expression<int>? quantityScaled,
    Expression<int>? reservedQuantityScaled,
    Expression<int>? version,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (locationId != null) 'location_id': locationId,
      if (productId != null) 'product_id': productId,
      if (physicalBatchId != null) 'physical_batch_id': physicalBatchId,
      if (quantityScaled != null) 'quantity_scaled': quantityScaled,
      if (reservedQuantityScaled != null)
        'reserved_quantity_scaled': reservedQuantityScaled,
      if (version != null) 'version': version,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryBalancesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? locationId,
    Value<String>? productId,
    Value<String?>? physicalBatchId,
    Value<int>? quantityScaled,
    Value<int>? reservedQuantityScaled,
    Value<int>? version,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return InventoryBalancesTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      locationId: locationId ?? this.locationId,
      productId: productId ?? this.productId,
      physicalBatchId: physicalBatchId ?? this.physicalBatchId,
      quantityScaled: quantityScaled ?? this.quantityScaled,
      reservedQuantityScaled:
          reservedQuantityScaled ?? this.reservedQuantityScaled,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<String>(locationId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (physicalBatchId.present) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId.value);
    }
    if (quantityScaled.present) {
      map['quantity_scaled'] = Variable<int>(quantityScaled.value);
    }
    if (reservedQuantityScaled.present) {
      map['reserved_quantity_scaled'] = Variable<int>(
        reservedQuantityScaled.value,
      );
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryBalancesTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('locationId: $locationId, ')
          ..write('productId: $productId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write('quantityScaled: $quantityScaled, ')
          ..write('reservedQuantityScaled: $reservedQuantityScaled, ')
          ..write('version: $version, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InventoryReservationsTableTable extends InventoryReservationsTable
    with TableInfo<$InventoryReservationsTableTable, InventoryReservationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryReservationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES products (id)',
    ),
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  @override
  late final GeneratedColumn<String> locationId = GeneratedColumn<String>(
    'location_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES storage_locations (id)',
    ),
  );
  static const VerificationMeta _physicalBatchIdMeta = const VerificationMeta(
    'physicalBatchId',
  );
  @override
  late final GeneratedColumn<String> physicalBatchId = GeneratedColumn<String>(
    'physical_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityScaledMeta = const VerificationMeta(
    'quantityScaled',
  );
  @override
  late final GeneratedColumn<int> quantityScaled = GeneratedColumn<int>(
    'quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByUserIdMeta = const VerificationMeta(
    'createdByUserId',
  );
  @override
  late final GeneratedColumn<String> createdByUserId = GeneratedColumn<String>(
    'created_by_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<String> expiresAt = GeneratedColumn<String>(
    'expires_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    productId,
    locationId,
    physicalBatchId,
    quantityScaled,
    status,
    createdByUserId,
    reason,
    createdAt,
    expiresAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_reservations';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryReservationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_locationIdMeta);
    }
    if (data.containsKey('physical_batch_id')) {
      context.handle(
        _physicalBatchIdMeta,
        physicalBatchId.isAcceptableOrUnknown(
          data['physical_batch_id']!,
          _physicalBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('quantity_scaled')) {
      context.handle(
        _quantityScaledMeta,
        quantityScaled.isAcceptableOrUnknown(
          data['quantity_scaled']!,
          _quantityScaledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_quantityScaledMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_by_user_id')) {
      context.handle(
        _createdByUserIdMeta,
        createdByUserId.isAcceptableOrUnknown(
          data['created_by_user_id']!,
          _createdByUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdByUserIdMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InventoryReservationRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryReservationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_id'],
      )!,
      physicalBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}physical_batch_id'],
      ),
      quantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity_scaled'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdByUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by_user_id'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expires_at'],
      )!,
    );
  }

  @override
  $InventoryReservationsTableTable createAlias(String alias) {
    return $InventoryReservationsTableTable(attachedDatabase, alias);
  }
}

class InventoryReservationRow extends DataClass
    implements Insertable<InventoryReservationRow> {
  final String id;
  final String workspaceId;
  final String productId;
  final String locationId;
  final String? physicalBatchId;
  final int quantityScaled;
  final String status;
  final String createdByUserId;
  final String reason;
  final String createdAt;
  final String expiresAt;
  const InventoryReservationRow({
    required this.id,
    required this.workspaceId,
    required this.productId,
    required this.locationId,
    this.physicalBatchId,
    required this.quantityScaled,
    required this.status,
    required this.createdByUserId,
    required this.reason,
    required this.createdAt,
    required this.expiresAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['product_id'] = Variable<String>(productId);
    map['location_id'] = Variable<String>(locationId);
    if (!nullToAbsent || physicalBatchId != null) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId);
    }
    map['quantity_scaled'] = Variable<int>(quantityScaled);
    map['status'] = Variable<String>(status);
    map['created_by_user_id'] = Variable<String>(createdByUserId);
    map['reason'] = Variable<String>(reason);
    map['created_at'] = Variable<String>(createdAt);
    map['expires_at'] = Variable<String>(expiresAt);
    return map;
  }

  InventoryReservationsTableCompanion toCompanion(bool nullToAbsent) {
    return InventoryReservationsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      productId: Value(productId),
      locationId: Value(locationId),
      physicalBatchId: physicalBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(physicalBatchId),
      quantityScaled: Value(quantityScaled),
      status: Value(status),
      createdByUserId: Value(createdByUserId),
      reason: Value(reason),
      createdAt: Value(createdAt),
      expiresAt: Value(expiresAt),
    );
  }

  factory InventoryReservationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryReservationRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      productId: serializer.fromJson<String>(json['productId']),
      locationId: serializer.fromJson<String>(json['locationId']),
      physicalBatchId: serializer.fromJson<String?>(json['physicalBatchId']),
      quantityScaled: serializer.fromJson<int>(json['quantityScaled']),
      status: serializer.fromJson<String>(json['status']),
      createdByUserId: serializer.fromJson<String>(json['createdByUserId']),
      reason: serializer.fromJson<String>(json['reason']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      expiresAt: serializer.fromJson<String>(json['expiresAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'productId': serializer.toJson<String>(productId),
      'locationId': serializer.toJson<String>(locationId),
      'physicalBatchId': serializer.toJson<String?>(physicalBatchId),
      'quantityScaled': serializer.toJson<int>(quantityScaled),
      'status': serializer.toJson<String>(status),
      'createdByUserId': serializer.toJson<String>(createdByUserId),
      'reason': serializer.toJson<String>(reason),
      'createdAt': serializer.toJson<String>(createdAt),
      'expiresAt': serializer.toJson<String>(expiresAt),
    };
  }

  InventoryReservationRow copyWith({
    String? id,
    String? workspaceId,
    String? productId,
    String? locationId,
    Value<String?> physicalBatchId = const Value.absent(),
    int? quantityScaled,
    String? status,
    String? createdByUserId,
    String? reason,
    String? createdAt,
    String? expiresAt,
  }) => InventoryReservationRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    productId: productId ?? this.productId,
    locationId: locationId ?? this.locationId,
    physicalBatchId: physicalBatchId.present
        ? physicalBatchId.value
        : this.physicalBatchId,
    quantityScaled: quantityScaled ?? this.quantityScaled,
    status: status ?? this.status,
    createdByUserId: createdByUserId ?? this.createdByUserId,
    reason: reason ?? this.reason,
    createdAt: createdAt ?? this.createdAt,
    expiresAt: expiresAt ?? this.expiresAt,
  );
  InventoryReservationRow copyWithCompanion(
    InventoryReservationsTableCompanion data,
  ) {
    return InventoryReservationRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      productId: data.productId.present ? data.productId.value : this.productId,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      physicalBatchId: data.physicalBatchId.present
          ? data.physicalBatchId.value
          : this.physicalBatchId,
      quantityScaled: data.quantityScaled.present
          ? data.quantityScaled.value
          : this.quantityScaled,
      status: data.status.present ? data.status.value : this.status,
      createdByUserId: data.createdByUserId.present
          ? data.createdByUserId.value
          : this.createdByUserId,
      reason: data.reason.present ? data.reason.value : this.reason,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryReservationRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('locationId: $locationId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write('quantityScaled: $quantityScaled, ')
          ..write('status: $status, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('reason: $reason, ')
          ..write('createdAt: $createdAt, ')
          ..write('expiresAt: $expiresAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    productId,
    locationId,
    physicalBatchId,
    quantityScaled,
    status,
    createdByUserId,
    reason,
    createdAt,
    expiresAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryReservationRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.productId == this.productId &&
          other.locationId == this.locationId &&
          other.physicalBatchId == this.physicalBatchId &&
          other.quantityScaled == this.quantityScaled &&
          other.status == this.status &&
          other.createdByUserId == this.createdByUserId &&
          other.reason == this.reason &&
          other.createdAt == this.createdAt &&
          other.expiresAt == this.expiresAt);
}

class InventoryReservationsTableCompanion
    extends UpdateCompanion<InventoryReservationRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> productId;
  final Value<String> locationId;
  final Value<String?> physicalBatchId;
  final Value<int> quantityScaled;
  final Value<String> status;
  final Value<String> createdByUserId;
  final Value<String> reason;
  final Value<String> createdAt;
  final Value<String> expiresAt;
  final Value<int> rowid;
  const InventoryReservationsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.productId = const Value.absent(),
    this.locationId = const Value.absent(),
    this.physicalBatchId = const Value.absent(),
    this.quantityScaled = const Value.absent(),
    this.status = const Value.absent(),
    this.createdByUserId = const Value.absent(),
    this.reason = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryReservationsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String productId,
    required String locationId,
    this.physicalBatchId = const Value.absent(),
    required int quantityScaled,
    required String status,
    required String createdByUserId,
    this.reason = const Value.absent(),
    required String createdAt,
    required String expiresAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       productId = Value(productId),
       locationId = Value(locationId),
       quantityScaled = Value(quantityScaled),
       status = Value(status),
       createdByUserId = Value(createdByUserId),
       createdAt = Value(createdAt),
       expiresAt = Value(expiresAt);
  static Insertable<InventoryReservationRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? productId,
    Expression<String>? locationId,
    Expression<String>? physicalBatchId,
    Expression<int>? quantityScaled,
    Expression<String>? status,
    Expression<String>? createdByUserId,
    Expression<String>? reason,
    Expression<String>? createdAt,
    Expression<String>? expiresAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (productId != null) 'product_id': productId,
      if (locationId != null) 'location_id': locationId,
      if (physicalBatchId != null) 'physical_batch_id': physicalBatchId,
      if (quantityScaled != null) 'quantity_scaled': quantityScaled,
      if (status != null) 'status': status,
      if (createdByUserId != null) 'created_by_user_id': createdByUserId,
      if (reason != null) 'reason': reason,
      if (createdAt != null) 'created_at': createdAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryReservationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? productId,
    Value<String>? locationId,
    Value<String?>? physicalBatchId,
    Value<int>? quantityScaled,
    Value<String>? status,
    Value<String>? createdByUserId,
    Value<String>? reason,
    Value<String>? createdAt,
    Value<String>? expiresAt,
    Value<int>? rowid,
  }) {
    return InventoryReservationsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      productId: productId ?? this.productId,
      locationId: locationId ?? this.locationId,
      physicalBatchId: physicalBatchId ?? this.physicalBatchId,
      quantityScaled: quantityScaled ?? this.quantityScaled,
      status: status ?? this.status,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      reason: reason ?? this.reason,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<String>(locationId.value);
    }
    if (physicalBatchId.present) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId.value);
    }
    if (quantityScaled.present) {
      map['quantity_scaled'] = Variable<int>(quantityScaled.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdByUserId.present) {
      map['created_by_user_id'] = Variable<String>(createdByUserId.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<String>(expiresAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryReservationsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('locationId: $locationId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write('quantityScaled: $quantityScaled, ')
          ..write('status: $status, ')
          ..write('createdByUserId: $createdByUserId, ')
          ..write('reason: $reason, ')
          ..write('createdAt: $createdAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockTransactionsTableTable extends StockTransactionsTable
    with TableInfo<$StockTransactionsTableTable, StockTransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockTransactionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _transactionTypeMeta = const VerificationMeta(
    'transactionType',
  );
  @override
  late final GeneratedColumn<String> transactionType = GeneratedColumn<String>(
    'transaction_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  @override
  late final GeneratedColumn<String> locationId = GeneratedColumn<String>(
    'location_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _physicalBatchIdMeta = const VerificationMeta(
    'physicalBatchId',
  );
  @override
  late final GeneratedColumn<String> physicalBatchId = GeneratedColumn<String>(
    'physical_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _canonicalQuantityDeltaScaledMeta =
      const VerificationMeta('canonicalQuantityDeltaScaled');
  @override
  late final GeneratedColumn<int> canonicalQuantityDeltaScaled =
      GeneratedColumn<int>(
        'canonical_quantity_delta_scaled',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _unitSnapshotJsonMeta = const VerificationMeta(
    'unitSnapshotJson',
  );
  @override
  late final GeneratedColumn<String> unitSnapshotJson = GeneratedColumn<String>(
    'unit_snapshot_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _actorDisplayNameMeta = const VerificationMeta(
    'actorDisplayName',
  );
  @override
  late final GeneratedColumn<String> actorDisplayName = GeneratedColumn<String>(
    'actor_display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actorRoleMeta = const VerificationMeta(
    'actorRole',
  );
  @override
  late final GeneratedColumn<String> actorRole = GeneratedColumn<String>(
    'actor_role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _approverDisplayNameMeta =
      const VerificationMeta('approverDisplayName');
  @override
  late final GeneratedColumn<String> approverDisplayName =
      GeneratedColumn<String>(
        'approver_display_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    transactionType,
    status,
    locationId,
    productId,
    physicalBatchId,
    canonicalQuantityDeltaScaled,
    unitSnapshotJson,
    reason,
    actorDisplayName,
    actorRole,
    approverDisplayName,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockTransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('transaction_type')) {
      context.handle(
        _transactionTypeMeta,
        transactionType.isAcceptableOrUnknown(
          data['transaction_type']!,
          _transactionTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionTypeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_locationIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('physical_batch_id')) {
      context.handle(
        _physicalBatchIdMeta,
        physicalBatchId.isAcceptableOrUnknown(
          data['physical_batch_id']!,
          _physicalBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('canonical_quantity_delta_scaled')) {
      context.handle(
        _canonicalQuantityDeltaScaledMeta,
        canonicalQuantityDeltaScaled.isAcceptableOrUnknown(
          data['canonical_quantity_delta_scaled']!,
          _canonicalQuantityDeltaScaledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_canonicalQuantityDeltaScaledMeta);
    }
    if (data.containsKey('unit_snapshot_json')) {
      context.handle(
        _unitSnapshotJsonMeta,
        unitSnapshotJson.isAcceptableOrUnknown(
          data['unit_snapshot_json']!,
          _unitSnapshotJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_unitSnapshotJsonMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('actor_display_name')) {
      context.handle(
        _actorDisplayNameMeta,
        actorDisplayName.isAcceptableOrUnknown(
          data['actor_display_name']!,
          _actorDisplayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actorDisplayNameMeta);
    }
    if (data.containsKey('actor_role')) {
      context.handle(
        _actorRoleMeta,
        actorRole.isAcceptableOrUnknown(data['actor_role']!, _actorRoleMeta),
      );
    } else if (isInserting) {
      context.missing(_actorRoleMeta);
    }
    if (data.containsKey('approver_display_name')) {
      context.handle(
        _approverDisplayNameMeta,
        approverDisplayName.isAcceptableOrUnknown(
          data['approver_display_name']!,
          _approverDisplayNameMeta,
        ),
      );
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
  StockTransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockTransactionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      transactionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      physicalBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}physical_batch_id'],
      ),
      canonicalQuantityDeltaScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}canonical_quantity_delta_scaled'],
      )!,
      unitSnapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_snapshot_json'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      actorDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_display_name'],
      )!,
      actorRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_role'],
      )!,
      approverDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}approver_display_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $StockTransactionsTableTable createAlias(String alias) {
    return $StockTransactionsTableTable(attachedDatabase, alias);
  }
}

class StockTransactionRow extends DataClass
    implements Insertable<StockTransactionRow> {
  final String id;
  final String workspaceId;
  final String transactionType;
  final String status;
  final String locationId;
  final String productId;
  final String? physicalBatchId;
  final int canonicalQuantityDeltaScaled;
  final String unitSnapshotJson;
  final String reason;
  final String actorDisplayName;
  final String actorRole;
  final String? approverDisplayName;
  final String createdAt;
  const StockTransactionRow({
    required this.id,
    required this.workspaceId,
    required this.transactionType,
    required this.status,
    required this.locationId,
    required this.productId,
    this.physicalBatchId,
    required this.canonicalQuantityDeltaScaled,
    required this.unitSnapshotJson,
    required this.reason,
    required this.actorDisplayName,
    required this.actorRole,
    this.approverDisplayName,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['transaction_type'] = Variable<String>(transactionType);
    map['status'] = Variable<String>(status);
    map['location_id'] = Variable<String>(locationId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || physicalBatchId != null) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId);
    }
    map['canonical_quantity_delta_scaled'] = Variable<int>(
      canonicalQuantityDeltaScaled,
    );
    map['unit_snapshot_json'] = Variable<String>(unitSnapshotJson);
    map['reason'] = Variable<String>(reason);
    map['actor_display_name'] = Variable<String>(actorDisplayName);
    map['actor_role'] = Variable<String>(actorRole);
    if (!nullToAbsent || approverDisplayName != null) {
      map['approver_display_name'] = Variable<String>(approverDisplayName);
    }
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  StockTransactionsTableCompanion toCompanion(bool nullToAbsent) {
    return StockTransactionsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      transactionType: Value(transactionType),
      status: Value(status),
      locationId: Value(locationId),
      productId: Value(productId),
      physicalBatchId: physicalBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(physicalBatchId),
      canonicalQuantityDeltaScaled: Value(canonicalQuantityDeltaScaled),
      unitSnapshotJson: Value(unitSnapshotJson),
      reason: Value(reason),
      actorDisplayName: Value(actorDisplayName),
      actorRole: Value(actorRole),
      approverDisplayName: approverDisplayName == null && nullToAbsent
          ? const Value.absent()
          : Value(approverDisplayName),
      createdAt: Value(createdAt),
    );
  }

  factory StockTransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockTransactionRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      transactionType: serializer.fromJson<String>(json['transactionType']),
      status: serializer.fromJson<String>(json['status']),
      locationId: serializer.fromJson<String>(json['locationId']),
      productId: serializer.fromJson<String>(json['productId']),
      physicalBatchId: serializer.fromJson<String?>(json['physicalBatchId']),
      canonicalQuantityDeltaScaled: serializer.fromJson<int>(
        json['canonicalQuantityDeltaScaled'],
      ),
      unitSnapshotJson: serializer.fromJson<String>(json['unitSnapshotJson']),
      reason: serializer.fromJson<String>(json['reason']),
      actorDisplayName: serializer.fromJson<String>(json['actorDisplayName']),
      actorRole: serializer.fromJson<String>(json['actorRole']),
      approverDisplayName: serializer.fromJson<String?>(
        json['approverDisplayName'],
      ),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'transactionType': serializer.toJson<String>(transactionType),
      'status': serializer.toJson<String>(status),
      'locationId': serializer.toJson<String>(locationId),
      'productId': serializer.toJson<String>(productId),
      'physicalBatchId': serializer.toJson<String?>(physicalBatchId),
      'canonicalQuantityDeltaScaled': serializer.toJson<int>(
        canonicalQuantityDeltaScaled,
      ),
      'unitSnapshotJson': serializer.toJson<String>(unitSnapshotJson),
      'reason': serializer.toJson<String>(reason),
      'actorDisplayName': serializer.toJson<String>(actorDisplayName),
      'actorRole': serializer.toJson<String>(actorRole),
      'approverDisplayName': serializer.toJson<String?>(approverDisplayName),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  StockTransactionRow copyWith({
    String? id,
    String? workspaceId,
    String? transactionType,
    String? status,
    String? locationId,
    String? productId,
    Value<String?> physicalBatchId = const Value.absent(),
    int? canonicalQuantityDeltaScaled,
    String? unitSnapshotJson,
    String? reason,
    String? actorDisplayName,
    String? actorRole,
    Value<String?> approverDisplayName = const Value.absent(),
    String? createdAt,
  }) => StockTransactionRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    transactionType: transactionType ?? this.transactionType,
    status: status ?? this.status,
    locationId: locationId ?? this.locationId,
    productId: productId ?? this.productId,
    physicalBatchId: physicalBatchId.present
        ? physicalBatchId.value
        : this.physicalBatchId,
    canonicalQuantityDeltaScaled:
        canonicalQuantityDeltaScaled ?? this.canonicalQuantityDeltaScaled,
    unitSnapshotJson: unitSnapshotJson ?? this.unitSnapshotJson,
    reason: reason ?? this.reason,
    actorDisplayName: actorDisplayName ?? this.actorDisplayName,
    actorRole: actorRole ?? this.actorRole,
    approverDisplayName: approverDisplayName.present
        ? approverDisplayName.value
        : this.approverDisplayName,
    createdAt: createdAt ?? this.createdAt,
  );
  StockTransactionRow copyWithCompanion(StockTransactionsTableCompanion data) {
    return StockTransactionRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      transactionType: data.transactionType.present
          ? data.transactionType.value
          : this.transactionType,
      status: data.status.present ? data.status.value : this.status,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      productId: data.productId.present ? data.productId.value : this.productId,
      physicalBatchId: data.physicalBatchId.present
          ? data.physicalBatchId.value
          : this.physicalBatchId,
      canonicalQuantityDeltaScaled: data.canonicalQuantityDeltaScaled.present
          ? data.canonicalQuantityDeltaScaled.value
          : this.canonicalQuantityDeltaScaled,
      unitSnapshotJson: data.unitSnapshotJson.present
          ? data.unitSnapshotJson.value
          : this.unitSnapshotJson,
      reason: data.reason.present ? data.reason.value : this.reason,
      actorDisplayName: data.actorDisplayName.present
          ? data.actorDisplayName.value
          : this.actorDisplayName,
      actorRole: data.actorRole.present ? data.actorRole.value : this.actorRole,
      approverDisplayName: data.approverDisplayName.present
          ? data.approverDisplayName.value
          : this.approverDisplayName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockTransactionRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('transactionType: $transactionType, ')
          ..write('status: $status, ')
          ..write('locationId: $locationId, ')
          ..write('productId: $productId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write(
            'canonicalQuantityDeltaScaled: $canonicalQuantityDeltaScaled, ',
          )
          ..write('unitSnapshotJson: $unitSnapshotJson, ')
          ..write('reason: $reason, ')
          ..write('actorDisplayName: $actorDisplayName, ')
          ..write('actorRole: $actorRole, ')
          ..write('approverDisplayName: $approverDisplayName, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    transactionType,
    status,
    locationId,
    productId,
    physicalBatchId,
    canonicalQuantityDeltaScaled,
    unitSnapshotJson,
    reason,
    actorDisplayName,
    actorRole,
    approverDisplayName,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockTransactionRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.transactionType == this.transactionType &&
          other.status == this.status &&
          other.locationId == this.locationId &&
          other.productId == this.productId &&
          other.physicalBatchId == this.physicalBatchId &&
          other.canonicalQuantityDeltaScaled ==
              this.canonicalQuantityDeltaScaled &&
          other.unitSnapshotJson == this.unitSnapshotJson &&
          other.reason == this.reason &&
          other.actorDisplayName == this.actorDisplayName &&
          other.actorRole == this.actorRole &&
          other.approverDisplayName == this.approverDisplayName &&
          other.createdAt == this.createdAt);
}

class StockTransactionsTableCompanion
    extends UpdateCompanion<StockTransactionRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> transactionType;
  final Value<String> status;
  final Value<String> locationId;
  final Value<String> productId;
  final Value<String?> physicalBatchId;
  final Value<int> canonicalQuantityDeltaScaled;
  final Value<String> unitSnapshotJson;
  final Value<String> reason;
  final Value<String> actorDisplayName;
  final Value<String> actorRole;
  final Value<String?> approverDisplayName;
  final Value<String> createdAt;
  final Value<int> rowid;
  const StockTransactionsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.transactionType = const Value.absent(),
    this.status = const Value.absent(),
    this.locationId = const Value.absent(),
    this.productId = const Value.absent(),
    this.physicalBatchId = const Value.absent(),
    this.canonicalQuantityDeltaScaled = const Value.absent(),
    this.unitSnapshotJson = const Value.absent(),
    this.reason = const Value.absent(),
    this.actorDisplayName = const Value.absent(),
    this.actorRole = const Value.absent(),
    this.approverDisplayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockTransactionsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String transactionType,
    required String status,
    required String locationId,
    required String productId,
    this.physicalBatchId = const Value.absent(),
    required int canonicalQuantityDeltaScaled,
    required String unitSnapshotJson,
    this.reason = const Value.absent(),
    required String actorDisplayName,
    required String actorRole,
    this.approverDisplayName = const Value.absent(),
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       transactionType = Value(transactionType),
       status = Value(status),
       locationId = Value(locationId),
       productId = Value(productId),
       canonicalQuantityDeltaScaled = Value(canonicalQuantityDeltaScaled),
       unitSnapshotJson = Value(unitSnapshotJson),
       actorDisplayName = Value(actorDisplayName),
       actorRole = Value(actorRole),
       createdAt = Value(createdAt);
  static Insertable<StockTransactionRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? transactionType,
    Expression<String>? status,
    Expression<String>? locationId,
    Expression<String>? productId,
    Expression<String>? physicalBatchId,
    Expression<int>? canonicalQuantityDeltaScaled,
    Expression<String>? unitSnapshotJson,
    Expression<String>? reason,
    Expression<String>? actorDisplayName,
    Expression<String>? actorRole,
    Expression<String>? approverDisplayName,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (transactionType != null) 'transaction_type': transactionType,
      if (status != null) 'status': status,
      if (locationId != null) 'location_id': locationId,
      if (productId != null) 'product_id': productId,
      if (physicalBatchId != null) 'physical_batch_id': physicalBatchId,
      if (canonicalQuantityDeltaScaled != null)
        'canonical_quantity_delta_scaled': canonicalQuantityDeltaScaled,
      if (unitSnapshotJson != null) 'unit_snapshot_json': unitSnapshotJson,
      if (reason != null) 'reason': reason,
      if (actorDisplayName != null) 'actor_display_name': actorDisplayName,
      if (actorRole != null) 'actor_role': actorRole,
      if (approverDisplayName != null)
        'approver_display_name': approverDisplayName,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockTransactionsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? transactionType,
    Value<String>? status,
    Value<String>? locationId,
    Value<String>? productId,
    Value<String?>? physicalBatchId,
    Value<int>? canonicalQuantityDeltaScaled,
    Value<String>? unitSnapshotJson,
    Value<String>? reason,
    Value<String>? actorDisplayName,
    Value<String>? actorRole,
    Value<String?>? approverDisplayName,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return StockTransactionsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      transactionType: transactionType ?? this.transactionType,
      status: status ?? this.status,
      locationId: locationId ?? this.locationId,
      productId: productId ?? this.productId,
      physicalBatchId: physicalBatchId ?? this.physicalBatchId,
      canonicalQuantityDeltaScaled:
          canonicalQuantityDeltaScaled ?? this.canonicalQuantityDeltaScaled,
      unitSnapshotJson: unitSnapshotJson ?? this.unitSnapshotJson,
      reason: reason ?? this.reason,
      actorDisplayName: actorDisplayName ?? this.actorDisplayName,
      actorRole: actorRole ?? this.actorRole,
      approverDisplayName: approverDisplayName ?? this.approverDisplayName,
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
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (transactionType.present) {
      map['transaction_type'] = Variable<String>(transactionType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<String>(locationId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (physicalBatchId.present) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId.value);
    }
    if (canonicalQuantityDeltaScaled.present) {
      map['canonical_quantity_delta_scaled'] = Variable<int>(
        canonicalQuantityDeltaScaled.value,
      );
    }
    if (unitSnapshotJson.present) {
      map['unit_snapshot_json'] = Variable<String>(unitSnapshotJson.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (actorDisplayName.present) {
      map['actor_display_name'] = Variable<String>(actorDisplayName.value);
    }
    if (actorRole.present) {
      map['actor_role'] = Variable<String>(actorRole.value);
    }
    if (approverDisplayName.present) {
      map['approver_display_name'] = Variable<String>(
        approverDisplayName.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockTransactionsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('transactionType: $transactionType, ')
          ..write('status: $status, ')
          ..write('locationId: $locationId, ')
          ..write('productId: $productId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write(
            'canonicalQuantityDeltaScaled: $canonicalQuantityDeltaScaled, ',
          )
          ..write('unitSnapshotJson: $unitSnapshotJson, ')
          ..write('reason: $reason, ')
          ..write('actorDisplayName: $actorDisplayName, ')
          ..write('actorRole: $actorRole, ')
          ..write('approverDisplayName: $approverDisplayName, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionUnitSnapshotsTableTable extends TransactionUnitSnapshotsTable
    with
        TableInfo<
          $TransactionUnitSnapshotsTableTable,
          TransactionUnitSnapshotRow
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionUnitSnapshotsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _enteredUnitCodeMeta = const VerificationMeta(
    'enteredUnitCode',
  );
  @override
  late final GeneratedColumn<String> enteredUnitCode = GeneratedColumn<String>(
    'entered_unit_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUnitCodeMeta = const VerificationMeta(
    'baseUnitCode',
  );
  @override
  late final GeneratedColumn<String> baseUnitCode = GeneratedColumn<String>(
    'base_unit_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversionNumeratorMeta =
      const VerificationMeta('conversionNumerator');
  @override
  late final GeneratedColumn<int> conversionNumerator = GeneratedColumn<int>(
    'conversion_numerator',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversionDenominatorMeta =
      const VerificationMeta('conversionDenominator');
  @override
  late final GeneratedColumn<int> conversionDenominator = GeneratedColumn<int>(
    'conversion_denominator',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enteredQuantityScaledMeta =
      const VerificationMeta('enteredQuantityScaled');
  @override
  late final GeneratedColumn<int> enteredQuantityScaled = GeneratedColumn<int>(
    'entered_quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _canonicalQuantityScaledMeta =
      const VerificationMeta('canonicalQuantityScaled');
  @override
  late final GeneratedColumn<int> canonicalQuantityScaled =
      GeneratedColumn<int>(
        'canonical_quantity_scaled',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    transactionId,
    enteredUnitCode,
    baseUnitCode,
    conversionNumerator,
    conversionDenominator,
    enteredQuantityScaled,
    canonicalQuantityScaled,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_unit_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionUnitSnapshotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('entered_unit_code')) {
      context.handle(
        _enteredUnitCodeMeta,
        enteredUnitCode.isAcceptableOrUnknown(
          data['entered_unit_code']!,
          _enteredUnitCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_enteredUnitCodeMeta);
    }
    if (data.containsKey('base_unit_code')) {
      context.handle(
        _baseUnitCodeMeta,
        baseUnitCode.isAcceptableOrUnknown(
          data['base_unit_code']!,
          _baseUnitCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseUnitCodeMeta);
    }
    if (data.containsKey('conversion_numerator')) {
      context.handle(
        _conversionNumeratorMeta,
        conversionNumerator.isAcceptableOrUnknown(
          data['conversion_numerator']!,
          _conversionNumeratorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversionNumeratorMeta);
    }
    if (data.containsKey('conversion_denominator')) {
      context.handle(
        _conversionDenominatorMeta,
        conversionDenominator.isAcceptableOrUnknown(
          data['conversion_denominator']!,
          _conversionDenominatorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversionDenominatorMeta);
    }
    if (data.containsKey('entered_quantity_scaled')) {
      context.handle(
        _enteredQuantityScaledMeta,
        enteredQuantityScaled.isAcceptableOrUnknown(
          data['entered_quantity_scaled']!,
          _enteredQuantityScaledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_enteredQuantityScaledMeta);
    }
    if (data.containsKey('canonical_quantity_scaled')) {
      context.handle(
        _canonicalQuantityScaledMeta,
        canonicalQuantityScaled.isAcceptableOrUnknown(
          data['canonical_quantity_scaled']!,
          _canonicalQuantityScaledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_canonicalQuantityScaledMeta);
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
  TransactionUnitSnapshotRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionUnitSnapshotRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      enteredUnitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entered_unit_code'],
      )!,
      baseUnitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_unit_code'],
      )!,
      conversionNumerator: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conversion_numerator'],
      )!,
      conversionDenominator: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}conversion_denominator'],
      )!,
      enteredQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entered_quantity_scaled'],
      )!,
      canonicalQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}canonical_quantity_scaled'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionUnitSnapshotsTableTable createAlias(String alias) {
    return $TransactionUnitSnapshotsTableTable(attachedDatabase, alias);
  }
}

class TransactionUnitSnapshotRow extends DataClass
    implements Insertable<TransactionUnitSnapshotRow> {
  final String id;
  final String workspaceId;
  final String transactionId;
  final String enteredUnitCode;
  final String baseUnitCode;
  final int conversionNumerator;
  final int conversionDenominator;
  final int enteredQuantityScaled;
  final int canonicalQuantityScaled;
  final String createdAt;
  const TransactionUnitSnapshotRow({
    required this.id,
    required this.workspaceId,
    required this.transactionId,
    required this.enteredUnitCode,
    required this.baseUnitCode,
    required this.conversionNumerator,
    required this.conversionDenominator,
    required this.enteredQuantityScaled,
    required this.canonicalQuantityScaled,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['transaction_id'] = Variable<String>(transactionId);
    map['entered_unit_code'] = Variable<String>(enteredUnitCode);
    map['base_unit_code'] = Variable<String>(baseUnitCode);
    map['conversion_numerator'] = Variable<int>(conversionNumerator);
    map['conversion_denominator'] = Variable<int>(conversionDenominator);
    map['entered_quantity_scaled'] = Variable<int>(enteredQuantityScaled);
    map['canonical_quantity_scaled'] = Variable<int>(canonicalQuantityScaled);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  TransactionUnitSnapshotsTableCompanion toCompanion(bool nullToAbsent) {
    return TransactionUnitSnapshotsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      transactionId: Value(transactionId),
      enteredUnitCode: Value(enteredUnitCode),
      baseUnitCode: Value(baseUnitCode),
      conversionNumerator: Value(conversionNumerator),
      conversionDenominator: Value(conversionDenominator),
      enteredQuantityScaled: Value(enteredQuantityScaled),
      canonicalQuantityScaled: Value(canonicalQuantityScaled),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionUnitSnapshotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionUnitSnapshotRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      enteredUnitCode: serializer.fromJson<String>(json['enteredUnitCode']),
      baseUnitCode: serializer.fromJson<String>(json['baseUnitCode']),
      conversionNumerator: serializer.fromJson<int>(
        json['conversionNumerator'],
      ),
      conversionDenominator: serializer.fromJson<int>(
        json['conversionDenominator'],
      ),
      enteredQuantityScaled: serializer.fromJson<int>(
        json['enteredQuantityScaled'],
      ),
      canonicalQuantityScaled: serializer.fromJson<int>(
        json['canonicalQuantityScaled'],
      ),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'transactionId': serializer.toJson<String>(transactionId),
      'enteredUnitCode': serializer.toJson<String>(enteredUnitCode),
      'baseUnitCode': serializer.toJson<String>(baseUnitCode),
      'conversionNumerator': serializer.toJson<int>(conversionNumerator),
      'conversionDenominator': serializer.toJson<int>(conversionDenominator),
      'enteredQuantityScaled': serializer.toJson<int>(enteredQuantityScaled),
      'canonicalQuantityScaled': serializer.toJson<int>(
        canonicalQuantityScaled,
      ),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  TransactionUnitSnapshotRow copyWith({
    String? id,
    String? workspaceId,
    String? transactionId,
    String? enteredUnitCode,
    String? baseUnitCode,
    int? conversionNumerator,
    int? conversionDenominator,
    int? enteredQuantityScaled,
    int? canonicalQuantityScaled,
    String? createdAt,
  }) => TransactionUnitSnapshotRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    transactionId: transactionId ?? this.transactionId,
    enteredUnitCode: enteredUnitCode ?? this.enteredUnitCode,
    baseUnitCode: baseUnitCode ?? this.baseUnitCode,
    conversionNumerator: conversionNumerator ?? this.conversionNumerator,
    conversionDenominator: conversionDenominator ?? this.conversionDenominator,
    enteredQuantityScaled: enteredQuantityScaled ?? this.enteredQuantityScaled,
    canonicalQuantityScaled:
        canonicalQuantityScaled ?? this.canonicalQuantityScaled,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionUnitSnapshotRow copyWithCompanion(
    TransactionUnitSnapshotsTableCompanion data,
  ) {
    return TransactionUnitSnapshotRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      enteredUnitCode: data.enteredUnitCode.present
          ? data.enteredUnitCode.value
          : this.enteredUnitCode,
      baseUnitCode: data.baseUnitCode.present
          ? data.baseUnitCode.value
          : this.baseUnitCode,
      conversionNumerator: data.conversionNumerator.present
          ? data.conversionNumerator.value
          : this.conversionNumerator,
      conversionDenominator: data.conversionDenominator.present
          ? data.conversionDenominator.value
          : this.conversionDenominator,
      enteredQuantityScaled: data.enteredQuantityScaled.present
          ? data.enteredQuantityScaled.value
          : this.enteredQuantityScaled,
      canonicalQuantityScaled: data.canonicalQuantityScaled.present
          ? data.canonicalQuantityScaled.value
          : this.canonicalQuantityScaled,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionUnitSnapshotRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('transactionId: $transactionId, ')
          ..write('enteredUnitCode: $enteredUnitCode, ')
          ..write('baseUnitCode: $baseUnitCode, ')
          ..write('conversionNumerator: $conversionNumerator, ')
          ..write('conversionDenominator: $conversionDenominator, ')
          ..write('enteredQuantityScaled: $enteredQuantityScaled, ')
          ..write('canonicalQuantityScaled: $canonicalQuantityScaled, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    transactionId,
    enteredUnitCode,
    baseUnitCode,
    conversionNumerator,
    conversionDenominator,
    enteredQuantityScaled,
    canonicalQuantityScaled,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionUnitSnapshotRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.transactionId == this.transactionId &&
          other.enteredUnitCode == this.enteredUnitCode &&
          other.baseUnitCode == this.baseUnitCode &&
          other.conversionNumerator == this.conversionNumerator &&
          other.conversionDenominator == this.conversionDenominator &&
          other.enteredQuantityScaled == this.enteredQuantityScaled &&
          other.canonicalQuantityScaled == this.canonicalQuantityScaled &&
          other.createdAt == this.createdAt);
}

class TransactionUnitSnapshotsTableCompanion
    extends UpdateCompanion<TransactionUnitSnapshotRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> transactionId;
  final Value<String> enteredUnitCode;
  final Value<String> baseUnitCode;
  final Value<int> conversionNumerator;
  final Value<int> conversionDenominator;
  final Value<int> enteredQuantityScaled;
  final Value<int> canonicalQuantityScaled;
  final Value<String> createdAt;
  final Value<int> rowid;
  const TransactionUnitSnapshotsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.enteredUnitCode = const Value.absent(),
    this.baseUnitCode = const Value.absent(),
    this.conversionNumerator = const Value.absent(),
    this.conversionDenominator = const Value.absent(),
    this.enteredQuantityScaled = const Value.absent(),
    this.canonicalQuantityScaled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionUnitSnapshotsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String transactionId,
    required String enteredUnitCode,
    required String baseUnitCode,
    required int conversionNumerator,
    required int conversionDenominator,
    required int enteredQuantityScaled,
    required int canonicalQuantityScaled,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       transactionId = Value(transactionId),
       enteredUnitCode = Value(enteredUnitCode),
       baseUnitCode = Value(baseUnitCode),
       conversionNumerator = Value(conversionNumerator),
       conversionDenominator = Value(conversionDenominator),
       enteredQuantityScaled = Value(enteredQuantityScaled),
       canonicalQuantityScaled = Value(canonicalQuantityScaled),
       createdAt = Value(createdAt);
  static Insertable<TransactionUnitSnapshotRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? transactionId,
    Expression<String>? enteredUnitCode,
    Expression<String>? baseUnitCode,
    Expression<int>? conversionNumerator,
    Expression<int>? conversionDenominator,
    Expression<int>? enteredQuantityScaled,
    Expression<int>? canonicalQuantityScaled,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (transactionId != null) 'transaction_id': transactionId,
      if (enteredUnitCode != null) 'entered_unit_code': enteredUnitCode,
      if (baseUnitCode != null) 'base_unit_code': baseUnitCode,
      if (conversionNumerator != null)
        'conversion_numerator': conversionNumerator,
      if (conversionDenominator != null)
        'conversion_denominator': conversionDenominator,
      if (enteredQuantityScaled != null)
        'entered_quantity_scaled': enteredQuantityScaled,
      if (canonicalQuantityScaled != null)
        'canonical_quantity_scaled': canonicalQuantityScaled,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionUnitSnapshotsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? transactionId,
    Value<String>? enteredUnitCode,
    Value<String>? baseUnitCode,
    Value<int>? conversionNumerator,
    Value<int>? conversionDenominator,
    Value<int>? enteredQuantityScaled,
    Value<int>? canonicalQuantityScaled,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionUnitSnapshotsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      transactionId: transactionId ?? this.transactionId,
      enteredUnitCode: enteredUnitCode ?? this.enteredUnitCode,
      baseUnitCode: baseUnitCode ?? this.baseUnitCode,
      conversionNumerator: conversionNumerator ?? this.conversionNumerator,
      conversionDenominator:
          conversionDenominator ?? this.conversionDenominator,
      enteredQuantityScaled:
          enteredQuantityScaled ?? this.enteredQuantityScaled,
      canonicalQuantityScaled:
          canonicalQuantityScaled ?? this.canonicalQuantityScaled,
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
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (enteredUnitCode.present) {
      map['entered_unit_code'] = Variable<String>(enteredUnitCode.value);
    }
    if (baseUnitCode.present) {
      map['base_unit_code'] = Variable<String>(baseUnitCode.value);
    }
    if (conversionNumerator.present) {
      map['conversion_numerator'] = Variable<int>(conversionNumerator.value);
    }
    if (conversionDenominator.present) {
      map['conversion_denominator'] = Variable<int>(
        conversionDenominator.value,
      );
    }
    if (enteredQuantityScaled.present) {
      map['entered_quantity_scaled'] = Variable<int>(
        enteredQuantityScaled.value,
      );
    }
    if (canonicalQuantityScaled.present) {
      map['canonical_quantity_scaled'] = Variable<int>(
        canonicalQuantityScaled.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionUnitSnapshotsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('transactionId: $transactionId, ')
          ..write('enteredUnitCode: $enteredUnitCode, ')
          ..write('baseUnitCode: $baseUnitCode, ')
          ..write('conversionNumerator: $conversionNumerator, ')
          ..write('conversionDenominator: $conversionDenominator, ')
          ..write('enteredQuantityScaled: $enteredQuantityScaled, ')
          ..write('canonicalQuantityScaled: $canonicalQuantityScaled, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionReversalsTableTable extends TransactionReversalsTable
    with TableInfo<$TransactionReversalsTableTable, TransactionReversalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionReversalsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _originalTransactionIdMeta =
      const VerificationMeta('originalTransactionId');
  @override
  late final GeneratedColumn<String> originalTransactionId =
      GeneratedColumn<String>(
        'original_transaction_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _reversalTransactionIdMeta =
      const VerificationMeta('reversalTransactionId');
  @override
  late final GeneratedColumn<String> reversalTransactionId =
      GeneratedColumn<String>(
        'reversal_transaction_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _reversedQuantityScaledMeta =
      const VerificationMeta('reversedQuantityScaled');
  @override
  late final GeneratedColumn<int> reversedQuantityScaled = GeneratedColumn<int>(
    'reversed_quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actorDisplayNameMeta = const VerificationMeta(
    'actorDisplayName',
  );
  @override
  late final GeneratedColumn<String> actorDisplayName = GeneratedColumn<String>(
    'actor_display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    originalTransactionId,
    reversalTransactionId,
    reversedQuantityScaled,
    reason,
    actorDisplayName,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_reversals';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionReversalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('original_transaction_id')) {
      context.handle(
        _originalTransactionIdMeta,
        originalTransactionId.isAcceptableOrUnknown(
          data['original_transaction_id']!,
          _originalTransactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originalTransactionIdMeta);
    }
    if (data.containsKey('reversal_transaction_id')) {
      context.handle(
        _reversalTransactionIdMeta,
        reversalTransactionId.isAcceptableOrUnknown(
          data['reversal_transaction_id']!,
          _reversalTransactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reversalTransactionIdMeta);
    }
    if (data.containsKey('reversed_quantity_scaled')) {
      context.handle(
        _reversedQuantityScaledMeta,
        reversedQuantityScaled.isAcceptableOrUnknown(
          data['reversed_quantity_scaled']!,
          _reversedQuantityScaledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reversedQuantityScaledMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('actor_display_name')) {
      context.handle(
        _actorDisplayNameMeta,
        actorDisplayName.isAcceptableOrUnknown(
          data['actor_display_name']!,
          _actorDisplayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actorDisplayNameMeta);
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
  TransactionReversalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionReversalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      originalTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_transaction_id'],
      )!,
      reversalTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reversal_transaction_id'],
      )!,
      reversedQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reversed_quantity_scaled'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      actorDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_display_name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionReversalsTableTable createAlias(String alias) {
    return $TransactionReversalsTableTable(attachedDatabase, alias);
  }
}

class TransactionReversalRow extends DataClass
    implements Insertable<TransactionReversalRow> {
  final String id;
  final String workspaceId;
  final String originalTransactionId;
  final String reversalTransactionId;
  final int reversedQuantityScaled;
  final String reason;
  final String actorDisplayName;
  final String createdAt;
  const TransactionReversalRow({
    required this.id,
    required this.workspaceId,
    required this.originalTransactionId,
    required this.reversalTransactionId,
    required this.reversedQuantityScaled,
    required this.reason,
    required this.actorDisplayName,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['original_transaction_id'] = Variable<String>(originalTransactionId);
    map['reversal_transaction_id'] = Variable<String>(reversalTransactionId);
    map['reversed_quantity_scaled'] = Variable<int>(reversedQuantityScaled);
    map['reason'] = Variable<String>(reason);
    map['actor_display_name'] = Variable<String>(actorDisplayName);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  TransactionReversalsTableCompanion toCompanion(bool nullToAbsent) {
    return TransactionReversalsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      originalTransactionId: Value(originalTransactionId),
      reversalTransactionId: Value(reversalTransactionId),
      reversedQuantityScaled: Value(reversedQuantityScaled),
      reason: Value(reason),
      actorDisplayName: Value(actorDisplayName),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionReversalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionReversalRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      originalTransactionId: serializer.fromJson<String>(
        json['originalTransactionId'],
      ),
      reversalTransactionId: serializer.fromJson<String>(
        json['reversalTransactionId'],
      ),
      reversedQuantityScaled: serializer.fromJson<int>(
        json['reversedQuantityScaled'],
      ),
      reason: serializer.fromJson<String>(json['reason']),
      actorDisplayName: serializer.fromJson<String>(json['actorDisplayName']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'originalTransactionId': serializer.toJson<String>(originalTransactionId),
      'reversalTransactionId': serializer.toJson<String>(reversalTransactionId),
      'reversedQuantityScaled': serializer.toJson<int>(reversedQuantityScaled),
      'reason': serializer.toJson<String>(reason),
      'actorDisplayName': serializer.toJson<String>(actorDisplayName),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  TransactionReversalRow copyWith({
    String? id,
    String? workspaceId,
    String? originalTransactionId,
    String? reversalTransactionId,
    int? reversedQuantityScaled,
    String? reason,
    String? actorDisplayName,
    String? createdAt,
  }) => TransactionReversalRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    originalTransactionId: originalTransactionId ?? this.originalTransactionId,
    reversalTransactionId: reversalTransactionId ?? this.reversalTransactionId,
    reversedQuantityScaled:
        reversedQuantityScaled ?? this.reversedQuantityScaled,
    reason: reason ?? this.reason,
    actorDisplayName: actorDisplayName ?? this.actorDisplayName,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionReversalRow copyWithCompanion(
    TransactionReversalsTableCompanion data,
  ) {
    return TransactionReversalRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      originalTransactionId: data.originalTransactionId.present
          ? data.originalTransactionId.value
          : this.originalTransactionId,
      reversalTransactionId: data.reversalTransactionId.present
          ? data.reversalTransactionId.value
          : this.reversalTransactionId,
      reversedQuantityScaled: data.reversedQuantityScaled.present
          ? data.reversedQuantityScaled.value
          : this.reversedQuantityScaled,
      reason: data.reason.present ? data.reason.value : this.reason,
      actorDisplayName: data.actorDisplayName.present
          ? data.actorDisplayName.value
          : this.actorDisplayName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionReversalRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('originalTransactionId: $originalTransactionId, ')
          ..write('reversalTransactionId: $reversalTransactionId, ')
          ..write('reversedQuantityScaled: $reversedQuantityScaled, ')
          ..write('reason: $reason, ')
          ..write('actorDisplayName: $actorDisplayName, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    originalTransactionId,
    reversalTransactionId,
    reversedQuantityScaled,
    reason,
    actorDisplayName,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionReversalRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.originalTransactionId == this.originalTransactionId &&
          other.reversalTransactionId == this.reversalTransactionId &&
          other.reversedQuantityScaled == this.reversedQuantityScaled &&
          other.reason == this.reason &&
          other.actorDisplayName == this.actorDisplayName &&
          other.createdAt == this.createdAt);
}

class TransactionReversalsTableCompanion
    extends UpdateCompanion<TransactionReversalRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> originalTransactionId;
  final Value<String> reversalTransactionId;
  final Value<int> reversedQuantityScaled;
  final Value<String> reason;
  final Value<String> actorDisplayName;
  final Value<String> createdAt;
  final Value<int> rowid;
  const TransactionReversalsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.originalTransactionId = const Value.absent(),
    this.reversalTransactionId = const Value.absent(),
    this.reversedQuantityScaled = const Value.absent(),
    this.reason = const Value.absent(),
    this.actorDisplayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionReversalsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String originalTransactionId,
    required String reversalTransactionId,
    required int reversedQuantityScaled,
    required String reason,
    required String actorDisplayName,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       originalTransactionId = Value(originalTransactionId),
       reversalTransactionId = Value(reversalTransactionId),
       reversedQuantityScaled = Value(reversedQuantityScaled),
       reason = Value(reason),
       actorDisplayName = Value(actorDisplayName),
       createdAt = Value(createdAt);
  static Insertable<TransactionReversalRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? originalTransactionId,
    Expression<String>? reversalTransactionId,
    Expression<int>? reversedQuantityScaled,
    Expression<String>? reason,
    Expression<String>? actorDisplayName,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (originalTransactionId != null)
        'original_transaction_id': originalTransactionId,
      if (reversalTransactionId != null)
        'reversal_transaction_id': reversalTransactionId,
      if (reversedQuantityScaled != null)
        'reversed_quantity_scaled': reversedQuantityScaled,
      if (reason != null) 'reason': reason,
      if (actorDisplayName != null) 'actor_display_name': actorDisplayName,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionReversalsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? originalTransactionId,
    Value<String>? reversalTransactionId,
    Value<int>? reversedQuantityScaled,
    Value<String>? reason,
    Value<String>? actorDisplayName,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionReversalsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      originalTransactionId:
          originalTransactionId ?? this.originalTransactionId,
      reversalTransactionId:
          reversalTransactionId ?? this.reversalTransactionId,
      reversedQuantityScaled:
          reversedQuantityScaled ?? this.reversedQuantityScaled,
      reason: reason ?? this.reason,
      actorDisplayName: actorDisplayName ?? this.actorDisplayName,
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
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (originalTransactionId.present) {
      map['original_transaction_id'] = Variable<String>(
        originalTransactionId.value,
      );
    }
    if (reversalTransactionId.present) {
      map['reversal_transaction_id'] = Variable<String>(
        reversalTransactionId.value,
      );
    }
    if (reversedQuantityScaled.present) {
      map['reversed_quantity_scaled'] = Variable<int>(
        reversedQuantityScaled.value,
      );
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (actorDisplayName.present) {
      map['actor_display_name'] = Variable<String>(actorDisplayName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionReversalsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('originalTransactionId: $originalTransactionId, ')
          ..write('reversalTransactionId: $reversalTransactionId, ')
          ..write('reversedQuantityScaled: $reversedQuantityScaled, ')
          ..write('reason: $reason, ')
          ..write('actorDisplayName: $actorDisplayName, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockTransfersTableTable extends StockTransfersTable
    with TableInfo<$StockTransfersTableTable, StockTransferRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockTransfersTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _physicalBatchIdMeta = const VerificationMeta(
    'physicalBatchId',
  );
  @override
  late final GeneratedColumn<String> physicalBatchId = GeneratedColumn<String>(
    'physical_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceLocationIdMeta = const VerificationMeta(
    'sourceLocationId',
  );
  @override
  late final GeneratedColumn<String> sourceLocationId = GeneratedColumn<String>(
    'source_location_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destinationLocationIdMeta =
      const VerificationMeta('destinationLocationId');
  @override
  late final GeneratedColumn<String> destinationLocationId =
      GeneratedColumn<String>(
        'destination_location_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _requestedQuantityScaledMeta =
      const VerificationMeta('requestedQuantityScaled');
  @override
  late final GeneratedColumn<int> requestedQuantityScaled =
      GeneratedColumn<int>(
        'requested_quantity_scaled',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _shippedQuantityScaledMeta =
      const VerificationMeta('shippedQuantityScaled');
  @override
  late final GeneratedColumn<int> shippedQuantityScaled = GeneratedColumn<int>(
    'shipped_quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _receivedQuantityScaledMeta =
      const VerificationMeta('receivedQuantityScaled');
  @override
  late final GeneratedColumn<int> receivedQuantityScaled = GeneratedColumn<int>(
    'received_quantity_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _resolvedVarianceScaledMeta =
      const VerificationMeta('resolvedVarianceScaled');
  @override
  late final GeneratedColumn<int> resolvedVarianceScaled = GeneratedColumn<int>(
    'resolved_variance_scaled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    productId,
    physicalBatchId,
    sourceLocationId,
    destinationLocationId,
    requestedQuantityScaled,
    shippedQuantityScaled,
    receivedQuantityScaled,
    resolvedVarianceScaled,
    status,
    version,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_transfers';
  @override
  VerificationContext validateIntegrity(
    Insertable<StockTransferRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('physical_batch_id')) {
      context.handle(
        _physicalBatchIdMeta,
        physicalBatchId.isAcceptableOrUnknown(
          data['physical_batch_id']!,
          _physicalBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('source_location_id')) {
      context.handle(
        _sourceLocationIdMeta,
        sourceLocationId.isAcceptableOrUnknown(
          data['source_location_id']!,
          _sourceLocationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceLocationIdMeta);
    }
    if (data.containsKey('destination_location_id')) {
      context.handle(
        _destinationLocationIdMeta,
        destinationLocationId.isAcceptableOrUnknown(
          data['destination_location_id']!,
          _destinationLocationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationLocationIdMeta);
    }
    if (data.containsKey('requested_quantity_scaled')) {
      context.handle(
        _requestedQuantityScaledMeta,
        requestedQuantityScaled.isAcceptableOrUnknown(
          data['requested_quantity_scaled']!,
          _requestedQuantityScaledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestedQuantityScaledMeta);
    }
    if (data.containsKey('shipped_quantity_scaled')) {
      context.handle(
        _shippedQuantityScaledMeta,
        shippedQuantityScaled.isAcceptableOrUnknown(
          data['shipped_quantity_scaled']!,
          _shippedQuantityScaledMeta,
        ),
      );
    }
    if (data.containsKey('received_quantity_scaled')) {
      context.handle(
        _receivedQuantityScaledMeta,
        receivedQuantityScaled.isAcceptableOrUnknown(
          data['received_quantity_scaled']!,
          _receivedQuantityScaledMeta,
        ),
      );
    }
    if (data.containsKey('resolved_variance_scaled')) {
      context.handle(
        _resolvedVarianceScaledMeta,
        resolvedVarianceScaled.isAcceptableOrUnknown(
          data['resolved_variance_scaled']!,
          _resolvedVarianceScaledMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockTransferRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockTransferRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      physicalBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}physical_batch_id'],
      ),
      sourceLocationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_location_id'],
      )!,
      destinationLocationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_location_id'],
      )!,
      requestedQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}requested_quantity_scaled'],
      )!,
      shippedQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shipped_quantity_scaled'],
      )!,
      receivedQuantityScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_quantity_scaled'],
      )!,
      resolvedVarianceScaled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resolved_variance_scaled'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $StockTransfersTableTable createAlias(String alias) {
    return $StockTransfersTableTable(attachedDatabase, alias);
  }
}

class StockTransferRow extends DataClass
    implements Insertable<StockTransferRow> {
  final String id;
  final String workspaceId;
  final String productId;
  final String? physicalBatchId;
  final String sourceLocationId;
  final String destinationLocationId;
  final int requestedQuantityScaled;
  final int shippedQuantityScaled;
  final int receivedQuantityScaled;
  final int resolvedVarianceScaled;
  final String status;
  final int version;
  final String createdAt;
  final String updatedAt;
  const StockTransferRow({
    required this.id,
    required this.workspaceId,
    required this.productId,
    this.physicalBatchId,
    required this.sourceLocationId,
    required this.destinationLocationId,
    required this.requestedQuantityScaled,
    required this.shippedQuantityScaled,
    required this.receivedQuantityScaled,
    required this.resolvedVarianceScaled,
    required this.status,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || physicalBatchId != null) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId);
    }
    map['source_location_id'] = Variable<String>(sourceLocationId);
    map['destination_location_id'] = Variable<String>(destinationLocationId);
    map['requested_quantity_scaled'] = Variable<int>(requestedQuantityScaled);
    map['shipped_quantity_scaled'] = Variable<int>(shippedQuantityScaled);
    map['received_quantity_scaled'] = Variable<int>(receivedQuantityScaled);
    map['resolved_variance_scaled'] = Variable<int>(resolvedVarianceScaled);
    map['status'] = Variable<String>(status);
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  StockTransfersTableCompanion toCompanion(bool nullToAbsent) {
    return StockTransfersTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      productId: Value(productId),
      physicalBatchId: physicalBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(physicalBatchId),
      sourceLocationId: Value(sourceLocationId),
      destinationLocationId: Value(destinationLocationId),
      requestedQuantityScaled: Value(requestedQuantityScaled),
      shippedQuantityScaled: Value(shippedQuantityScaled),
      receivedQuantityScaled: Value(receivedQuantityScaled),
      resolvedVarianceScaled: Value(resolvedVarianceScaled),
      status: Value(status),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StockTransferRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockTransferRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      productId: serializer.fromJson<String>(json['productId']),
      physicalBatchId: serializer.fromJson<String?>(json['physicalBatchId']),
      sourceLocationId: serializer.fromJson<String>(json['sourceLocationId']),
      destinationLocationId: serializer.fromJson<String>(
        json['destinationLocationId'],
      ),
      requestedQuantityScaled: serializer.fromJson<int>(
        json['requestedQuantityScaled'],
      ),
      shippedQuantityScaled: serializer.fromJson<int>(
        json['shippedQuantityScaled'],
      ),
      receivedQuantityScaled: serializer.fromJson<int>(
        json['receivedQuantityScaled'],
      ),
      resolvedVarianceScaled: serializer.fromJson<int>(
        json['resolvedVarianceScaled'],
      ),
      status: serializer.fromJson<String>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'productId': serializer.toJson<String>(productId),
      'physicalBatchId': serializer.toJson<String?>(physicalBatchId),
      'sourceLocationId': serializer.toJson<String>(sourceLocationId),
      'destinationLocationId': serializer.toJson<String>(destinationLocationId),
      'requestedQuantityScaled': serializer.toJson<int>(
        requestedQuantityScaled,
      ),
      'shippedQuantityScaled': serializer.toJson<int>(shippedQuantityScaled),
      'receivedQuantityScaled': serializer.toJson<int>(receivedQuantityScaled),
      'resolvedVarianceScaled': serializer.toJson<int>(resolvedVarianceScaled),
      'status': serializer.toJson<String>(status),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  StockTransferRow copyWith({
    String? id,
    String? workspaceId,
    String? productId,
    Value<String?> physicalBatchId = const Value.absent(),
    String? sourceLocationId,
    String? destinationLocationId,
    int? requestedQuantityScaled,
    int? shippedQuantityScaled,
    int? receivedQuantityScaled,
    int? resolvedVarianceScaled,
    String? status,
    int? version,
    String? createdAt,
    String? updatedAt,
  }) => StockTransferRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    productId: productId ?? this.productId,
    physicalBatchId: physicalBatchId.present
        ? physicalBatchId.value
        : this.physicalBatchId,
    sourceLocationId: sourceLocationId ?? this.sourceLocationId,
    destinationLocationId: destinationLocationId ?? this.destinationLocationId,
    requestedQuantityScaled:
        requestedQuantityScaled ?? this.requestedQuantityScaled,
    shippedQuantityScaled: shippedQuantityScaled ?? this.shippedQuantityScaled,
    receivedQuantityScaled:
        receivedQuantityScaled ?? this.receivedQuantityScaled,
    resolvedVarianceScaled:
        resolvedVarianceScaled ?? this.resolvedVarianceScaled,
    status: status ?? this.status,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  StockTransferRow copyWithCompanion(StockTransfersTableCompanion data) {
    return StockTransferRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      productId: data.productId.present ? data.productId.value : this.productId,
      physicalBatchId: data.physicalBatchId.present
          ? data.physicalBatchId.value
          : this.physicalBatchId,
      sourceLocationId: data.sourceLocationId.present
          ? data.sourceLocationId.value
          : this.sourceLocationId,
      destinationLocationId: data.destinationLocationId.present
          ? data.destinationLocationId.value
          : this.destinationLocationId,
      requestedQuantityScaled: data.requestedQuantityScaled.present
          ? data.requestedQuantityScaled.value
          : this.requestedQuantityScaled,
      shippedQuantityScaled: data.shippedQuantityScaled.present
          ? data.shippedQuantityScaled.value
          : this.shippedQuantityScaled,
      receivedQuantityScaled: data.receivedQuantityScaled.present
          ? data.receivedQuantityScaled.value
          : this.receivedQuantityScaled,
      resolvedVarianceScaled: data.resolvedVarianceScaled.present
          ? data.resolvedVarianceScaled.value
          : this.resolvedVarianceScaled,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockTransferRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write('sourceLocationId: $sourceLocationId, ')
          ..write('destinationLocationId: $destinationLocationId, ')
          ..write('requestedQuantityScaled: $requestedQuantityScaled, ')
          ..write('shippedQuantityScaled: $shippedQuantityScaled, ')
          ..write('receivedQuantityScaled: $receivedQuantityScaled, ')
          ..write('resolvedVarianceScaled: $resolvedVarianceScaled, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    productId,
    physicalBatchId,
    sourceLocationId,
    destinationLocationId,
    requestedQuantityScaled,
    shippedQuantityScaled,
    receivedQuantityScaled,
    resolvedVarianceScaled,
    status,
    version,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockTransferRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.productId == this.productId &&
          other.physicalBatchId == this.physicalBatchId &&
          other.sourceLocationId == this.sourceLocationId &&
          other.destinationLocationId == this.destinationLocationId &&
          other.requestedQuantityScaled == this.requestedQuantityScaled &&
          other.shippedQuantityScaled == this.shippedQuantityScaled &&
          other.receivedQuantityScaled == this.receivedQuantityScaled &&
          other.resolvedVarianceScaled == this.resolvedVarianceScaled &&
          other.status == this.status &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class StockTransfersTableCompanion extends UpdateCompanion<StockTransferRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> productId;
  final Value<String?> physicalBatchId;
  final Value<String> sourceLocationId;
  final Value<String> destinationLocationId;
  final Value<int> requestedQuantityScaled;
  final Value<int> shippedQuantityScaled;
  final Value<int> receivedQuantityScaled;
  final Value<int> resolvedVarianceScaled;
  final Value<String> status;
  final Value<int> version;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const StockTransfersTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.productId = const Value.absent(),
    this.physicalBatchId = const Value.absent(),
    this.sourceLocationId = const Value.absent(),
    this.destinationLocationId = const Value.absent(),
    this.requestedQuantityScaled = const Value.absent(),
    this.shippedQuantityScaled = const Value.absent(),
    this.receivedQuantityScaled = const Value.absent(),
    this.resolvedVarianceScaled = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockTransfersTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String productId,
    this.physicalBatchId = const Value.absent(),
    required String sourceLocationId,
    required String destinationLocationId,
    required int requestedQuantityScaled,
    this.shippedQuantityScaled = const Value.absent(),
    this.receivedQuantityScaled = const Value.absent(),
    this.resolvedVarianceScaled = const Value.absent(),
    required String status,
    this.version = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       productId = Value(productId),
       sourceLocationId = Value(sourceLocationId),
       destinationLocationId = Value(destinationLocationId),
       requestedQuantityScaled = Value(requestedQuantityScaled),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<StockTransferRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? productId,
    Expression<String>? physicalBatchId,
    Expression<String>? sourceLocationId,
    Expression<String>? destinationLocationId,
    Expression<int>? requestedQuantityScaled,
    Expression<int>? shippedQuantityScaled,
    Expression<int>? receivedQuantityScaled,
    Expression<int>? resolvedVarianceScaled,
    Expression<String>? status,
    Expression<int>? version,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (productId != null) 'product_id': productId,
      if (physicalBatchId != null) 'physical_batch_id': physicalBatchId,
      if (sourceLocationId != null) 'source_location_id': sourceLocationId,
      if (destinationLocationId != null)
        'destination_location_id': destinationLocationId,
      if (requestedQuantityScaled != null)
        'requested_quantity_scaled': requestedQuantityScaled,
      if (shippedQuantityScaled != null)
        'shipped_quantity_scaled': shippedQuantityScaled,
      if (receivedQuantityScaled != null)
        'received_quantity_scaled': receivedQuantityScaled,
      if (resolvedVarianceScaled != null)
        'resolved_variance_scaled': resolvedVarianceScaled,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockTransfersTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? productId,
    Value<String?>? physicalBatchId,
    Value<String>? sourceLocationId,
    Value<String>? destinationLocationId,
    Value<int>? requestedQuantityScaled,
    Value<int>? shippedQuantityScaled,
    Value<int>? receivedQuantityScaled,
    Value<int>? resolvedVarianceScaled,
    Value<String>? status,
    Value<int>? version,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return StockTransfersTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      productId: productId ?? this.productId,
      physicalBatchId: physicalBatchId ?? this.physicalBatchId,
      sourceLocationId: sourceLocationId ?? this.sourceLocationId,
      destinationLocationId:
          destinationLocationId ?? this.destinationLocationId,
      requestedQuantityScaled:
          requestedQuantityScaled ?? this.requestedQuantityScaled,
      shippedQuantityScaled:
          shippedQuantityScaled ?? this.shippedQuantityScaled,
      receivedQuantityScaled:
          receivedQuantityScaled ?? this.receivedQuantityScaled,
      resolvedVarianceScaled:
          resolvedVarianceScaled ?? this.resolvedVarianceScaled,
      status: status ?? this.status,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (physicalBatchId.present) {
      map['physical_batch_id'] = Variable<String>(physicalBatchId.value);
    }
    if (sourceLocationId.present) {
      map['source_location_id'] = Variable<String>(sourceLocationId.value);
    }
    if (destinationLocationId.present) {
      map['destination_location_id'] = Variable<String>(
        destinationLocationId.value,
      );
    }
    if (requestedQuantityScaled.present) {
      map['requested_quantity_scaled'] = Variable<int>(
        requestedQuantityScaled.value,
      );
    }
    if (shippedQuantityScaled.present) {
      map['shipped_quantity_scaled'] = Variable<int>(
        shippedQuantityScaled.value,
      );
    }
    if (receivedQuantityScaled.present) {
      map['received_quantity_scaled'] = Variable<int>(
        receivedQuantityScaled.value,
      );
    }
    if (resolvedVarianceScaled.present) {
      map['resolved_variance_scaled'] = Variable<int>(
        resolvedVarianceScaled.value,
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockTransfersTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('productId: $productId, ')
          ..write('physicalBatchId: $physicalBatchId, ')
          ..write('sourceLocationId: $sourceLocationId, ')
          ..write('destinationLocationId: $destinationLocationId, ')
          ..write('requestedQuantityScaled: $requestedQuantityScaled, ')
          ..write('shippedQuantityScaled: $shippedQuantityScaled, ')
          ..write('receivedQuantityScaled: $receivedQuantityScaled, ')
          ..write('resolvedVarianceScaled: $resolvedVarianceScaled, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditLogsTableTable extends AuditLogsTable
    with TableInfo<$AuditLogsTableTable, AuditLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditLogsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _actorDisplayNameMeta = const VerificationMeta(
    'actorDisplayName',
  );
  @override
  late final GeneratedColumn<String> actorDisplayName = GeneratedColumn<String>(
    'actor_display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actorRoleMeta = const VerificationMeta(
    'actorRole',
  );
  @override
  late final GeneratedColumn<String> actorRole = GeneratedColumn<String>(
    'actor_role',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    actorDisplayName,
    actorRole,
    action,
    summary,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('actor_display_name')) {
      context.handle(
        _actorDisplayNameMeta,
        actorDisplayName.isAcceptableOrUnknown(
          data['actor_display_name']!,
          _actorDisplayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actorDisplayNameMeta);
    }
    if (data.containsKey('actor_role')) {
      context.handle(
        _actorRoleMeta,
        actorRole.isAcceptableOrUnknown(data['actor_role']!, _actorRoleMeta),
      );
    } else if (isInserting) {
      context.missing(_actorRoleMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    } else if (isInserting) {
      context.missing(_summaryMeta);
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
  AuditLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      actorDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_display_name'],
      )!,
      actorRole: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_role'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $AuditLogsTableTable createAlias(String alias) {
    return $AuditLogsTableTable(attachedDatabase, alias);
  }
}

class AuditLogRow extends DataClass implements Insertable<AuditLogRow> {
  final String id;
  final String workspaceId;
  final String actorDisplayName;
  final String actorRole;
  final String action;
  final String summary;
  final String createdAt;
  const AuditLogRow({
    required this.id,
    required this.workspaceId,
    required this.actorDisplayName,
    required this.actorRole,
    required this.action,
    required this.summary,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['actor_display_name'] = Variable<String>(actorDisplayName);
    map['actor_role'] = Variable<String>(actorRole);
    map['action'] = Variable<String>(action);
    map['summary'] = Variable<String>(summary);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  AuditLogsTableCompanion toCompanion(bool nullToAbsent) {
    return AuditLogsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      actorDisplayName: Value(actorDisplayName),
      actorRole: Value(actorRole),
      action: Value(action),
      summary: Value(summary),
      createdAt: Value(createdAt),
    );
  }

  factory AuditLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditLogRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      actorDisplayName: serializer.fromJson<String>(json['actorDisplayName']),
      actorRole: serializer.fromJson<String>(json['actorRole']),
      action: serializer.fromJson<String>(json['action']),
      summary: serializer.fromJson<String>(json['summary']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'actorDisplayName': serializer.toJson<String>(actorDisplayName),
      'actorRole': serializer.toJson<String>(actorRole),
      'action': serializer.toJson<String>(action),
      'summary': serializer.toJson<String>(summary),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  AuditLogRow copyWith({
    String? id,
    String? workspaceId,
    String? actorDisplayName,
    String? actorRole,
    String? action,
    String? summary,
    String? createdAt,
  }) => AuditLogRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    actorDisplayName: actorDisplayName ?? this.actorDisplayName,
    actorRole: actorRole ?? this.actorRole,
    action: action ?? this.action,
    summary: summary ?? this.summary,
    createdAt: createdAt ?? this.createdAt,
  );
  AuditLogRow copyWithCompanion(AuditLogsTableCompanion data) {
    return AuditLogRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      actorDisplayName: data.actorDisplayName.present
          ? data.actorDisplayName.value
          : this.actorDisplayName,
      actorRole: data.actorRole.present ? data.actorRole.value : this.actorRole,
      action: data.action.present ? data.action.value : this.action,
      summary: data.summary.present ? data.summary.value : this.summary,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('actorDisplayName: $actorDisplayName, ')
          ..write('actorRole: $actorRole, ')
          ..write('action: $action, ')
          ..write('summary: $summary, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    actorDisplayName,
    actorRole,
    action,
    summary,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLogRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.actorDisplayName == this.actorDisplayName &&
          other.actorRole == this.actorRole &&
          other.action == this.action &&
          other.summary == this.summary &&
          other.createdAt == this.createdAt);
}

class AuditLogsTableCompanion extends UpdateCompanion<AuditLogRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> actorDisplayName;
  final Value<String> actorRole;
  final Value<String> action;
  final Value<String> summary;
  final Value<String> createdAt;
  final Value<int> rowid;
  const AuditLogsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.actorDisplayName = const Value.absent(),
    this.actorRole = const Value.absent(),
    this.action = const Value.absent(),
    this.summary = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuditLogsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String actorDisplayName,
    required String actorRole,
    required String action,
    required String summary,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       actorDisplayName = Value(actorDisplayName),
       actorRole = Value(actorRole),
       action = Value(action),
       summary = Value(summary),
       createdAt = Value(createdAt);
  static Insertable<AuditLogRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? actorDisplayName,
    Expression<String>? actorRole,
    Expression<String>? action,
    Expression<String>? summary,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (actorDisplayName != null) 'actor_display_name': actorDisplayName,
      if (actorRole != null) 'actor_role': actorRole,
      if (action != null) 'action': action,
      if (summary != null) 'summary': summary,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuditLogsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? actorDisplayName,
    Value<String>? actorRole,
    Value<String>? action,
    Value<String>? summary,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return AuditLogsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      actorDisplayName: actorDisplayName ?? this.actorDisplayName,
      actorRole: actorRole ?? this.actorRole,
      action: action ?? this.action,
      summary: summary ?? this.summary,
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
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (actorDisplayName.present) {
      map['actor_display_name'] = Variable<String>(actorDisplayName.value);
    }
    if (actorRole.present) {
      map['actor_role'] = Variable<String>(actorRole.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('actorDisplayName: $actorDisplayName, ')
          ..write('actorRole: $actorRole, ')
          ..write('action: $action, ')
          ..write('summary: $summary, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTableTable extends NotificationsTable
    with TableInfo<$NotificationsTableTable, NotificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id)',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readByUserIdsJsonMeta = const VerificationMeta(
    'readByUserIdsJson',
  );
  @override
  late final GeneratedColumn<String> readByUserIdsJson =
      GeneratedColumn<String>(
        'read_by_user_ids_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    title,
    body,
    severity,
    readByUserIdsJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('read_by_user_ids_json')) {
      context.handle(
        _readByUserIdsJsonMeta,
        readByUserIdsJson.isAcceptableOrUnknown(
          data['read_by_user_ids_json']!,
          _readByUserIdsJsonMeta,
        ),
      );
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
  NotificationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      readByUserIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}read_by_user_ids_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NotificationsTableTable createAlias(String alias) {
    return $NotificationsTableTable(attachedDatabase, alias);
  }
}

class NotificationRow extends DataClass implements Insertable<NotificationRow> {
  final String id;
  final String workspaceId;
  final String title;
  final String body;
  final String severity;
  final String readByUserIdsJson;
  final String createdAt;
  const NotificationRow({
    required this.id,
    required this.workspaceId,
    required this.title,
    required this.body,
    required this.severity,
    required this.readByUserIdsJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['severity'] = Variable<String>(severity);
    map['read_by_user_ids_json'] = Variable<String>(readByUserIdsJson);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  NotificationsTableCompanion toCompanion(bool nullToAbsent) {
    return NotificationsTableCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      title: Value(title),
      body: Value(body),
      severity: Value(severity),
      readByUserIdsJson: Value(readByUserIdsJson),
      createdAt: Value(createdAt),
    );
  }

  factory NotificationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationRow(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      severity: serializer.fromJson<String>(json['severity']),
      readByUserIdsJson: serializer.fromJson<String>(json['readByUserIdsJson']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'severity': serializer.toJson<String>(severity),
      'readByUserIdsJson': serializer.toJson<String>(readByUserIdsJson),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  NotificationRow copyWith({
    String? id,
    String? workspaceId,
    String? title,
    String? body,
    String? severity,
    String? readByUserIdsJson,
    String? createdAt,
  }) => NotificationRow(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    title: title ?? this.title,
    body: body ?? this.body,
    severity: severity ?? this.severity,
    readByUserIdsJson: readByUserIdsJson ?? this.readByUserIdsJson,
    createdAt: createdAt ?? this.createdAt,
  );
  NotificationRow copyWithCompanion(NotificationsTableCompanion data) {
    return NotificationRow(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      severity: data.severity.present ? data.severity.value : this.severity,
      readByUserIdsJson: data.readByUserIdsJson.present
          ? data.readByUserIdsJson.value
          : this.readByUserIdsJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationRow(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('severity: $severity, ')
          ..write('readByUserIdsJson: $readByUserIdsJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    title,
    body,
    severity,
    readByUserIdsJson,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationRow &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.title == this.title &&
          other.body == this.body &&
          other.severity == this.severity &&
          other.readByUserIdsJson == this.readByUserIdsJson &&
          other.createdAt == this.createdAt);
}

class NotificationsTableCompanion extends UpdateCompanion<NotificationRow> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> title;
  final Value<String> body;
  final Value<String> severity;
  final Value<String> readByUserIdsJson;
  final Value<String> createdAt;
  final Value<int> rowid;
  const NotificationsTableCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.severity = const Value.absent(),
    this.readByUserIdsJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationsTableCompanion.insert({
    required String id,
    required String workspaceId,
    required String title,
    required String body,
    required String severity,
    this.readByUserIdsJson = const Value.absent(),
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       title = Value(title),
       body = Value(body),
       severity = Value(severity),
       createdAt = Value(createdAt);
  static Insertable<NotificationRow> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? severity,
    Expression<String>? readByUserIdsJson,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (severity != null) 'severity': severity,
      if (readByUserIdsJson != null) 'read_by_user_ids_json': readByUserIdsJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? title,
    Value<String>? body,
    Value<String>? severity,
    Value<String>? readByUserIdsJson,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return NotificationsTableCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      title: title ?? this.title,
      body: body ?? this.body,
      severity: severity ?? this.severity,
      readByUserIdsJson: readByUserIdsJson ?? this.readByUserIdsJson,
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
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (readByUserIdsJson.present) {
      map['read_by_user_ids_json'] = Variable<String>(readByUserIdsJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsTableCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('severity: $severity, ')
          ..write('readByUserIdsJson: $readByUserIdsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueItemsTableTable extends SyncQueueItemsTable
    with TableInfo<$SyncQueueItemsTableTable, SyncQueueItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueItemsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aggregateKeyMeta = const VerificationMeta(
    'aggregateKey',
  );
  @override
  late final GeneratedColumn<String> aggregateKey = GeneratedColumn<String>(
    'aggregate_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationTypeMeta = const VerificationMeta(
    'operationType',
  );
  @override
  late final GeneratedColumn<String> operationType = GeneratedColumn<String>(
    'operation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _payloadHashMeta = const VerificationMeta(
    'payloadHash',
  );
  @override
  late final GeneratedColumn<String> payloadHash = GeneratedColumn<String>(
    'payload_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _expectedVersionMeta = const VerificationMeta(
    'expectedVersion',
  );
  @override
  late final GeneratedColumn<int> expectedVersion = GeneratedColumn<int>(
    'expected_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastStatusCodeMeta = const VerificationMeta(
    'lastStatusCode',
  );
  @override
  late final GeneratedColumn<int> lastStatusCode = GeneratedColumn<int>(
    'last_status_code',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMessageMeta = const VerificationMeta(
    'lastErrorMessage',
  );
  @override
  late final GeneratedColumn<String> lastErrorMessage = GeneratedColumn<String>(
    'last_error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<String> nextRetryAt = GeneratedColumn<String>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conflictServerPayloadJsonMeta =
      const VerificationMeta('conflictServerPayloadJson');
  @override
  late final GeneratedColumn<String> conflictServerPayloadJson =
      GeneratedColumn<String>(
        'conflict_server_payload_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    workspaceId,
    aggregateKey,
    operationType,
    idempotencyKey,
    payloadHash,
    payloadJson,
    expectedVersion,
    status,
    attemptCount,
    lastStatusCode,
    lastErrorMessage,
    nextRetryAt,
    conflictServerPayloadJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncQueueItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('aggregate_key')) {
      context.handle(
        _aggregateKeyMeta,
        aggregateKey.isAcceptableOrUnknown(
          data['aggregate_key']!,
          _aggregateKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aggregateKeyMeta);
    }
    if (data.containsKey('operation_type')) {
      context.handle(
        _operationTypeMeta,
        operationType.isAcceptableOrUnknown(
          data['operation_type']!,
          _operationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationTypeMeta);
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('payload_hash')) {
      context.handle(
        _payloadHashMeta,
        payloadHash.isAcceptableOrUnknown(
          data['payload_hash']!,
          _payloadHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadHashMeta);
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
    if (data.containsKey('expected_version')) {
      context.handle(
        _expectedVersionMeta,
        expectedVersion.isAcceptableOrUnknown(
          data['expected_version']!,
          _expectedVersionMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('last_status_code')) {
      context.handle(
        _lastStatusCodeMeta,
        lastStatusCode.isAcceptableOrUnknown(
          data['last_status_code']!,
          _lastStatusCodeMeta,
        ),
      );
    }
    if (data.containsKey('last_error_message')) {
      context.handle(
        _lastErrorMessageMeta,
        lastErrorMessage.isAcceptableOrUnknown(
          data['last_error_message']!,
          _lastErrorMessageMeta,
        ),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('conflict_server_payload_json')) {
      context.handle(
        _conflictServerPayloadJsonMeta,
        conflictServerPayloadJson.isAcceptableOrUnknown(
          data['conflict_server_payload_json']!,
          _conflictServerPayloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId};
  @override
  SyncQueueItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueItemRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      aggregateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aggregate_key'],
      )!,
      operationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_type'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      payloadHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_hash'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      expectedVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_version'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      lastStatusCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_status_code'],
      ),
      lastErrorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_message'],
      ),
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_retry_at'],
      ),
      conflictServerPayloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conflict_server_payload_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncQueueItemsTableTable createAlias(String alias) {
    return $SyncQueueItemsTableTable(attachedDatabase, alias);
  }
}

class SyncQueueItemRow extends DataClass
    implements Insertable<SyncQueueItemRow> {
  final String operationId;
  final String workspaceId;
  final String aggregateKey;
  final String operationType;
  final String idempotencyKey;
  final String payloadHash;
  final String payloadJson;
  final int? expectedVersion;
  final String status;
  final int attemptCount;
  final int? lastStatusCode;
  final String? lastErrorMessage;
  final String? nextRetryAt;
  final String? conflictServerPayloadJson;
  final String createdAt;
  final String updatedAt;
  const SyncQueueItemRow({
    required this.operationId,
    required this.workspaceId,
    required this.aggregateKey,
    required this.operationType,
    required this.idempotencyKey,
    required this.payloadHash,
    required this.payloadJson,
    this.expectedVersion,
    required this.status,
    required this.attemptCount,
    this.lastStatusCode,
    this.lastErrorMessage,
    this.nextRetryAt,
    this.conflictServerPayloadJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['aggregate_key'] = Variable<String>(aggregateKey);
    map['operation_type'] = Variable<String>(operationType);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['payload_hash'] = Variable<String>(payloadHash);
    map['payload_json'] = Variable<String>(payloadJson);
    if (!nullToAbsent || expectedVersion != null) {
      map['expected_version'] = Variable<int>(expectedVersion);
    }
    map['status'] = Variable<String>(status);
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || lastStatusCode != null) {
      map['last_status_code'] = Variable<int>(lastStatusCode);
    }
    if (!nullToAbsent || lastErrorMessage != null) {
      map['last_error_message'] = Variable<String>(lastErrorMessage);
    }
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<String>(nextRetryAt);
    }
    if (!nullToAbsent || conflictServerPayloadJson != null) {
      map['conflict_server_payload_json'] = Variable<String>(
        conflictServerPayloadJson,
      );
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SyncQueueItemsTableCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueItemsTableCompanion(
      operationId: Value(operationId),
      workspaceId: Value(workspaceId),
      aggregateKey: Value(aggregateKey),
      operationType: Value(operationType),
      idempotencyKey: Value(idempotencyKey),
      payloadHash: Value(payloadHash),
      payloadJson: Value(payloadJson),
      expectedVersion: expectedVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedVersion),
      status: Value(status),
      attemptCount: Value(attemptCount),
      lastStatusCode: lastStatusCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastStatusCode),
      lastErrorMessage: lastErrorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorMessage),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      conflictServerPayloadJson:
          conflictServerPayloadJson == null && nullToAbsent
          ? const Value.absent()
          : Value(conflictServerPayloadJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncQueueItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueItemRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      aggregateKey: serializer.fromJson<String>(json['aggregateKey']),
      operationType: serializer.fromJson<String>(json['operationType']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      payloadHash: serializer.fromJson<String>(json['payloadHash']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      expectedVersion: serializer.fromJson<int?>(json['expectedVersion']),
      status: serializer.fromJson<String>(json['status']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      lastStatusCode: serializer.fromJson<int?>(json['lastStatusCode']),
      lastErrorMessage: serializer.fromJson<String?>(json['lastErrorMessage']),
      nextRetryAt: serializer.fromJson<String?>(json['nextRetryAt']),
      conflictServerPayloadJson: serializer.fromJson<String?>(
        json['conflictServerPayloadJson'],
      ),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'aggregateKey': serializer.toJson<String>(aggregateKey),
      'operationType': serializer.toJson<String>(operationType),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'payloadHash': serializer.toJson<String>(payloadHash),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'expectedVersion': serializer.toJson<int?>(expectedVersion),
      'status': serializer.toJson<String>(status),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'lastStatusCode': serializer.toJson<int?>(lastStatusCode),
      'lastErrorMessage': serializer.toJson<String?>(lastErrorMessage),
      'nextRetryAt': serializer.toJson<String?>(nextRetryAt),
      'conflictServerPayloadJson': serializer.toJson<String?>(
        conflictServerPayloadJson,
      ),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  SyncQueueItemRow copyWith({
    String? operationId,
    String? workspaceId,
    String? aggregateKey,
    String? operationType,
    String? idempotencyKey,
    String? payloadHash,
    String? payloadJson,
    Value<int?> expectedVersion = const Value.absent(),
    String? status,
    int? attemptCount,
    Value<int?> lastStatusCode = const Value.absent(),
    Value<String?> lastErrorMessage = const Value.absent(),
    Value<String?> nextRetryAt = const Value.absent(),
    Value<String?> conflictServerPayloadJson = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => SyncQueueItemRow(
    operationId: operationId ?? this.operationId,
    workspaceId: workspaceId ?? this.workspaceId,
    aggregateKey: aggregateKey ?? this.aggregateKey,
    operationType: operationType ?? this.operationType,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    payloadHash: payloadHash ?? this.payloadHash,
    payloadJson: payloadJson ?? this.payloadJson,
    expectedVersion: expectedVersion.present
        ? expectedVersion.value
        : this.expectedVersion,
    status: status ?? this.status,
    attemptCount: attemptCount ?? this.attemptCount,
    lastStatusCode: lastStatusCode.present
        ? lastStatusCode.value
        : this.lastStatusCode,
    lastErrorMessage: lastErrorMessage.present
        ? lastErrorMessage.value
        : this.lastErrorMessage,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    conflictServerPayloadJson: conflictServerPayloadJson.present
        ? conflictServerPayloadJson.value
        : this.conflictServerPayloadJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SyncQueueItemRow copyWithCompanion(SyncQueueItemsTableCompanion data) {
    return SyncQueueItemRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      aggregateKey: data.aggregateKey.present
          ? data.aggregateKey.value
          : this.aggregateKey,
      operationType: data.operationType.present
          ? data.operationType.value
          : this.operationType,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      payloadHash: data.payloadHash.present
          ? data.payloadHash.value
          : this.payloadHash,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      expectedVersion: data.expectedVersion.present
          ? data.expectedVersion.value
          : this.expectedVersion,
      status: data.status.present ? data.status.value : this.status,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      lastStatusCode: data.lastStatusCode.present
          ? data.lastStatusCode.value
          : this.lastStatusCode,
      lastErrorMessage: data.lastErrorMessage.present
          ? data.lastErrorMessage.value
          : this.lastErrorMessage,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      conflictServerPayloadJson: data.conflictServerPayloadJson.present
          ? data.conflictServerPayloadJson.value
          : this.conflictServerPayloadJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueItemRow(')
          ..write('operationId: $operationId, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('aggregateKey: $aggregateKey, ')
          ..write('operationType: $operationType, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('payloadHash: $payloadHash, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('expectedVersion: $expectedVersion, ')
          ..write('status: $status, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastStatusCode: $lastStatusCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('conflictServerPayloadJson: $conflictServerPayloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    operationId,
    workspaceId,
    aggregateKey,
    operationType,
    idempotencyKey,
    payloadHash,
    payloadJson,
    expectedVersion,
    status,
    attemptCount,
    lastStatusCode,
    lastErrorMessage,
    nextRetryAt,
    conflictServerPayloadJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueItemRow &&
          other.operationId == this.operationId &&
          other.workspaceId == this.workspaceId &&
          other.aggregateKey == this.aggregateKey &&
          other.operationType == this.operationType &&
          other.idempotencyKey == this.idempotencyKey &&
          other.payloadHash == this.payloadHash &&
          other.payloadJson == this.payloadJson &&
          other.expectedVersion == this.expectedVersion &&
          other.status == this.status &&
          other.attemptCount == this.attemptCount &&
          other.lastStatusCode == this.lastStatusCode &&
          other.lastErrorMessage == this.lastErrorMessage &&
          other.nextRetryAt == this.nextRetryAt &&
          other.conflictServerPayloadJson == this.conflictServerPayloadJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SyncQueueItemsTableCompanion extends UpdateCompanion<SyncQueueItemRow> {
  final Value<String> operationId;
  final Value<String> workspaceId;
  final Value<String> aggregateKey;
  final Value<String> operationType;
  final Value<String> idempotencyKey;
  final Value<String> payloadHash;
  final Value<String> payloadJson;
  final Value<int?> expectedVersion;
  final Value<String> status;
  final Value<int> attemptCount;
  final Value<int?> lastStatusCode;
  final Value<String?> lastErrorMessage;
  final Value<String?> nextRetryAt;
  final Value<String?> conflictServerPayloadJson;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const SyncQueueItemsTableCompanion({
    this.operationId = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.aggregateKey = const Value.absent(),
    this.operationType = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.payloadHash = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.expectedVersion = const Value.absent(),
    this.status = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastStatusCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.conflictServerPayloadJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncQueueItemsTableCompanion.insert({
    required String operationId,
    required String workspaceId,
    required String aggregateKey,
    required String operationType,
    required String idempotencyKey,
    required String payloadHash,
    required String payloadJson,
    this.expectedVersion = const Value.absent(),
    required String status,
    this.attemptCount = const Value.absent(),
    this.lastStatusCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.conflictServerPayloadJson = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       workspaceId = Value(workspaceId),
       aggregateKey = Value(aggregateKey),
       operationType = Value(operationType),
       idempotencyKey = Value(idempotencyKey),
       payloadHash = Value(payloadHash),
       payloadJson = Value(payloadJson),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SyncQueueItemRow> custom({
    Expression<String>? operationId,
    Expression<String>? workspaceId,
    Expression<String>? aggregateKey,
    Expression<String>? operationType,
    Expression<String>? idempotencyKey,
    Expression<String>? payloadHash,
    Expression<String>? payloadJson,
    Expression<int>? expectedVersion,
    Expression<String>? status,
    Expression<int>? attemptCount,
    Expression<int>? lastStatusCode,
    Expression<String>? lastErrorMessage,
    Expression<String>? nextRetryAt,
    Expression<String>? conflictServerPayloadJson,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (aggregateKey != null) 'aggregate_key': aggregateKey,
      if (operationType != null) 'operation_type': operationType,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (payloadHash != null) 'payload_hash': payloadHash,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (expectedVersion != null) 'expected_version': expectedVersion,
      if (status != null) 'status': status,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (lastStatusCode != null) 'last_status_code': lastStatusCode,
      if (lastErrorMessage != null) 'last_error_message': lastErrorMessage,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (conflictServerPayloadJson != null)
        'conflict_server_payload_json': conflictServerPayloadJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncQueueItemsTableCompanion copyWith({
    Value<String>? operationId,
    Value<String>? workspaceId,
    Value<String>? aggregateKey,
    Value<String>? operationType,
    Value<String>? idempotencyKey,
    Value<String>? payloadHash,
    Value<String>? payloadJson,
    Value<int?>? expectedVersion,
    Value<String>? status,
    Value<int>? attemptCount,
    Value<int?>? lastStatusCode,
    Value<String?>? lastErrorMessage,
    Value<String?>? nextRetryAt,
    Value<String?>? conflictServerPayloadJson,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncQueueItemsTableCompanion(
      operationId: operationId ?? this.operationId,
      workspaceId: workspaceId ?? this.workspaceId,
      aggregateKey: aggregateKey ?? this.aggregateKey,
      operationType: operationType ?? this.operationType,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      payloadHash: payloadHash ?? this.payloadHash,
      payloadJson: payloadJson ?? this.payloadJson,
      expectedVersion: expectedVersion ?? this.expectedVersion,
      status: status ?? this.status,
      attemptCount: attemptCount ?? this.attemptCount,
      lastStatusCode: lastStatusCode ?? this.lastStatusCode,
      lastErrorMessage: lastErrorMessage ?? this.lastErrorMessage,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      conflictServerPayloadJson:
          conflictServerPayloadJson ?? this.conflictServerPayloadJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (aggregateKey.present) {
      map['aggregate_key'] = Variable<String>(aggregateKey.value);
    }
    if (operationType.present) {
      map['operation_type'] = Variable<String>(operationType.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (payloadHash.present) {
      map['payload_hash'] = Variable<String>(payloadHash.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (expectedVersion.present) {
      map['expected_version'] = Variable<int>(expectedVersion.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (lastStatusCode.present) {
      map['last_status_code'] = Variable<int>(lastStatusCode.value);
    }
    if (lastErrorMessage.present) {
      map['last_error_message'] = Variable<String>(lastErrorMessage.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<String>(nextRetryAt.value);
    }
    if (conflictServerPayloadJson.present) {
      map['conflict_server_payload_json'] = Variable<String>(
        conflictServerPayloadJson.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueItemsTableCompanion(')
          ..write('operationId: $operationId, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('aggregateKey: $aggregateKey, ')
          ..write('operationType: $operationType, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('payloadHash: $payloadHash, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('expectedVersion: $expectedVersion, ')
          ..write('status: $status, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastStatusCode: $lastStatusCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('conflictServerPayloadJson: $conflictServerPayloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCheckpointsTableTable extends SyncCheckpointsTable
    with TableInfo<$SyncCheckpointsTableTable, SyncCheckpointRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCheckpointsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastCursorMeta = const VerificationMeta(
    'lastCursor',
  );
  @override
  late final GeneratedColumn<String> lastCursor = GeneratedColumn<String>(
    'last_cursor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<String> lastSyncedAt = GeneratedColumn<String>(
    'last_synced_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverSequenceMeta = const VerificationMeta(
    'serverSequence',
  );
  @override
  late final GeneratedColumn<int> serverSequence = GeneratedColumn<int>(
    'server_sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    workspaceId,
    deviceId,
    lastCursor,
    lastSyncedAt,
    serverSequence,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_checkpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncCheckpointRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('last_cursor')) {
      context.handle(
        _lastCursorMeta,
        lastCursor.isAcceptableOrUnknown(data['last_cursor']!, _lastCursorMeta),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastSyncedAtMeta);
    }
    if (data.containsKey('server_sequence')) {
      context.handle(
        _serverSequenceMeta,
        serverSequence.isAcceptableOrUnknown(
          data['server_sequence']!,
          _serverSequenceMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {workspaceId};
  @override
  SyncCheckpointRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCheckpointRow(
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      lastCursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_cursor'],
      ),
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_synced_at'],
      )!,
      serverSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_sequence'],
      )!,
    );
  }

  @override
  $SyncCheckpointsTableTable createAlias(String alias) {
    return $SyncCheckpointsTableTable(attachedDatabase, alias);
  }
}

class SyncCheckpointRow extends DataClass
    implements Insertable<SyncCheckpointRow> {
  final String workspaceId;
  final String deviceId;
  final String? lastCursor;
  final String lastSyncedAt;
  final int serverSequence;
  const SyncCheckpointRow({
    required this.workspaceId,
    required this.deviceId,
    this.lastCursor,
    required this.lastSyncedAt,
    required this.serverSequence,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['workspace_id'] = Variable<String>(workspaceId);
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || lastCursor != null) {
      map['last_cursor'] = Variable<String>(lastCursor);
    }
    map['last_synced_at'] = Variable<String>(lastSyncedAt);
    map['server_sequence'] = Variable<int>(serverSequence);
    return map;
  }

  SyncCheckpointsTableCompanion toCompanion(bool nullToAbsent) {
    return SyncCheckpointsTableCompanion(
      workspaceId: Value(workspaceId),
      deviceId: Value(deviceId),
      lastCursor: lastCursor == null && nullToAbsent
          ? const Value.absent()
          : Value(lastCursor),
      lastSyncedAt: Value(lastSyncedAt),
      serverSequence: Value(serverSequence),
    );
  }

  factory SyncCheckpointRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCheckpointRow(
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      lastCursor: serializer.fromJson<String?>(json['lastCursor']),
      lastSyncedAt: serializer.fromJson<String>(json['lastSyncedAt']),
      serverSequence: serializer.fromJson<int>(json['serverSequence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'workspaceId': serializer.toJson<String>(workspaceId),
      'deviceId': serializer.toJson<String>(deviceId),
      'lastCursor': serializer.toJson<String?>(lastCursor),
      'lastSyncedAt': serializer.toJson<String>(lastSyncedAt),
      'serverSequence': serializer.toJson<int>(serverSequence),
    };
  }

  SyncCheckpointRow copyWith({
    String? workspaceId,
    String? deviceId,
    Value<String?> lastCursor = const Value.absent(),
    String? lastSyncedAt,
    int? serverSequence,
  }) => SyncCheckpointRow(
    workspaceId: workspaceId ?? this.workspaceId,
    deviceId: deviceId ?? this.deviceId,
    lastCursor: lastCursor.present ? lastCursor.value : this.lastCursor,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    serverSequence: serverSequence ?? this.serverSequence,
  );
  SyncCheckpointRow copyWithCompanion(SyncCheckpointsTableCompanion data) {
    return SyncCheckpointRow(
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      lastCursor: data.lastCursor.present
          ? data.lastCursor.value
          : this.lastCursor,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      serverSequence: data.serverSequence.present
          ? data.serverSequence.value
          : this.serverSequence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCheckpointRow(')
          ..write('workspaceId: $workspaceId, ')
          ..write('deviceId: $deviceId, ')
          ..write('lastCursor: $lastCursor, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('serverSequence: $serverSequence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    workspaceId,
    deviceId,
    lastCursor,
    lastSyncedAt,
    serverSequence,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCheckpointRow &&
          other.workspaceId == this.workspaceId &&
          other.deviceId == this.deviceId &&
          other.lastCursor == this.lastCursor &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.serverSequence == this.serverSequence);
}

class SyncCheckpointsTableCompanion extends UpdateCompanion<SyncCheckpointRow> {
  final Value<String> workspaceId;
  final Value<String> deviceId;
  final Value<String?> lastCursor;
  final Value<String> lastSyncedAt;
  final Value<int> serverSequence;
  final Value<int> rowid;
  const SyncCheckpointsTableCompanion({
    this.workspaceId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.lastCursor = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.serverSequence = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCheckpointsTableCompanion.insert({
    required String workspaceId,
    required String deviceId,
    this.lastCursor = const Value.absent(),
    required String lastSyncedAt,
    this.serverSequence = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : workspaceId = Value(workspaceId),
       deviceId = Value(deviceId),
       lastSyncedAt = Value(lastSyncedAt);
  static Insertable<SyncCheckpointRow> custom({
    Expression<String>? workspaceId,
    Expression<String>? deviceId,
    Expression<String>? lastCursor,
    Expression<String>? lastSyncedAt,
    Expression<int>? serverSequence,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (deviceId != null) 'device_id': deviceId,
      if (lastCursor != null) 'last_cursor': lastCursor,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (serverSequence != null) 'server_sequence': serverSequence,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCheckpointsTableCompanion copyWith({
    Value<String>? workspaceId,
    Value<String>? deviceId,
    Value<String?>? lastCursor,
    Value<String>? lastSyncedAt,
    Value<int>? serverSequence,
    Value<int>? rowid,
  }) {
    return SyncCheckpointsTableCompanion(
      workspaceId: workspaceId ?? this.workspaceId,
      deviceId: deviceId ?? this.deviceId,
      lastCursor: lastCursor ?? this.lastCursor,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      serverSequence: serverSequence ?? this.serverSequence,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (lastCursor.present) {
      map['last_cursor'] = Variable<String>(lastCursor.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<String>(lastSyncedAt.value);
    }
    if (serverSequence.present) {
      map['server_sequence'] = Variable<int>(serverSequence.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCheckpointsTableCompanion(')
          ..write('workspaceId: $workspaceId, ')
          ..write('deviceId: $deviceId, ')
          ..write('lastCursor: $lastCursor, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('serverSequence: $serverSequence, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAppMetadataTableTable extends LocalAppMetadataTable
    with TableInfo<$LocalAppMetadataTableTable, LocalAppMetadataRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAppMetadataTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, valueJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_app_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAppMetadataRow> instance, {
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
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalAppMetadataRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAppMetadataRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalAppMetadataTableTable createAlias(String alias) {
    return $LocalAppMetadataTableTable(attachedDatabase, alias);
  }
}

class LocalAppMetadataRow extends DataClass
    implements Insertable<LocalAppMetadataRow> {
  final String key;
  final String valueJson;
  final String updatedAt;
  const LocalAppMetadataRow({
    required this.key,
    required this.valueJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value_json'] = Variable<String>(valueJson);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  LocalAppMetadataTableCompanion toCompanion(bool nullToAbsent) {
    return LocalAppMetadataTableCompanion(
      key: Value(key),
      valueJson: Value(valueJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalAppMetadataRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAppMetadataRow(
      key: serializer.fromJson<String>(json['key']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'valueJson': serializer.toJson<String>(valueJson),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  LocalAppMetadataRow copyWith({
    String? key,
    String? valueJson,
    String? updatedAt,
  }) => LocalAppMetadataRow(
    key: key ?? this.key,
    valueJson: valueJson ?? this.valueJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalAppMetadataRow copyWithCompanion(LocalAppMetadataTableCompanion data) {
    return LocalAppMetadataRow(
      key: data.key.present ? data.key.value : this.key,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAppMetadataRow(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, valueJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAppMetadataRow &&
          other.key == this.key &&
          other.valueJson == this.valueJson &&
          other.updatedAt == this.updatedAt);
}

class LocalAppMetadataTableCompanion
    extends UpdateCompanion<LocalAppMetadataRow> {
  final Value<String> key;
  final Value<String> valueJson;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const LocalAppMetadataTableCompanion({
    this.key = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAppMetadataTableCompanion.insert({
    required String key,
    required String valueJson,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       valueJson = Value(valueJson),
       updatedAt = Value(updatedAt);
  static Insertable<LocalAppMetadataRow> custom({
    Expression<String>? key,
    Expression<String>? valueJson,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (valueJson != null) 'value_json': valueJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAppMetadataTableCompanion copyWith({
    Value<String>? key,
    Value<String>? valueJson,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalAppMetadataTableCompanion(
      key: key ?? this.key,
      valueJson: valueJson ?? this.valueJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAppMetadataTableCompanion(')
          ..write('key: $key, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$SmartInventoryDatabase extends GeneratedDatabase {
  _$SmartInventoryDatabase(QueryExecutor e) : super(e);
  $SmartInventoryDatabaseManager get managers =>
      $SmartInventoryDatabaseManager(this);
  late final $UnitsOfMeasureTableTable unitsOfMeasureTable =
      $UnitsOfMeasureTableTable(this);
  late final $WorkspacesTableTable workspacesTable = $WorkspacesTableTable(
    this,
  );
  late final $WarehousesTableTable warehousesTable = $WarehousesTableTable(
    this,
  );
  late final $StorageLocationsTableTable storageLocationsTable =
      $StorageLocationsTableTable(this);
  late final $CustomRolesTableTable customRolesTable = $CustomRolesTableTable(
    this,
  );
  late final $WorkspaceMembershipsTableTable workspaceMembershipsTable =
      $WorkspaceMembershipsTableTable(this);
  late final $CategoriesTableTable categoriesTable = $CategoriesTableTable(
    this,
  );
  late final $ProductsTableTable productsTable = $ProductsTableTable(this);
  late final $ProductPackagingConfigsTableTable productPackagingConfigsTable =
      $ProductPackagingConfigsTableTable(this);
  late final $PhysicalBatchesTableTable physicalBatchesTable =
      $PhysicalBatchesTableTable(this);
  late final $InventoryBalancesTableTable inventoryBalancesTable =
      $InventoryBalancesTableTable(this);
  late final $InventoryReservationsTableTable inventoryReservationsTable =
      $InventoryReservationsTableTable(this);
  late final $StockTransactionsTableTable stockTransactionsTable =
      $StockTransactionsTableTable(this);
  late final $TransactionUnitSnapshotsTableTable transactionUnitSnapshotsTable =
      $TransactionUnitSnapshotsTableTable(this);
  late final $TransactionReversalsTableTable transactionReversalsTable =
      $TransactionReversalsTableTable(this);
  late final $StockTransfersTableTable stockTransfersTable =
      $StockTransfersTableTable(this);
  late final $AuditLogsTableTable auditLogsTable = $AuditLogsTableTable(this);
  late final $NotificationsTableTable notificationsTable =
      $NotificationsTableTable(this);
  late final $SyncQueueItemsTableTable syncQueueItemsTable =
      $SyncQueueItemsTableTable(this);
  late final $SyncCheckpointsTableTable syncCheckpointsTable =
      $SyncCheckpointsTableTable(this);
  late final $LocalAppMetadataTableTable localAppMetadataTable =
      $LocalAppMetadataTableTable(this);
  late final CatalogAndWorkspaceDao catalogAndWorkspaceDao =
      CatalogAndWorkspaceDao(this as SmartInventoryDatabase);
  late final InventoryLedgerDao inventoryLedgerDao = InventoryLedgerDao(
    this as SmartInventoryDatabase,
  );
  late final SyncQueueDao syncQueueDao = SyncQueueDao(
    this as SmartInventoryDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    unitsOfMeasureTable,
    workspacesTable,
    warehousesTable,
    storageLocationsTable,
    customRolesTable,
    workspaceMembershipsTable,
    categoriesTable,
    productsTable,
    productPackagingConfigsTable,
    physicalBatchesTable,
    inventoryBalancesTable,
    inventoryReservationsTable,
    stockTransactionsTable,
    transactionUnitSnapshotsTable,
    transactionReversalsTable,
    stockTransfersTable,
    auditLogsTable,
    notificationsTable,
    syncQueueItemsTable,
    syncCheckpointsTable,
    localAppMetadataTable,
  ];
}

typedef $$UnitsOfMeasureTableTableCreateCompanionBuilder =
    UnitsOfMeasureTableCompanion Function({
      required String id,
      required String code,
      required String name,
      required String dimension,
      Value<String> unitCategory,
      Value<int> rowid,
    });
typedef $$UnitsOfMeasureTableTableUpdateCompanionBuilder =
    UnitsOfMeasureTableCompanion Function({
      Value<String> id,
      Value<String> code,
      Value<String> name,
      Value<String> dimension,
      Value<String> unitCategory,
      Value<int> rowid,
    });

class $$UnitsOfMeasureTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $UnitsOfMeasureTableTable> {
  $$UnitsOfMeasureTableTableFilterComposer({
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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dimension => $composableBuilder(
    column: $table.dimension,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitCategory => $composableBuilder(
    column: $table.unitCategory,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UnitsOfMeasureTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $UnitsOfMeasureTableTable> {
  $$UnitsOfMeasureTableTableOrderingComposer({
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dimension => $composableBuilder(
    column: $table.dimension,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitCategory => $composableBuilder(
    column: $table.unitCategory,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UnitsOfMeasureTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $UnitsOfMeasureTableTable> {
  $$UnitsOfMeasureTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get dimension =>
      $composableBuilder(column: $table.dimension, builder: (column) => column);

  GeneratedColumn<String> get unitCategory => $composableBuilder(
    column: $table.unitCategory,
    builder: (column) => column,
  );
}

class $$UnitsOfMeasureTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $UnitsOfMeasureTableTable,
          UnitOfMeasureRow,
          $$UnitsOfMeasureTableTableFilterComposer,
          $$UnitsOfMeasureTableTableOrderingComposer,
          $$UnitsOfMeasureTableTableAnnotationComposer,
          $$UnitsOfMeasureTableTableCreateCompanionBuilder,
          $$UnitsOfMeasureTableTableUpdateCompanionBuilder,
          (
            UnitOfMeasureRow,
            BaseReferences<
              _$SmartInventoryDatabase,
              $UnitsOfMeasureTableTable,
              UnitOfMeasureRow
            >,
          ),
          UnitOfMeasureRow,
          PrefetchHooks Function()
        > {
  $$UnitsOfMeasureTableTableTableManager(
    _$SmartInventoryDatabase db,
    $UnitsOfMeasureTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnitsOfMeasureTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnitsOfMeasureTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$UnitsOfMeasureTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> dimension = const Value.absent(),
                Value<String> unitCategory = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UnitsOfMeasureTableCompanion(
                id: id,
                code: code,
                name: name,
                dimension: dimension,
                unitCategory: unitCategory,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String code,
                required String name,
                required String dimension,
                Value<String> unitCategory = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UnitsOfMeasureTableCompanion.insert(
                id: id,
                code: code,
                name: name,
                dimension: dimension,
                unitCategory: unitCategory,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UnitsOfMeasureTableTable, UnitOfMeasureRow>(
                    table,
                  ),
                  BaseReferences<
                    _$SmartInventoryDatabase,
                    $UnitsOfMeasureTableTable,
                    UnitOfMeasureRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UnitsOfMeasureTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $UnitsOfMeasureTableTable,
      UnitOfMeasureRow,
      $$UnitsOfMeasureTableTableFilterComposer,
      $$UnitsOfMeasureTableTableOrderingComposer,
      $$UnitsOfMeasureTableTableAnnotationComposer,
      $$UnitsOfMeasureTableTableCreateCompanionBuilder,
      $$UnitsOfMeasureTableTableUpdateCompanionBuilder,
      (
        UnitOfMeasureRow,
        BaseReferences<
          _$SmartInventoryDatabase,
          $UnitsOfMeasureTableTable,
          UnitOfMeasureRow
        >,
      ),
      UnitOfMeasureRow,
      PrefetchHooks Function()
    >;
typedef $$WorkspacesTableTableCreateCompanionBuilder =
    WorkspacesTableCompanion Function({
      required String id,
      required String name,
      required String code,
      Value<String> currencyCode,
      Value<String> operationalState,
      Value<String> auditRetentionState,
      Value<String> localLifecycleState,
      Value<int> version,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$WorkspacesTableTableUpdateCompanionBuilder =
    WorkspacesTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> code,
      Value<String> currencyCode,
      Value<String> operationalState,
      Value<String> auditRetentionState,
      Value<String> localLifecycleState,
      Value<int> version,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$WorkspacesTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $WorkspacesTableTable,
          WorkspaceRow
        > {
  $$WorkspacesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$WarehousesTableTable, List<WarehouseRow>>
  _warehousesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.warehousesTable,
        aliasName: 'workspaces__id__warehouses__workspace_id',
      );

  $$WarehousesTableTableProcessedTableManager get warehousesTableRefs {
    final manager = $$WarehousesTableTableTableManager(
      $_db,
      $_db.warehousesTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _warehousesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $StorageLocationsTableTable,
    List<StorageLocationRow>
  >
  _storageLocationsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.storageLocationsTable,
        aliasName: 'workspaces__id__storage_locations__workspace_id',
      );

  $$StorageLocationsTableTableProcessedTableManager
  get storageLocationsTableRefs {
    final manager = $$StorageLocationsTableTableTableManager(
      $_db,
      $_db.storageLocationsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _storageLocationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CustomRolesTableTable, List<CustomRoleRow>>
  _customRolesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.customRolesTable,
        aliasName: 'workspaces__id__custom_roles__workspace_id',
      );

  $$CustomRolesTableTableProcessedTableManager get customRolesTableRefs {
    final manager = $$CustomRolesTableTableTableManager(
      $_db,
      $_db.customRolesTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _customRolesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $WorkspaceMembershipsTableTable,
    List<WorkspaceMembershipRow>
  >
  _workspaceMembershipsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.workspaceMembershipsTable,
        aliasName: 'workspaces__id__workspace_memberships__workspace_id',
      );

  $$WorkspaceMembershipsTableTableProcessedTableManager
  get workspaceMembershipsTableRefs {
    final manager = $$WorkspaceMembershipsTableTableTableManager(
      $_db,
      $_db.workspaceMembershipsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _workspaceMembershipsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CategoriesTableTable, List<CategoryRow>>
  _categoriesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.categoriesTable,
        aliasName: 'workspaces__id__categories__workspace_id',
      );

  $$CategoriesTableTableProcessedTableManager get categoriesTableRefs {
    final manager = $$CategoriesTableTableTableManager(
      $_db,
      $_db.categoriesTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _categoriesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ProductsTableTable, List<ProductRow>>
  _productsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productsTable,
        aliasName: 'workspaces__id__products__workspace_id',
      );

  $$ProductsTableTableProcessedTableManager get productsTableRefs {
    final manager = $$ProductsTableTableTableManager(
      $_db,
      $_db.productsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ProductPackagingConfigsTableTable,
    List<ProductPackagingConfigRow>
  >
  _productPackagingConfigsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productPackagingConfigsTable,
        aliasName:
            'workspaces__id__product_packaging_configurations__workspace_id',
      );

  $$ProductPackagingConfigsTableTableProcessedTableManager
  get productPackagingConfigsTableRefs {
    final manager = $$ProductPackagingConfigsTableTableTableManager(
      $_db,
      $_db.productPackagingConfigsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _productPackagingConfigsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PhysicalBatchesTableTable, List<PhysicalBatchRow>>
  _physicalBatchesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.physicalBatchesTable,
        aliasName: 'workspaces__id__physical_batches__workspace_id',
      );

  $$PhysicalBatchesTableTableProcessedTableManager
  get physicalBatchesTableRefs {
    final manager = $$PhysicalBatchesTableTableTableManager(
      $_db,
      $_db.physicalBatchesTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _physicalBatchesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InventoryBalancesTableTable,
    List<InventoryBalanceRow>
  >
  _inventoryBalancesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.inventoryBalancesTable,
        aliasName: 'workspaces__id__inventory_balances__workspace_id',
      );

  $$InventoryBalancesTableTableProcessedTableManager
  get inventoryBalancesTableRefs {
    final manager = $$InventoryBalancesTableTableTableManager(
      $_db,
      $_db.inventoryBalancesTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _inventoryBalancesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InventoryReservationsTableTable,
    List<InventoryReservationRow>
  >
  _inventoryReservationsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.inventoryReservationsTable,
        aliasName: 'workspaces__id__inventory_reservations__workspace_id',
      );

  $$InventoryReservationsTableTableProcessedTableManager
  get inventoryReservationsTableRefs {
    final manager = $$InventoryReservationsTableTableTableManager(
      $_db,
      $_db.inventoryReservationsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _inventoryReservationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $StockTransactionsTableTable,
    List<StockTransactionRow>
  >
  _stockTransactionsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.stockTransactionsTable,
        aliasName: 'workspaces__id__stock_transactions__workspace_id',
      );

  $$StockTransactionsTableTableProcessedTableManager
  get stockTransactionsTableRefs {
    final manager = $$StockTransactionsTableTableTableManager(
      $_db,
      $_db.stockTransactionsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _stockTransactionsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $TransactionUnitSnapshotsTableTable,
    List<TransactionUnitSnapshotRow>
  >
  _transactionUnitSnapshotsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionUnitSnapshotsTable,
        aliasName: 'workspaces__id__transaction_unit_snapshots__workspace_id',
      );

  $$TransactionUnitSnapshotsTableTableProcessedTableManager
  get transactionUnitSnapshotsTableRefs {
    final manager = $$TransactionUnitSnapshotsTableTableTableManager(
      $_db,
      $_db.transactionUnitSnapshotsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionUnitSnapshotsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $TransactionReversalsTableTable,
    List<TransactionReversalRow>
  >
  _transactionReversalsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionReversalsTable,
        aliasName: 'workspaces__id__transaction_reversals__workspace_id',
      );

  $$TransactionReversalsTableTableProcessedTableManager
  get transactionReversalsTableRefs {
    final manager = $$TransactionReversalsTableTableTableManager(
      $_db,
      $_db.transactionReversalsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionReversalsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StockTransfersTableTable, List<StockTransferRow>>
  _stockTransfersTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.stockTransfersTable,
        aliasName: 'workspaces__id__stock_transfers__workspace_id',
      );

  $$StockTransfersTableTableProcessedTableManager get stockTransfersTableRefs {
    final manager = $$StockTransfersTableTableTableManager(
      $_db,
      $_db.stockTransfersTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _stockTransfersTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AuditLogsTableTable, List<AuditLogRow>>
  _auditLogsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.auditLogsTable,
        aliasName: 'workspaces__id__audit_logs__workspace_id',
      );

  $$AuditLogsTableTableProcessedTableManager get auditLogsTableRefs {
    final manager = $$AuditLogsTableTableTableManager(
      $_db,
      $_db.auditLogsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_auditLogsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$NotificationsTableTable, List<NotificationRow>>
  _notificationsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.notificationsTable,
        aliasName: 'workspaces__id__notifications__workspace_id',
      );

  $$NotificationsTableTableProcessedTableManager get notificationsTableRefs {
    final manager = $$NotificationsTableTableTableManager(
      $_db,
      $_db.notificationsTable,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _notificationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$WorkspacesTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $WorkspacesTableTable> {
  $$WorkspacesTableTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationalState => $composableBuilder(
    column: $table.operationalState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get auditRetentionState => $composableBuilder(
    column: $table.auditRetentionState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localLifecycleState => $composableBuilder(
    column: $table.localLifecycleState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> warehousesTableRefs(
    Expression<bool> Function($$WarehousesTableTableFilterComposer f) f,
  ) {
    final $$WarehousesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.warehousesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WarehousesTableTableFilterComposer(
            $db: $db,
            $table: $db.warehousesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> storageLocationsTableRefs(
    Expression<bool> Function($$StorageLocationsTableTableFilterComposer f) f,
  ) {
    final $$StorageLocationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableFilterComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> customRolesTableRefs(
    Expression<bool> Function($$CustomRolesTableTableFilterComposer f) f,
  ) {
    final $$CustomRolesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customRolesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomRolesTableTableFilterComposer(
            $db: $db,
            $table: $db.customRolesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workspaceMembershipsTableRefs(
    Expression<bool> Function($$WorkspaceMembershipsTableTableFilterComposer f)
    f,
  ) {
    final $$WorkspaceMembershipsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.workspaceMembershipsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$WorkspaceMembershipsTableTableFilterComposer(
                $db: $db,
                $table: $db.workspaceMembershipsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> categoriesTableRefs(
    Expression<bool> Function($$CategoriesTableTableFilterComposer f) f,
  ) {
    final $$CategoriesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categoriesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableTableFilterComposer(
            $db: $db,
            $table: $db.categoriesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productsTableRefs(
    Expression<bool> Function($$ProductsTableTableFilterComposer f) f,
  ) {
    final $$ProductsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableFilterComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productPackagingConfigsTableRefs(
    Expression<bool> Function(
      $$ProductPackagingConfigsTableTableFilterComposer f,
    )
    f,
  ) {
    final $$ProductPackagingConfigsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productPackagingConfigsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductPackagingConfigsTableTableFilterComposer(
                $db: $db,
                $table: $db.productPackagingConfigsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> physicalBatchesTableRefs(
    Expression<bool> Function($$PhysicalBatchesTableTableFilterComposer f) f,
  ) {
    final $$PhysicalBatchesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.physicalBatchesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhysicalBatchesTableTableFilterComposer(
            $db: $db,
            $table: $db.physicalBatchesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> inventoryBalancesTableRefs(
    Expression<bool> Function($$InventoryBalancesTableTableFilterComposer f) f,
  ) {
    final $$InventoryBalancesTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryBalancesTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryBalancesTableTableFilterComposer(
                $db: $db,
                $table: $db.inventoryBalancesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> inventoryReservationsTableRefs(
    Expression<bool> Function($$InventoryReservationsTableTableFilterComposer f)
    f,
  ) {
    final $$InventoryReservationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryReservationsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryReservationsTableTableFilterComposer(
                $db: $db,
                $table: $db.inventoryReservationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> stockTransactionsTableRefs(
    Expression<bool> Function($$StockTransactionsTableTableFilterComposer f) f,
  ) {
    final $$StockTransactionsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.stockTransactionsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StockTransactionsTableTableFilterComposer(
                $db: $db,
                $table: $db.stockTransactionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> transactionUnitSnapshotsTableRefs(
    Expression<bool> Function(
      $$TransactionUnitSnapshotsTableTableFilterComposer f,
    )
    f,
  ) {
    final $$TransactionUnitSnapshotsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionUnitSnapshotsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionUnitSnapshotsTableTableFilterComposer(
                $db: $db,
                $table: $db.transactionUnitSnapshotsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> transactionReversalsTableRefs(
    Expression<bool> Function($$TransactionReversalsTableTableFilterComposer f)
    f,
  ) {
    final $$TransactionReversalsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionReversalsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionReversalsTableTableFilterComposer(
                $db: $db,
                $table: $db.transactionReversalsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> stockTransfersTableRefs(
    Expression<bool> Function($$StockTransfersTableTableFilterComposer f) f,
  ) {
    final $$StockTransfersTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stockTransfersTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StockTransfersTableTableFilterComposer(
            $db: $db,
            $table: $db.stockTransfersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> auditLogsTableRefs(
    Expression<bool> Function($$AuditLogsTableTableFilterComposer f) f,
  ) {
    final $$AuditLogsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.auditLogsTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AuditLogsTableTableFilterComposer(
            $db: $db,
            $table: $db.auditLogsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> notificationsTableRefs(
    Expression<bool> Function($$NotificationsTableTableFilterComposer f) f,
  ) {
    final $$NotificationsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.notificationsTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NotificationsTableTableFilterComposer(
            $db: $db,
            $table: $db.notificationsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WorkspacesTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $WorkspacesTableTable> {
  $$WorkspacesTableTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationalState => $composableBuilder(
    column: $table.operationalState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get auditRetentionState => $composableBuilder(
    column: $table.auditRetentionState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localLifecycleState => $composableBuilder(
    column: $table.localLifecycleState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WorkspacesTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $WorkspacesTableTable> {
  $$WorkspacesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operationalState => $composableBuilder(
    column: $table.operationalState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get auditRetentionState => $composableBuilder(
    column: $table.auditRetentionState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localLifecycleState => $composableBuilder(
    column: $table.localLifecycleState,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> warehousesTableRefs<T extends Object>(
    Expression<T> Function($$WarehousesTableTableAnnotationComposer a) f,
  ) {
    final $$WarehousesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.warehousesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WarehousesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.warehousesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> storageLocationsTableRefs<T extends Object>(
    Expression<T> Function($$StorageLocationsTableTableAnnotationComposer a) f,
  ) {
    final $$StorageLocationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> customRolesTableRefs<T extends Object>(
    Expression<T> Function($$CustomRolesTableTableAnnotationComposer a) f,
  ) {
    final $$CustomRolesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customRolesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomRolesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.customRolesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workspaceMembershipsTableRefs<T extends Object>(
    Expression<T> Function($$WorkspaceMembershipsTableTableAnnotationComposer a)
    f,
  ) {
    final $$WorkspaceMembershipsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.workspaceMembershipsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$WorkspaceMembershipsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.workspaceMembershipsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> categoriesTableRefs<T extends Object>(
    Expression<T> Function($$CategoriesTableTableAnnotationComposer a) f,
  ) {
    final $$CategoriesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categoriesTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.categoriesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productsTableRefs<T extends Object>(
    Expression<T> Function($$ProductsTableTableAnnotationComposer a) f,
  ) {
    final $$ProductsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productPackagingConfigsTableRefs<T extends Object>(
    Expression<T> Function(
      $$ProductPackagingConfigsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$ProductPackagingConfigsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productPackagingConfigsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductPackagingConfigsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.productPackagingConfigsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> physicalBatchesTableRefs<T extends Object>(
    Expression<T> Function($$PhysicalBatchesTableTableAnnotationComposer a) f,
  ) {
    final $$PhysicalBatchesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.physicalBatchesTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PhysicalBatchesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.physicalBatchesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoryBalancesTableRefs<T extends Object>(
    Expression<T> Function($$InventoryBalancesTableTableAnnotationComposer a) f,
  ) {
    final $$InventoryBalancesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryBalancesTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryBalancesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryBalancesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoryReservationsTableRefs<T extends Object>(
    Expression<T> Function(
      $$InventoryReservationsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$InventoryReservationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryReservationsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryReservationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryReservationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> stockTransactionsTableRefs<T extends Object>(
    Expression<T> Function($$StockTransactionsTableTableAnnotationComposer a) f,
  ) {
    final $$StockTransactionsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.stockTransactionsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StockTransactionsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.stockTransactionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> transactionUnitSnapshotsTableRefs<T extends Object>(
    Expression<T> Function(
      $$TransactionUnitSnapshotsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$TransactionUnitSnapshotsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionUnitSnapshotsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionUnitSnapshotsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionUnitSnapshotsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> transactionReversalsTableRefs<T extends Object>(
    Expression<T> Function($$TransactionReversalsTableTableAnnotationComposer a)
    f,
  ) {
    final $$TransactionReversalsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionReversalsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionReversalsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionReversalsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> stockTransfersTableRefs<T extends Object>(
    Expression<T> Function($$StockTransfersTableTableAnnotationComposer a) f,
  ) {
    final $$StockTransfersTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.stockTransfersTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StockTransfersTableTableAnnotationComposer(
                $db: $db,
                $table: $db.stockTransfersTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> auditLogsTableRefs<T extends Object>(
    Expression<T> Function($$AuditLogsTableTableAnnotationComposer a) f,
  ) {
    final $$AuditLogsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.auditLogsTable,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AuditLogsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.auditLogsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> notificationsTableRefs<T extends Object>(
    Expression<T> Function($$NotificationsTableTableAnnotationComposer a) f,
  ) {
    final $$NotificationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.notificationsTable,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$NotificationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.notificationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$WorkspacesTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $WorkspacesTableTable,
          WorkspaceRow,
          $$WorkspacesTableTableFilterComposer,
          $$WorkspacesTableTableOrderingComposer,
          $$WorkspacesTableTableAnnotationComposer,
          $$WorkspacesTableTableCreateCompanionBuilder,
          $$WorkspacesTableTableUpdateCompanionBuilder,
          (WorkspaceRow, $$WorkspacesTableTableReferences),
          WorkspaceRow,
          PrefetchHooks Function({
            bool warehousesTableRefs,
            bool storageLocationsTableRefs,
            bool customRolesTableRefs,
            bool workspaceMembershipsTableRefs,
            bool categoriesTableRefs,
            bool productsTableRefs,
            bool productPackagingConfigsTableRefs,
            bool physicalBatchesTableRefs,
            bool inventoryBalancesTableRefs,
            bool inventoryReservationsTableRefs,
            bool stockTransactionsTableRefs,
            bool transactionUnitSnapshotsTableRefs,
            bool transactionReversalsTableRefs,
            bool stockTransfersTableRefs,
            bool auditLogsTableRefs,
            bool notificationsTableRefs,
          })
        > {
  $$WorkspacesTableTableTableManager(
    _$SmartInventoryDatabase db,
    $WorkspacesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkspacesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkspacesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorkspacesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> operationalState = const Value.absent(),
                Value<String> auditRetentionState = const Value.absent(),
                Value<String> localLifecycleState = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkspacesTableCompanion(
                id: id,
                name: name,
                code: code,
                currencyCode: currencyCode,
                operationalState: operationalState,
                auditRetentionState: auditRetentionState,
                localLifecycleState: localLifecycleState,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String code,
                Value<String> currencyCode = const Value.absent(),
                Value<String> operationalState = const Value.absent(),
                Value<String> auditRetentionState = const Value.absent(),
                Value<String> localLifecycleState = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => WorkspacesTableCompanion.insert(
                id: id,
                name: name,
                code: code,
                currencyCode: currencyCode,
                operationalState: operationalState,
                auditRetentionState: auditRetentionState,
                localLifecycleState: localLifecycleState,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkspacesTableTable, WorkspaceRow>(table),
                  $$WorkspacesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                warehousesTableRefs = false,
                storageLocationsTableRefs = false,
                customRolesTableRefs = false,
                workspaceMembershipsTableRefs = false,
                categoriesTableRefs = false,
                productsTableRefs = false,
                productPackagingConfigsTableRefs = false,
                physicalBatchesTableRefs = false,
                inventoryBalancesTableRefs = false,
                inventoryReservationsTableRefs = false,
                stockTransactionsTableRefs = false,
                transactionUnitSnapshotsTableRefs = false,
                transactionReversalsTableRefs = false,
                stockTransfersTableRefs = false,
                auditLogsTableRefs = false,
                notificationsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (warehousesTableRefs) db.warehousesTable,
                    if (storageLocationsTableRefs) db.storageLocationsTable,
                    if (customRolesTableRefs) db.customRolesTable,
                    if (workspaceMembershipsTableRefs)
                      db.workspaceMembershipsTable,
                    if (categoriesTableRefs) db.categoriesTable,
                    if (productsTableRefs) db.productsTable,
                    if (productPackagingConfigsTableRefs)
                      db.productPackagingConfigsTable,
                    if (physicalBatchesTableRefs) db.physicalBatchesTable,
                    if (inventoryBalancesTableRefs) db.inventoryBalancesTable,
                    if (inventoryReservationsTableRefs)
                      db.inventoryReservationsTable,
                    if (stockTransactionsTableRefs) db.stockTransactionsTable,
                    if (transactionUnitSnapshotsTableRefs)
                      db.transactionUnitSnapshotsTable,
                    if (transactionReversalsTableRefs)
                      db.transactionReversalsTable,
                    if (stockTransfersTableRefs) db.stockTransfersTable,
                    if (auditLogsTableRefs) db.auditLogsTable,
                    if (notificationsTableRefs) db.notificationsTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (warehousesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          WarehouseRow,
                          $WarehousesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._warehousesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).warehousesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (storageLocationsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          StorageLocationRow,
                          $StorageLocationsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._storageLocationsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).storageLocationsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (customRolesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          CustomRoleRow,
                          $CustomRolesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._customRolesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).customRolesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (workspaceMembershipsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          WorkspaceMembershipRow,
                          $WorkspaceMembershipsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._workspaceMembershipsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).workspaceMembershipsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (categoriesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          CategoryRow,
                          $CategoriesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._categoriesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).categoriesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (productsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          ProductRow,
                          $ProductsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._productsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).productsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (productPackagingConfigsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          ProductPackagingConfigRow,
                          $ProductPackagingConfigsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._productPackagingConfigsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).productPackagingConfigsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (physicalBatchesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          PhysicalBatchRow,
                          $PhysicalBatchesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._physicalBatchesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).physicalBatchesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (inventoryBalancesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          InventoryBalanceRow,
                          $InventoryBalancesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._inventoryBalancesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryBalancesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (inventoryReservationsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          InventoryReservationRow,
                          $InventoryReservationsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._inventoryReservationsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryReservationsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (stockTransactionsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          StockTransactionRow,
                          $StockTransactionsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._stockTransactionsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).stockTransactionsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (transactionUnitSnapshotsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          TransactionUnitSnapshotRow,
                          $TransactionUnitSnapshotsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._transactionUnitSnapshotsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionUnitSnapshotsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (transactionReversalsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          TransactionReversalRow,
                          $TransactionReversalsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._transactionReversalsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionReversalsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (stockTransfersTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          StockTransferRow,
                          $StockTransfersTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._stockTransfersTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).stockTransfersTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (auditLogsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          AuditLogRow,
                          $AuditLogsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._auditLogsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).auditLogsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (notificationsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WorkspaceRow,
                          $WorkspacesTableTable,
                          NotificationRow,
                          $NotificationsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableTableReferences
                              ._notificationsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).notificationsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$WorkspacesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $WorkspacesTableTable,
      WorkspaceRow,
      $$WorkspacesTableTableFilterComposer,
      $$WorkspacesTableTableOrderingComposer,
      $$WorkspacesTableTableAnnotationComposer,
      $$WorkspacesTableTableCreateCompanionBuilder,
      $$WorkspacesTableTableUpdateCompanionBuilder,
      (WorkspaceRow, $$WorkspacesTableTableReferences),
      WorkspaceRow,
      PrefetchHooks Function({
        bool warehousesTableRefs,
        bool storageLocationsTableRefs,
        bool customRolesTableRefs,
        bool workspaceMembershipsTableRefs,
        bool categoriesTableRefs,
        bool productsTableRefs,
        bool productPackagingConfigsTableRefs,
        bool physicalBatchesTableRefs,
        bool inventoryBalancesTableRefs,
        bool inventoryReservationsTableRefs,
        bool stockTransactionsTableRefs,
        bool transactionUnitSnapshotsTableRefs,
        bool transactionReversalsTableRefs,
        bool stockTransfersTableRefs,
        bool auditLogsTableRefs,
        bool notificationsTableRefs,
      })
    >;
typedef $$WarehousesTableTableCreateCompanionBuilder =
    WarehousesTableCompanion Function({
      required String id,
      required String workspaceId,
      required String code,
      required String name,
      Value<String> address,
      Value<String> status,
      Value<int> version,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$WarehousesTableTableUpdateCompanionBuilder =
    WarehousesTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> code,
      Value<String> name,
      Value<String> address,
      Value<String> status,
      Value<int> version,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$WarehousesTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $WarehousesTableTable,
          WarehouseRow
        > {
  $$WarehousesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'warehouses__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $StorageLocationsTableTable,
    List<StorageLocationRow>
  >
  _storageLocationsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.storageLocationsTable,
        aliasName: 'warehouses__id__storage_locations__warehouse_id',
      );

  $$StorageLocationsTableTableProcessedTableManager
  get storageLocationsTableRefs {
    final manager = $$StorageLocationsTableTableTableManager(
      $_db,
      $_db.storageLocationsTable,
    ).filter((f) => f.warehouseId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _storageLocationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$WarehousesTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $WarehousesTableTable> {
  $$WarehousesTableTableFilterComposer({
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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> storageLocationsTableRefs(
    Expression<bool> Function($$StorageLocationsTableTableFilterComposer f) f,
  ) {
    final $$StorageLocationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.warehouseId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableFilterComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$WarehousesTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $WarehousesTableTable> {
  $$WarehousesTableTableOrderingComposer({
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WarehousesTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $WarehousesTableTable> {
  $$WarehousesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> storageLocationsTableRefs<T extends Object>(
    Expression<T> Function($$StorageLocationsTableTableAnnotationComposer a) f,
  ) {
    final $$StorageLocationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.warehouseId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$WarehousesTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $WarehousesTableTable,
          WarehouseRow,
          $$WarehousesTableTableFilterComposer,
          $$WarehousesTableTableOrderingComposer,
          $$WarehousesTableTableAnnotationComposer,
          $$WarehousesTableTableCreateCompanionBuilder,
          $$WarehousesTableTableUpdateCompanionBuilder,
          (WarehouseRow, $$WarehousesTableTableReferences),
          WarehouseRow,
          PrefetchHooks Function({
            bool workspaceId,
            bool storageLocationsTableRefs,
          })
        > {
  $$WarehousesTableTableTableManager(
    _$SmartInventoryDatabase db,
    $WarehousesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WarehousesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WarehousesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WarehousesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WarehousesTableCompanion(
                id: id,
                workspaceId: workspaceId,
                code: code,
                name: name,
                address: address,
                status: status,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String code,
                required String name,
                Value<String> address = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => WarehousesTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                code: code,
                name: name,
                address: address,
                status: status,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WarehousesTableTable, WarehouseRow>(table),
                  $$WarehousesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({workspaceId = false, storageLocationsTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (storageLocationsTableRefs) db.storageLocationsTable,
                  ],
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable: $$WarehousesTableTableReferences
                                ._workspaceIdTable(db),
                            referencedColumn: $$WarehousesTableTableReferences
                                ._workspaceIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (storageLocationsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          WarehouseRow,
                          $WarehousesTableTable,
                          StorageLocationRow,
                          $StorageLocationsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$WarehousesTableTableReferences
                              ._storageLocationsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WarehousesTableTableReferences(
                                db,
                                table,
                                p0,
                              ).storageLocationsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'warehouse_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$WarehousesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $WarehousesTableTable,
      WarehouseRow,
      $$WarehousesTableTableFilterComposer,
      $$WarehousesTableTableOrderingComposer,
      $$WarehousesTableTableAnnotationComposer,
      $$WarehousesTableTableCreateCompanionBuilder,
      $$WarehousesTableTableUpdateCompanionBuilder,
      (WarehouseRow, $$WarehousesTableTableReferences),
      WarehouseRow,
      PrefetchHooks Function({bool workspaceId, bool storageLocationsTableRefs})
    >;
typedef $$StorageLocationsTableTableCreateCompanionBuilder =
    StorageLocationsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String warehouseId,
      required String code,
      required String name,
      Value<String> zone,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String> status,
      Value<int> version,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$StorageLocationsTableTableUpdateCompanionBuilder =
    StorageLocationsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> warehouseId,
      Value<String> code,
      Value<String> name,
      Value<String> zone,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String> status,
      Value<int> version,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$StorageLocationsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $StorageLocationsTableTable,
          StorageLocationRow
        > {
  $$StorageLocationsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'storage_locations__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $WarehousesTableTable _warehouseIdTable(_$SmartInventoryDatabase db) =>
      db.warehousesTable.createAlias(
        'storage_locations__warehouse_id__warehouses__id',
      );

  $$WarehousesTableTableProcessedTableManager get warehouseId {
    final $_column = $_itemColumn<String>('warehouse_id')!;

    final manager = $$WarehousesTableTableTableManager(
      $_db,
      $_db.warehousesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_warehouseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $InventoryBalancesTableTable,
    List<InventoryBalanceRow>
  >
  _inventoryBalancesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.inventoryBalancesTable,
        aliasName: 'storage_locations__id__inventory_balances__location_id',
      );

  $$InventoryBalancesTableTableProcessedTableManager
  get inventoryBalancesTableRefs {
    final manager = $$InventoryBalancesTableTableTableManager(
      $_db,
      $_db.inventoryBalancesTable,
    ).filter((f) => f.locationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _inventoryBalancesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InventoryReservationsTableTable,
    List<InventoryReservationRow>
  >
  _inventoryReservationsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.inventoryReservationsTable,
        aliasName: 'storage_locations__id__inventory_reservations__location_id',
      );

  $$InventoryReservationsTableTableProcessedTableManager
  get inventoryReservationsTableRefs {
    final manager = $$InventoryReservationsTableTableTableManager(
      $_db,
      $_db.inventoryReservationsTable,
    ).filter((f) => f.locationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _inventoryReservationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StorageLocationsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $StorageLocationsTableTable> {
  $$StorageLocationsTableTableFilterComposer({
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

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WarehousesTableTableFilterComposer get warehouseId {
    final $$WarehousesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.warehouseId,
      referencedTable: $db.warehousesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WarehousesTableTableFilterComposer(
            $db: $db,
            $table: $db.warehousesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> inventoryBalancesTableRefs(
    Expression<bool> Function($$InventoryBalancesTableTableFilterComposer f) f,
  ) {
    final $$InventoryBalancesTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryBalancesTable,
          getReferencedColumn: (t) => t.locationId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryBalancesTableTableFilterComposer(
                $db: $db,
                $table: $db.inventoryBalancesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> inventoryReservationsTableRefs(
    Expression<bool> Function($$InventoryReservationsTableTableFilterComposer f)
    f,
  ) {
    final $$InventoryReservationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryReservationsTable,
          getReferencedColumn: (t) => t.locationId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryReservationsTableTableFilterComposer(
                $db: $db,
                $table: $db.inventoryReservationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$StorageLocationsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $StorageLocationsTableTable> {
  $$StorageLocationsTableTableOrderingComposer({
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

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WarehousesTableTableOrderingComposer get warehouseId {
    final $$WarehousesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.warehouseId,
      referencedTable: $db.warehousesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WarehousesTableTableOrderingComposer(
            $db: $db,
            $table: $db.warehousesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StorageLocationsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $StorageLocationsTableTable> {
  $$StorageLocationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get zone =>
      $composableBuilder(column: $table.zone, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$WarehousesTableTableAnnotationComposer get warehouseId {
    final $$WarehousesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.warehouseId,
      referencedTable: $db.warehousesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WarehousesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.warehousesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> inventoryBalancesTableRefs<T extends Object>(
    Expression<T> Function($$InventoryBalancesTableTableAnnotationComposer a) f,
  ) {
    final $$InventoryBalancesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryBalancesTable,
          getReferencedColumn: (t) => t.locationId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryBalancesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryBalancesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoryReservationsTableRefs<T extends Object>(
    Expression<T> Function(
      $$InventoryReservationsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$InventoryReservationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryReservationsTable,
          getReferencedColumn: (t) => t.locationId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryReservationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryReservationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$StorageLocationsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $StorageLocationsTableTable,
          StorageLocationRow,
          $$StorageLocationsTableTableFilterComposer,
          $$StorageLocationsTableTableOrderingComposer,
          $$StorageLocationsTableTableAnnotationComposer,
          $$StorageLocationsTableTableCreateCompanionBuilder,
          $$StorageLocationsTableTableUpdateCompanionBuilder,
          (StorageLocationRow, $$StorageLocationsTableTableReferences),
          StorageLocationRow,
          PrefetchHooks Function({
            bool workspaceId,
            bool warehouseId,
            bool inventoryBalancesTableRefs,
            bool inventoryReservationsTableRefs,
          })
        > {
  $$StorageLocationsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $StorageLocationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StorageLocationsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StorageLocationsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StorageLocationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> warehouseId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> zone = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StorageLocationsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                warehouseId: warehouseId,
                code: code,
                name: name,
                zone: zone,
                latitude: latitude,
                longitude: longitude,
                status: status,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String warehouseId,
                required String code,
                required String name,
                Value<String> zone = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StorageLocationsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                warehouseId: warehouseId,
                code: code,
                name: name,
                zone: zone,
                latitude: latitude,
                longitude: longitude,
                status: status,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StorageLocationsTableTable, StorageLocationRow>(
                    table,
                  ),
                  $$StorageLocationsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                workspaceId = false,
                warehouseId = false,
                inventoryBalancesTableRefs = false,
                inventoryReservationsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (inventoryBalancesTableRefs) db.inventoryBalancesTable,
                    if (inventoryReservationsTableRefs)
                      db.inventoryReservationsTable,
                  ],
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable:
                                $$StorageLocationsTableTableReferences
                                    ._workspaceIdTable(db),
                            referencedColumn:
                                $$StorageLocationsTableTableReferences
                                    ._workspaceIdTable(db)
                                    .id,
                          ) as T;
                        }
                        if (warehouseId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.warehouseId,
                            referencedTable:
                                $$StorageLocationsTableTableReferences
                                    ._warehouseIdTable(db),
                            referencedColumn:
                                $$StorageLocationsTableTableReferences
                                    ._warehouseIdTable(db)
                                    .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (inventoryBalancesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          StorageLocationRow,
                          $StorageLocationsTableTable,
                          InventoryBalanceRow,
                          $InventoryBalancesTableTable
                        >(
                          currentTable: table,
                          referencedTable:
                              $$StorageLocationsTableTableReferences
                                  ._inventoryBalancesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StorageLocationsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryBalancesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'location_id',
                          typedResults: items,
                        ),
                      if (inventoryReservationsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          StorageLocationRow,
                          $StorageLocationsTableTable,
                          InventoryReservationRow,
                          $InventoryReservationsTableTable
                        >(
                          currentTable: table,
                          referencedTable:
                              $$StorageLocationsTableTableReferences
                                  ._inventoryReservationsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$StorageLocationsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryReservationsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'location_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$StorageLocationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $StorageLocationsTableTable,
      StorageLocationRow,
      $$StorageLocationsTableTableFilterComposer,
      $$StorageLocationsTableTableOrderingComposer,
      $$StorageLocationsTableTableAnnotationComposer,
      $$StorageLocationsTableTableCreateCompanionBuilder,
      $$StorageLocationsTableTableUpdateCompanionBuilder,
      (StorageLocationRow, $$StorageLocationsTableTableReferences),
      StorageLocationRow,
      PrefetchHooks Function({
        bool workspaceId,
        bool warehouseId,
        bool inventoryBalancesTableRefs,
        bool inventoryReservationsTableRefs,
      })
    >;
typedef $$CustomRolesTableTableCreateCompanionBuilder =
    CustomRolesTableCompanion Function({
      required String id,
      required String workspaceId,
      required String name,
      Value<String> description,
      required String permissionsJson,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$CustomRolesTableTableUpdateCompanionBuilder =
    CustomRolesTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> name,
      Value<String> description,
      Value<String> permissionsJson,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$CustomRolesTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $CustomRolesTableTable,
          CustomRoleRow
        > {
  $$CustomRolesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'custom_roles__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CustomRolesTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $CustomRolesTableTable> {
  $$CustomRolesTableTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomRolesTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $CustomRolesTableTable> {
  $$CustomRolesTableTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomRolesTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $CustomRolesTableTable> {
  $$CustomRolesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomRolesTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $CustomRolesTableTable,
          CustomRoleRow,
          $$CustomRolesTableTableFilterComposer,
          $$CustomRolesTableTableOrderingComposer,
          $$CustomRolesTableTableAnnotationComposer,
          $$CustomRolesTableTableCreateCompanionBuilder,
          $$CustomRolesTableTableUpdateCompanionBuilder,
          (CustomRoleRow, $$CustomRolesTableTableReferences),
          CustomRoleRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$CustomRolesTableTableTableManager(
    _$SmartInventoryDatabase db,
    $CustomRolesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomRolesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomRolesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomRolesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> permissionsJson = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomRolesTableCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                description: description,
                permissionsJson: permissionsJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                Value<String> description = const Value.absent(),
                required String permissionsJson,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomRolesTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                description: description,
                permissionsJson: permissionsJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomRolesTableTable, CustomRoleRow>(table),
                  $$CustomRolesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$CustomRolesTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$CustomRolesTableTableReferences
                            ._workspaceIdTable(db)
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

typedef $$CustomRolesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $CustomRolesTableTable,
      CustomRoleRow,
      $$CustomRolesTableTableFilterComposer,
      $$CustomRolesTableTableOrderingComposer,
      $$CustomRolesTableTableAnnotationComposer,
      $$CustomRolesTableTableCreateCompanionBuilder,
      $$CustomRolesTableTableUpdateCompanionBuilder,
      (CustomRoleRow, $$CustomRolesTableTableReferences),
      CustomRoleRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$WorkspaceMembershipsTableTableCreateCompanionBuilder =
    WorkspaceMembershipsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String userId,
      required String userDisplayName,
      required String userEmail,
      required String role,
      Value<String?> customRoleName,
      required String status,
      Value<int> version,
      required String joinedAt,
      Value<String?> revokedAt,
      Value<int> rowid,
    });
typedef $$WorkspaceMembershipsTableTableUpdateCompanionBuilder =
    WorkspaceMembershipsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> userId,
      Value<String> userDisplayName,
      Value<String> userEmail,
      Value<String> role,
      Value<String?> customRoleName,
      Value<String> status,
      Value<int> version,
      Value<String> joinedAt,
      Value<String?> revokedAt,
      Value<int> rowid,
    });

final class $$WorkspaceMembershipsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $WorkspaceMembershipsTableTable,
          WorkspaceMembershipRow
        > {
  $$WorkspaceMembershipsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'workspace_memberships__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WorkspaceMembershipsTableTableFilterComposer
    extends
        Composer<_$SmartInventoryDatabase, $WorkspaceMembershipsTableTable> {
  $$WorkspaceMembershipsTableTableFilterComposer({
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

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userDisplayName => $composableBuilder(
    column: $table.userDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userEmail => $composableBuilder(
    column: $table.userEmail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customRoleName => $composableBuilder(
    column: $table.customRoleName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get joinedAt => $composableBuilder(
    column: $table.joinedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkspaceMembershipsTableTableOrderingComposer
    extends
        Composer<_$SmartInventoryDatabase, $WorkspaceMembershipsTableTable> {
  $$WorkspaceMembershipsTableTableOrderingComposer({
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

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userDisplayName => $composableBuilder(
    column: $table.userDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userEmail => $composableBuilder(
    column: $table.userEmail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customRoleName => $composableBuilder(
    column: $table.customRoleName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get joinedAt => $composableBuilder(
    column: $table.joinedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revokedAt => $composableBuilder(
    column: $table.revokedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkspaceMembershipsTableTableAnnotationComposer
    extends
        Composer<_$SmartInventoryDatabase, $WorkspaceMembershipsTableTable> {
  $$WorkspaceMembershipsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get userDisplayName => $composableBuilder(
    column: $table.userDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userEmail =>
      $composableBuilder(column: $table.userEmail, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get customRoleName => $composableBuilder(
    column: $table.customRoleName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get joinedAt =>
      $composableBuilder(column: $table.joinedAt, builder: (column) => column);

  GeneratedColumn<String> get revokedAt =>
      $composableBuilder(column: $table.revokedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkspaceMembershipsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $WorkspaceMembershipsTableTable,
          WorkspaceMembershipRow,
          $$WorkspaceMembershipsTableTableFilterComposer,
          $$WorkspaceMembershipsTableTableOrderingComposer,
          $$WorkspaceMembershipsTableTableAnnotationComposer,
          $$WorkspaceMembershipsTableTableCreateCompanionBuilder,
          $$WorkspaceMembershipsTableTableUpdateCompanionBuilder,
          (WorkspaceMembershipRow, $$WorkspaceMembershipsTableTableReferences),
          WorkspaceMembershipRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$WorkspaceMembershipsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $WorkspaceMembershipsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkspaceMembershipsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$WorkspaceMembershipsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$WorkspaceMembershipsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> userDisplayName = const Value.absent(),
                Value<String> userEmail = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String?> customRoleName = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> joinedAt = const Value.absent(),
                Value<String?> revokedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkspaceMembershipsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                userId: userId,
                userDisplayName: userDisplayName,
                userEmail: userEmail,
                role: role,
                customRoleName: customRoleName,
                status: status,
                version: version,
                joinedAt: joinedAt,
                revokedAt: revokedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String userId,
                required String userDisplayName,
                required String userEmail,
                required String role,
                Value<String?> customRoleName = const Value.absent(),
                required String status,
                Value<int> version = const Value.absent(),
                required String joinedAt,
                Value<String?> revokedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkspaceMembershipsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                userId: userId,
                userDisplayName: userDisplayName,
                userEmail: userEmail,
                role: role,
                customRoleName: customRoleName,
                status: status,
                version: version,
                joinedAt: joinedAt,
                revokedAt: revokedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $WorkspaceMembershipsTableTable,
                    WorkspaceMembershipRow
                  >(table),
                  $$WorkspaceMembershipsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable:
                            $$WorkspaceMembershipsTableTableReferences
                                ._workspaceIdTable(db),
                        referencedColumn:
                            $$WorkspaceMembershipsTableTableReferences
                                ._workspaceIdTable(db)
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

typedef $$WorkspaceMembershipsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $WorkspaceMembershipsTableTable,
      WorkspaceMembershipRow,
      $$WorkspaceMembershipsTableTableFilterComposer,
      $$WorkspaceMembershipsTableTableOrderingComposer,
      $$WorkspaceMembershipsTableTableAnnotationComposer,
      $$WorkspaceMembershipsTableTableCreateCompanionBuilder,
      $$WorkspaceMembershipsTableTableUpdateCompanionBuilder,
      (WorkspaceMembershipRow, $$WorkspaceMembershipsTableTableReferences),
      WorkspaceMembershipRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$CategoriesTableTableCreateCompanionBuilder =
    CategoriesTableCompanion Function({
      required String id,
      required String workspaceId,
      required String name,
      Value<String> description,
      Value<bool> isArchived,
      Value<int> version,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$CategoriesTableTableUpdateCompanionBuilder =
    CategoriesTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> name,
      Value<String> description,
      Value<bool> isArchived,
      Value<int> version,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$CategoriesTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $CategoriesTableTable,
          CategoryRow
        > {
  $$CategoriesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'categories__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CategoriesTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $CategoriesTableTable> {
  $$CategoriesTableTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $CategoriesTableTable> {
  $$CategoriesTableTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $CategoriesTableTable> {
  $$CategoriesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $CategoriesTableTable,
          CategoryRow,
          $$CategoriesTableTableFilterComposer,
          $$CategoriesTableTableOrderingComposer,
          $$CategoriesTableTableAnnotationComposer,
          $$CategoriesTableTableCreateCompanionBuilder,
          $$CategoriesTableTableUpdateCompanionBuilder,
          (CategoryRow, $$CategoriesTableTableReferences),
          CategoryRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$CategoriesTableTableTableManager(
    _$SmartInventoryDatabase db,
    $CategoriesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesTableCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                description: description,
                isArchived: isArchived,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                Value<String> description = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CategoriesTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                description: description,
                isArchived: isArchived,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTableTable, CategoryRow>(table),
                  $$CategoriesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$CategoriesTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$CategoriesTableTableReferences
                            ._workspaceIdTable(db)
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

typedef $$CategoriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $CategoriesTableTable,
      CategoryRow,
      $$CategoriesTableTableFilterComposer,
      $$CategoriesTableTableOrderingComposer,
      $$CategoriesTableTableAnnotationComposer,
      $$CategoriesTableTableCreateCompanionBuilder,
      $$CategoriesTableTableUpdateCompanionBuilder,
      (CategoryRow, $$CategoriesTableTableReferences),
      CategoryRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$ProductsTableTableCreateCompanionBuilder =
    ProductsTableCompanion Function({
      required String id,
      required String workspaceId,
      Value<String?> categoryId,
      required String sku,
      required String name,
      Value<String?> primaryBarcode,
      required String baseUomId,
      required String baseUomCode,
      required String baseDimension,
      Value<bool> isBatchTracked,
      Value<bool> allowFractional,
      Value<int> maxDecimalPlaces,
      Value<int> lowStockThresholdScaled,
      Value<bool> isArchived,
      Value<int> version,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$ProductsTableTableUpdateCompanionBuilder =
    ProductsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String?> categoryId,
      Value<String> sku,
      Value<String> name,
      Value<String?> primaryBarcode,
      Value<String> baseUomId,
      Value<String> baseUomCode,
      Value<String> baseDimension,
      Value<bool> isBatchTracked,
      Value<bool> allowFractional,
      Value<int> maxDecimalPlaces,
      Value<int> lowStockThresholdScaled,
      Value<bool> isArchived,
      Value<int> version,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$ProductsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $ProductsTableTable,
          ProductRow
        > {
  $$ProductsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias('products__workspace_id__workspaces__id');

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $ProductPackagingConfigsTableTable,
    List<ProductPackagingConfigRow>
  >
  _productPackagingConfigsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.productPackagingConfigsTable,
        aliasName: 'products__id__product_packaging_configurations__product_id',
      );

  $$ProductPackagingConfigsTableTableProcessedTableManager
  get productPackagingConfigsTableRefs {
    final manager = $$ProductPackagingConfigsTableTableTableManager(
      $_db,
      $_db.productPackagingConfigsTable,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _productPackagingConfigsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PhysicalBatchesTableTable, List<PhysicalBatchRow>>
  _physicalBatchesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.physicalBatchesTable,
        aliasName: 'products__id__physical_batches__product_id',
      );

  $$PhysicalBatchesTableTableProcessedTableManager
  get physicalBatchesTableRefs {
    final manager = $$PhysicalBatchesTableTableTableManager(
      $_db,
      $_db.physicalBatchesTable,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _physicalBatchesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InventoryBalancesTableTable,
    List<InventoryBalanceRow>
  >
  _inventoryBalancesTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.inventoryBalancesTable,
        aliasName: 'products__id__inventory_balances__product_id',
      );

  $$InventoryBalancesTableTableProcessedTableManager
  get inventoryBalancesTableRefs {
    final manager = $$InventoryBalancesTableTableTableManager(
      $_db,
      $_db.inventoryBalancesTable,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _inventoryBalancesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InventoryReservationsTableTable,
    List<InventoryReservationRow>
  >
  _inventoryReservationsTableRefsTable(_$SmartInventoryDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.inventoryReservationsTable,
        aliasName: 'products__id__inventory_reservations__product_id',
      );

  $$InventoryReservationsTableTableProcessedTableManager
  get inventoryReservationsTableRefs {
    final manager = $$InventoryReservationsTableTableTableManager(
      $_db,
      $_db.inventoryReservationsTable,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _inventoryReservationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProductsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $ProductsTableTable> {
  $$ProductsTableTableFilterComposer({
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

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryBarcode => $composableBuilder(
    column: $table.primaryBarcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUomId => $composableBuilder(
    column: $table.baseUomId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUomCode => $composableBuilder(
    column: $table.baseUomCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseDimension => $composableBuilder(
    column: $table.baseDimension,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBatchTracked => $composableBuilder(
    column: $table.isBatchTracked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowFractional => $composableBuilder(
    column: $table.allowFractional,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxDecimalPlaces => $composableBuilder(
    column: $table.maxDecimalPlaces,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lowStockThresholdScaled => $composableBuilder(
    column: $table.lowStockThresholdScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> productPackagingConfigsTableRefs(
    Expression<bool> Function(
      $$ProductPackagingConfigsTableTableFilterComposer f,
    )
    f,
  ) {
    final $$ProductPackagingConfigsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productPackagingConfigsTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductPackagingConfigsTableTableFilterComposer(
                $db: $db,
                $table: $db.productPackagingConfigsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> physicalBatchesTableRefs(
    Expression<bool> Function($$PhysicalBatchesTableTableFilterComposer f) f,
  ) {
    final $$PhysicalBatchesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.physicalBatchesTable,
      getReferencedColumn: (t) => t.productId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhysicalBatchesTableTableFilterComposer(
            $db: $db,
            $table: $db.physicalBatchesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> inventoryBalancesTableRefs(
    Expression<bool> Function($$InventoryBalancesTableTableFilterComposer f) f,
  ) {
    final $$InventoryBalancesTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryBalancesTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryBalancesTableTableFilterComposer(
                $db: $db,
                $table: $db.inventoryBalancesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> inventoryReservationsTableRefs(
    Expression<bool> Function($$InventoryReservationsTableTableFilterComposer f)
    f,
  ) {
    final $$InventoryReservationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryReservationsTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryReservationsTableTableFilterComposer(
                $db: $db,
                $table: $db.inventoryReservationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ProductsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $ProductsTableTable> {
  $$ProductsTableTableOrderingComposer({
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

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryBarcode => $composableBuilder(
    column: $table.primaryBarcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUomId => $composableBuilder(
    column: $table.baseUomId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUomCode => $composableBuilder(
    column: $table.baseUomCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseDimension => $composableBuilder(
    column: $table.baseDimension,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBatchTracked => $composableBuilder(
    column: $table.isBatchTracked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowFractional => $composableBuilder(
    column: $table.allowFractional,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxDecimalPlaces => $composableBuilder(
    column: $table.maxDecimalPlaces,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lowStockThresholdScaled => $composableBuilder(
    column: $table.lowStockThresholdScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $ProductsTableTable> {
  $$ProductsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get primaryBarcode => $composableBuilder(
    column: $table.primaryBarcode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseUomId =>
      $composableBuilder(column: $table.baseUomId, builder: (column) => column);

  GeneratedColumn<String> get baseUomCode => $composableBuilder(
    column: $table.baseUomCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseDimension => $composableBuilder(
    column: $table.baseDimension,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isBatchTracked => $composableBuilder(
    column: $table.isBatchTracked,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowFractional => $composableBuilder(
    column: $table.allowFractional,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxDecimalPlaces => $composableBuilder(
    column: $table.maxDecimalPlaces,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lowStockThresholdScaled => $composableBuilder(
    column: $table.lowStockThresholdScaled,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> productPackagingConfigsTableRefs<T extends Object>(
    Expression<T> Function(
      $$ProductPackagingConfigsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$ProductPackagingConfigsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.productPackagingConfigsTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ProductPackagingConfigsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.productPackagingConfigsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> physicalBatchesTableRefs<T extends Object>(
    Expression<T> Function($$PhysicalBatchesTableTableAnnotationComposer a) f,
  ) {
    final $$PhysicalBatchesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.physicalBatchesTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$PhysicalBatchesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.physicalBatchesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoryBalancesTableRefs<T extends Object>(
    Expression<T> Function($$InventoryBalancesTableTableAnnotationComposer a) f,
  ) {
    final $$InventoryBalancesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryBalancesTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryBalancesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryBalancesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> inventoryReservationsTableRefs<T extends Object>(
    Expression<T> Function(
      $$InventoryReservationsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$InventoryReservationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.inventoryReservationsTable,
          getReferencedColumn: (t) => t.productId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InventoryReservationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.inventoryReservationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ProductsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $ProductsTableTable,
          ProductRow,
          $$ProductsTableTableFilterComposer,
          $$ProductsTableTableOrderingComposer,
          $$ProductsTableTableAnnotationComposer,
          $$ProductsTableTableCreateCompanionBuilder,
          $$ProductsTableTableUpdateCompanionBuilder,
          (ProductRow, $$ProductsTableTableReferences),
          ProductRow,
          PrefetchHooks Function({
            bool workspaceId,
            bool productPackagingConfigsTableRefs,
            bool physicalBatchesTableRefs,
            bool inventoryBalancesTableRefs,
            bool inventoryReservationsTableRefs,
          })
        > {
  $$ProductsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $ProductsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> sku = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> primaryBarcode = const Value.absent(),
                Value<String> baseUomId = const Value.absent(),
                Value<String> baseUomCode = const Value.absent(),
                Value<String> baseDimension = const Value.absent(),
                Value<bool> isBatchTracked = const Value.absent(),
                Value<bool> allowFractional = const Value.absent(),
                Value<int> maxDecimalPlaces = const Value.absent(),
                Value<int> lowStockThresholdScaled = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                categoryId: categoryId,
                sku: sku,
                name: name,
                primaryBarcode: primaryBarcode,
                baseUomId: baseUomId,
                baseUomCode: baseUomCode,
                baseDimension: baseDimension,
                isBatchTracked: isBatchTracked,
                allowFractional: allowFractional,
                maxDecimalPlaces: maxDecimalPlaces,
                lowStockThresholdScaled: lowStockThresholdScaled,
                isArchived: isArchived,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                Value<String?> categoryId = const Value.absent(),
                required String sku,
                required String name,
                Value<String?> primaryBarcode = const Value.absent(),
                required String baseUomId,
                required String baseUomCode,
                required String baseDimension,
                Value<bool> isBatchTracked = const Value.absent(),
                Value<bool> allowFractional = const Value.absent(),
                Value<int> maxDecimalPlaces = const Value.absent(),
                Value<int> lowStockThresholdScaled = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ProductsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                categoryId: categoryId,
                sku: sku,
                name: name,
                primaryBarcode: primaryBarcode,
                baseUomId: baseUomId,
                baseUomCode: baseUomCode,
                baseDimension: baseDimension,
                isBatchTracked: isBatchTracked,
                allowFractional: allowFractional,
                maxDecimalPlaces: maxDecimalPlaces,
                lowStockThresholdScaled: lowStockThresholdScaled,
                isArchived: isArchived,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProductsTableTable, ProductRow>(table),
                  $$ProductsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                workspaceId = false,
                productPackagingConfigsTableRefs = false,
                physicalBatchesTableRefs = false,
                inventoryBalancesTableRefs = false,
                inventoryReservationsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productPackagingConfigsTableRefs)
                      db.productPackagingConfigsTable,
                    if (physicalBatchesTableRefs) db.physicalBatchesTable,
                    if (inventoryBalancesTableRefs) db.inventoryBalancesTable,
                    if (inventoryReservationsTableRefs)
                      db.inventoryReservationsTable,
                  ],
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable: $$ProductsTableTableReferences
                                ._workspaceIdTable(db),
                            referencedColumn: $$ProductsTableTableReferences
                                ._workspaceIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productPackagingConfigsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          ProductRow,
                          $ProductsTableTable,
                          ProductPackagingConfigRow,
                          $ProductPackagingConfigsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableTableReferences
                              ._productPackagingConfigsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).productPackagingConfigsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (physicalBatchesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          ProductRow,
                          $ProductsTableTable,
                          PhysicalBatchRow,
                          $PhysicalBatchesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableTableReferences
                              ._physicalBatchesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).physicalBatchesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (inventoryBalancesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          ProductRow,
                          $ProductsTableTable,
                          InventoryBalanceRow,
                          $InventoryBalancesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableTableReferences
                              ._inventoryBalancesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryBalancesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                      if (inventoryReservationsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          ProductRow,
                          $ProductsTableTable,
                          InventoryReservationRow,
                          $InventoryReservationsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$ProductsTableTableReferences
                              ._inventoryReservationsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ProductsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).inventoryReservationsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'product_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ProductsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $ProductsTableTable,
      ProductRow,
      $$ProductsTableTableFilterComposer,
      $$ProductsTableTableOrderingComposer,
      $$ProductsTableTableAnnotationComposer,
      $$ProductsTableTableCreateCompanionBuilder,
      $$ProductsTableTableUpdateCompanionBuilder,
      (ProductRow, $$ProductsTableTableReferences),
      ProductRow,
      PrefetchHooks Function({
        bool workspaceId,
        bool productPackagingConfigsTableRefs,
        bool physicalBatchesTableRefs,
        bool inventoryBalancesTableRefs,
        bool inventoryReservationsTableRefs,
      })
    >;
typedef $$ProductPackagingConfigsTableTableCreateCompanionBuilder =
    ProductPackagingConfigsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String productId,
      required String packageCode,
      required int conversionNumerator,
      required int conversionDenominator,
      Value<int> version,
      Value<bool> isActive,
      required String effectiveFrom,
      Value<int> rowid,
    });
typedef $$ProductPackagingConfigsTableTableUpdateCompanionBuilder =
    ProductPackagingConfigsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> productId,
      Value<String> packageCode,
      Value<int> conversionNumerator,
      Value<int> conversionDenominator,
      Value<int> version,
      Value<bool> isActive,
      Value<String> effectiveFrom,
      Value<int> rowid,
    });

final class $$ProductPackagingConfigsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $ProductPackagingConfigsTableTable,
          ProductPackagingConfigRow
        > {
  $$ProductPackagingConfigsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'product_packaging_configurations__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ProductsTableTable _productIdTable(_$SmartInventoryDatabase db) =>
      db.productsTable.createAlias(
        'product_packaging_configurations__product_id__products__id',
      );

  $$ProductsTableTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableTableManager(
      $_db,
      $_db.productsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductPackagingConfigsTableTableFilterComposer
    extends
        Composer<_$SmartInventoryDatabase, $ProductPackagingConfigsTableTable> {
  $$ProductPackagingConfigsTableTableFilterComposer({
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

  ColumnFilters<String> get packageCode => $composableBuilder(
    column: $table.packageCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conversionNumerator => $composableBuilder(
    column: $table.conversionNumerator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conversionDenominator => $composableBuilder(
    column: $table.conversionDenominator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableFilterComposer get productId {
    final $$ProductsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableFilterComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPackagingConfigsTableTableOrderingComposer
    extends
        Composer<_$SmartInventoryDatabase, $ProductPackagingConfigsTableTable> {
  $$ProductPackagingConfigsTableTableOrderingComposer({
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

  ColumnOrderings<String> get packageCode => $composableBuilder(
    column: $table.packageCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conversionNumerator => $composableBuilder(
    column: $table.conversionNumerator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conversionDenominator => $composableBuilder(
    column: $table.conversionDenominator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableOrderingComposer get productId {
    final $$ProductsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableOrderingComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPackagingConfigsTableTableAnnotationComposer
    extends
        Composer<_$SmartInventoryDatabase, $ProductPackagingConfigsTableTable> {
  $$ProductPackagingConfigsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get packageCode => $composableBuilder(
    column: $table.packageCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get conversionNumerator => $composableBuilder(
    column: $table.conversionNumerator,
    builder: (column) => column,
  );

  GeneratedColumn<int> get conversionDenominator => $composableBuilder(
    column: $table.conversionDenominator,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => column,
  );

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableAnnotationComposer get productId {
    final $$ProductsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductPackagingConfigsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $ProductPackagingConfigsTableTable,
          ProductPackagingConfigRow,
          $$ProductPackagingConfigsTableTableFilterComposer,
          $$ProductPackagingConfigsTableTableOrderingComposer,
          $$ProductPackagingConfigsTableTableAnnotationComposer,
          $$ProductPackagingConfigsTableTableCreateCompanionBuilder,
          $$ProductPackagingConfigsTableTableUpdateCompanionBuilder,
          (
            ProductPackagingConfigRow,
            $$ProductPackagingConfigsTableTableReferences,
          ),
          ProductPackagingConfigRow,
          PrefetchHooks Function({bool workspaceId, bool productId})
        > {
  $$ProductPackagingConfigsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $ProductPackagingConfigsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductPackagingConfigsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ProductPackagingConfigsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ProductPackagingConfigsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> packageCode = const Value.absent(),
                Value<int> conversionNumerator = const Value.absent(),
                Value<int> conversionDenominator = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> effectiveFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductPackagingConfigsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                packageCode: packageCode,
                conversionNumerator: conversionNumerator,
                conversionDenominator: conversionDenominator,
                version: version,
                isActive: isActive,
                effectiveFrom: effectiveFrom,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String productId,
                required String packageCode,
                required int conversionNumerator,
                required int conversionDenominator,
                Value<int> version = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required String effectiveFrom,
                Value<int> rowid = const Value.absent(),
              }) => ProductPackagingConfigsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                packageCode: packageCode,
                conversionNumerator: conversionNumerator,
                conversionDenominator: conversionDenominator,
                version: version,
                isActive: isActive,
                effectiveFrom: effectiveFrom,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ProductPackagingConfigsTableTable,
                    ProductPackagingConfigRow
                  >(table),
                  $$ProductPackagingConfigsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false, productId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable:
                            $$ProductPackagingConfigsTableTableReferences
                                ._workspaceIdTable(db),
                        referencedColumn:
                            $$ProductPackagingConfigsTableTableReferences
                                ._workspaceIdTable(db)
                                .id,
                      ) as T;
                    }
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable:
                            $$ProductPackagingConfigsTableTableReferences
                                ._productIdTable(db),
                        referencedColumn:
                            $$ProductPackagingConfigsTableTableReferences
                                ._productIdTable(db)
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

typedef $$ProductPackagingConfigsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $ProductPackagingConfigsTableTable,
      ProductPackagingConfigRow,
      $$ProductPackagingConfigsTableTableFilterComposer,
      $$ProductPackagingConfigsTableTableOrderingComposer,
      $$ProductPackagingConfigsTableTableAnnotationComposer,
      $$ProductPackagingConfigsTableTableCreateCompanionBuilder,
      $$ProductPackagingConfigsTableTableUpdateCompanionBuilder,
      (
        ProductPackagingConfigRow,
        $$ProductPackagingConfigsTableTableReferences,
      ),
      ProductPackagingConfigRow,
      PrefetchHooks Function({bool workspaceId, bool productId})
    >;
typedef $$PhysicalBatchesTableTableCreateCompanionBuilder =
    PhysicalBatchesTableCompanion Function({
      required String id,
      required String workspaceId,
      required String productId,
      required String batchNumber,
      Value<String?> expiryDate,
      Value<String> status,
      Value<int> version,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$PhysicalBatchesTableTableUpdateCompanionBuilder =
    PhysicalBatchesTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> productId,
      Value<String> batchNumber,
      Value<String?> expiryDate,
      Value<String> status,
      Value<int> version,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$PhysicalBatchesTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $PhysicalBatchesTableTable,
          PhysicalBatchRow
        > {
  $$PhysicalBatchesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'physical_batches__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ProductsTableTable _productIdTable(_$SmartInventoryDatabase db) => db
      .productsTable
      .createAlias('physical_batches__product_id__products__id');

  $$ProductsTableTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableTableManager(
      $_db,
      $_db.productsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PhysicalBatchesTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $PhysicalBatchesTableTable> {
  $$PhysicalBatchesTableTableFilterComposer({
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

  ColumnFilters<String> get batchNumber => $composableBuilder(
    column: $table.batchNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableFilterComposer get productId {
    final $$ProductsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableFilterComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhysicalBatchesTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $PhysicalBatchesTableTable> {
  $$PhysicalBatchesTableTableOrderingComposer({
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

  ColumnOrderings<String> get batchNumber => $composableBuilder(
    column: $table.batchNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableOrderingComposer get productId {
    final $$ProductsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableOrderingComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhysicalBatchesTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $PhysicalBatchesTableTable> {
  $$PhysicalBatchesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get batchNumber => $composableBuilder(
    column: $table.batchNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableAnnotationComposer get productId {
    final $$ProductsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhysicalBatchesTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $PhysicalBatchesTableTable,
          PhysicalBatchRow,
          $$PhysicalBatchesTableTableFilterComposer,
          $$PhysicalBatchesTableTableOrderingComposer,
          $$PhysicalBatchesTableTableAnnotationComposer,
          $$PhysicalBatchesTableTableCreateCompanionBuilder,
          $$PhysicalBatchesTableTableUpdateCompanionBuilder,
          (PhysicalBatchRow, $$PhysicalBatchesTableTableReferences),
          PhysicalBatchRow,
          PrefetchHooks Function({bool workspaceId, bool productId})
        > {
  $$PhysicalBatchesTableTableTableManager(
    _$SmartInventoryDatabase db,
    $PhysicalBatchesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhysicalBatchesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhysicalBatchesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PhysicalBatchesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> batchNumber = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhysicalBatchesTableCompanion(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                batchNumber: batchNumber,
                expiryDate: expiryDate,
                status: status,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String productId,
                required String batchNumber,
                Value<String?> expiryDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PhysicalBatchesTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                batchNumber: batchNumber,
                expiryDate: expiryDate,
                status: status,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PhysicalBatchesTableTable, PhysicalBatchRow>(
                    table,
                  ),
                  $$PhysicalBatchesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false, productId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$PhysicalBatchesTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$PhysicalBatchesTableTableReferences
                            ._workspaceIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable: $$PhysicalBatchesTableTableReferences
                            ._productIdTable(db),
                        referencedColumn: $$PhysicalBatchesTableTableReferences
                            ._productIdTable(db)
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

typedef $$PhysicalBatchesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $PhysicalBatchesTableTable,
      PhysicalBatchRow,
      $$PhysicalBatchesTableTableFilterComposer,
      $$PhysicalBatchesTableTableOrderingComposer,
      $$PhysicalBatchesTableTableAnnotationComposer,
      $$PhysicalBatchesTableTableCreateCompanionBuilder,
      $$PhysicalBatchesTableTableUpdateCompanionBuilder,
      (PhysicalBatchRow, $$PhysicalBatchesTableTableReferences),
      PhysicalBatchRow,
      PrefetchHooks Function({bool workspaceId, bool productId})
    >;
typedef $$InventoryBalancesTableTableCreateCompanionBuilder =
    InventoryBalancesTableCompanion Function({
      required String id,
      required String workspaceId,
      required String locationId,
      required String productId,
      Value<String?> physicalBatchId,
      Value<int> quantityScaled,
      Value<int> reservedQuantityScaled,
      Value<int> version,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$InventoryBalancesTableTableUpdateCompanionBuilder =
    InventoryBalancesTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> locationId,
      Value<String> productId,
      Value<String?> physicalBatchId,
      Value<int> quantityScaled,
      Value<int> reservedQuantityScaled,
      Value<int> version,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$InventoryBalancesTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $InventoryBalancesTableTable,
          InventoryBalanceRow
        > {
  $$InventoryBalancesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'inventory_balances__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $StorageLocationsTableTable _locationIdTable(
    _$SmartInventoryDatabase db,
  ) => db.storageLocationsTable.createAlias(
    'inventory_balances__location_id__storage_locations__id',
  );

  $$StorageLocationsTableTableProcessedTableManager get locationId {
    final $_column = $_itemColumn<String>('location_id')!;

    final manager = $$StorageLocationsTableTableTableManager(
      $_db,
      $_db.storageLocationsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_locationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ProductsTableTable _productIdTable(_$SmartInventoryDatabase db) => db
      .productsTable
      .createAlias('inventory_balances__product_id__products__id');

  $$ProductsTableTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableTableManager(
      $_db,
      $_db.productsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InventoryBalancesTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $InventoryBalancesTableTable> {
  $$InventoryBalancesTableTableFilterComposer({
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

  ColumnFilters<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantityScaled => $composableBuilder(
    column: $table.quantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reservedQuantityScaled => $composableBuilder(
    column: $table.reservedQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StorageLocationsTableTableFilterComposer get locationId {
    final $$StorageLocationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.locationId,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableFilterComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$ProductsTableTableFilterComposer get productId {
    final $$ProductsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableFilterComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InventoryBalancesTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $InventoryBalancesTableTable> {
  $$InventoryBalancesTableTableOrderingComposer({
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

  ColumnOrderings<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantityScaled => $composableBuilder(
    column: $table.quantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reservedQuantityScaled => $composableBuilder(
    column: $table.reservedQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StorageLocationsTableTableOrderingComposer get locationId {
    final $$StorageLocationsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.locationId,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableOrderingComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$ProductsTableTableOrderingComposer get productId {
    final $$ProductsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableOrderingComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InventoryBalancesTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $InventoryBalancesTableTable> {
  $$InventoryBalancesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quantityScaled => $composableBuilder(
    column: $table.quantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reservedQuantityScaled => $composableBuilder(
    column: $table.reservedQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StorageLocationsTableTableAnnotationComposer get locationId {
    final $$StorageLocationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.locationId,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$ProductsTableTableAnnotationComposer get productId {
    final $$ProductsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InventoryBalancesTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $InventoryBalancesTableTable,
          InventoryBalanceRow,
          $$InventoryBalancesTableTableFilterComposer,
          $$InventoryBalancesTableTableOrderingComposer,
          $$InventoryBalancesTableTableAnnotationComposer,
          $$InventoryBalancesTableTableCreateCompanionBuilder,
          $$InventoryBalancesTableTableUpdateCompanionBuilder,
          (InventoryBalanceRow, $$InventoryBalancesTableTableReferences),
          InventoryBalanceRow,
          PrefetchHooks Function({
            bool workspaceId,
            bool locationId,
            bool productId,
          })
        > {
  $$InventoryBalancesTableTableTableManager(
    _$SmartInventoryDatabase db,
    $InventoryBalancesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryBalancesTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$InventoryBalancesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$InventoryBalancesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> locationId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> physicalBatchId = const Value.absent(),
                Value<int> quantityScaled = const Value.absent(),
                Value<int> reservedQuantityScaled = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryBalancesTableCompanion(
                id: id,
                workspaceId: workspaceId,
                locationId: locationId,
                productId: productId,
                physicalBatchId: physicalBatchId,
                quantityScaled: quantityScaled,
                reservedQuantityScaled: reservedQuantityScaled,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String locationId,
                required String productId,
                Value<String?> physicalBatchId = const Value.absent(),
                Value<int> quantityScaled = const Value.absent(),
                Value<int> reservedQuantityScaled = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => InventoryBalancesTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                locationId: locationId,
                productId: productId,
                physicalBatchId: physicalBatchId,
                quantityScaled: quantityScaled,
                reservedQuantityScaled: reservedQuantityScaled,
                version: version,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $InventoryBalancesTableTable,
                    InventoryBalanceRow
                  >(table),
                  $$InventoryBalancesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({workspaceId = false, locationId = false, productId = false}) {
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable:
                                $$InventoryBalancesTableTableReferences
                                    ._workspaceIdTable(db),
                            referencedColumn:
                                $$InventoryBalancesTableTableReferences
                                    ._workspaceIdTable(db)
                                    .id,
                          ) as T;
                        }
                        if (locationId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.locationId,
                            referencedTable:
                                $$InventoryBalancesTableTableReferences
                                    ._locationIdTable(db),
                            referencedColumn:
                                $$InventoryBalancesTableTableReferences
                                    ._locationIdTable(db)
                                    .id,
                          ) as T;
                        }
                        if (productId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.productId,
                            referencedTable:
                                $$InventoryBalancesTableTableReferences
                                    ._productIdTable(db),
                            referencedColumn:
                                $$InventoryBalancesTableTableReferences
                                    ._productIdTable(db)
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

typedef $$InventoryBalancesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $InventoryBalancesTableTable,
      InventoryBalanceRow,
      $$InventoryBalancesTableTableFilterComposer,
      $$InventoryBalancesTableTableOrderingComposer,
      $$InventoryBalancesTableTableAnnotationComposer,
      $$InventoryBalancesTableTableCreateCompanionBuilder,
      $$InventoryBalancesTableTableUpdateCompanionBuilder,
      (InventoryBalanceRow, $$InventoryBalancesTableTableReferences),
      InventoryBalanceRow,
      PrefetchHooks Function({
        bool workspaceId,
        bool locationId,
        bool productId,
      })
    >;
typedef $$InventoryReservationsTableTableCreateCompanionBuilder =
    InventoryReservationsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String productId,
      required String locationId,
      Value<String?> physicalBatchId,
      required int quantityScaled,
      required String status,
      required String createdByUserId,
      Value<String> reason,
      required String createdAt,
      required String expiresAt,
      Value<int> rowid,
    });
typedef $$InventoryReservationsTableTableUpdateCompanionBuilder =
    InventoryReservationsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> productId,
      Value<String> locationId,
      Value<String?> physicalBatchId,
      Value<int> quantityScaled,
      Value<String> status,
      Value<String> createdByUserId,
      Value<String> reason,
      Value<String> createdAt,
      Value<String> expiresAt,
      Value<int> rowid,
    });

final class $$InventoryReservationsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $InventoryReservationsTableTable,
          InventoryReservationRow
        > {
  $$InventoryReservationsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'inventory_reservations__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ProductsTableTable _productIdTable(_$SmartInventoryDatabase db) => db
      .productsTable
      .createAlias('inventory_reservations__product_id__products__id');

  $$ProductsTableTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$ProductsTableTableTableManager(
      $_db,
      $_db.productsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $StorageLocationsTableTable _locationIdTable(
    _$SmartInventoryDatabase db,
  ) => db.storageLocationsTable.createAlias(
    'inventory_reservations__location_id__storage_locations__id',
  );

  $$StorageLocationsTableTableProcessedTableManager get locationId {
    final $_column = $_itemColumn<String>('location_id')!;

    final manager = $$StorageLocationsTableTableTableManager(
      $_db,
      $_db.storageLocationsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_locationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InventoryReservationsTableTableFilterComposer
    extends
        Composer<_$SmartInventoryDatabase, $InventoryReservationsTableTable> {
  $$InventoryReservationsTableTableFilterComposer({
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

  ColumnFilters<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantityScaled => $composableBuilder(
    column: $table.quantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableFilterComposer get productId {
    final $$ProductsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableFilterComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StorageLocationsTableTableFilterComposer get locationId {
    final $$StorageLocationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.locationId,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableFilterComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$InventoryReservationsTableTableOrderingComposer
    extends
        Composer<_$SmartInventoryDatabase, $InventoryReservationsTableTable> {
  $$InventoryReservationsTableTableOrderingComposer({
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

  ColumnOrderings<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantityScaled => $composableBuilder(
    column: $table.quantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableOrderingComposer get productId {
    final $$ProductsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableOrderingComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StorageLocationsTableTableOrderingComposer get locationId {
    final $$StorageLocationsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.locationId,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableOrderingComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$InventoryReservationsTableTableAnnotationComposer
    extends
        Composer<_$SmartInventoryDatabase, $InventoryReservationsTableTable> {
  $$InventoryReservationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quantityScaled => $composableBuilder(
    column: $table.quantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get createdByUserId => $composableBuilder(
    column: $table.createdByUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ProductsTableTableAnnotationComposer get productId {
    final $$ProductsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.productsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.productsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StorageLocationsTableTableAnnotationComposer get locationId {
    final $$StorageLocationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.locationId,
          referencedTable: $db.storageLocationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StorageLocationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.storageLocationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$InventoryReservationsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $InventoryReservationsTableTable,
          InventoryReservationRow,
          $$InventoryReservationsTableTableFilterComposer,
          $$InventoryReservationsTableTableOrderingComposer,
          $$InventoryReservationsTableTableAnnotationComposer,
          $$InventoryReservationsTableTableCreateCompanionBuilder,
          $$InventoryReservationsTableTableUpdateCompanionBuilder,
          (
            InventoryReservationRow,
            $$InventoryReservationsTableTableReferences,
          ),
          InventoryReservationRow,
          PrefetchHooks Function({
            bool workspaceId,
            bool productId,
            bool locationId,
          })
        > {
  $$InventoryReservationsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $InventoryReservationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryReservationsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$InventoryReservationsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$InventoryReservationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> locationId = const Value.absent(),
                Value<String?> physicalBatchId = const Value.absent(),
                Value<int> quantityScaled = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> createdByUserId = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> expiresAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryReservationsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                locationId: locationId,
                physicalBatchId: physicalBatchId,
                quantityScaled: quantityScaled,
                status: status,
                createdByUserId: createdByUserId,
                reason: reason,
                createdAt: createdAt,
                expiresAt: expiresAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String productId,
                required String locationId,
                Value<String?> physicalBatchId = const Value.absent(),
                required int quantityScaled,
                required String status,
                required String createdByUserId,
                Value<String> reason = const Value.absent(),
                required String createdAt,
                required String expiresAt,
                Value<int> rowid = const Value.absent(),
              }) => InventoryReservationsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                locationId: locationId,
                physicalBatchId: physicalBatchId,
                quantityScaled: quantityScaled,
                status: status,
                createdByUserId: createdByUserId,
                reason: reason,
                createdAt: createdAt,
                expiresAt: expiresAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $InventoryReservationsTableTable,
                    InventoryReservationRow
                  >(table),
                  $$InventoryReservationsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({workspaceId = false, productId = false, locationId = false}) {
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable:
                                $$InventoryReservationsTableTableReferences
                                    ._workspaceIdTable(db),
                            referencedColumn:
                                $$InventoryReservationsTableTableReferences
                                    ._workspaceIdTable(db)
                                    .id,
                          ) as T;
                        }
                        if (productId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.productId,
                            referencedTable:
                                $$InventoryReservationsTableTableReferences
                                    ._productIdTable(db),
                            referencedColumn:
                                $$InventoryReservationsTableTableReferences
                                    ._productIdTable(db)
                                    .id,
                          ) as T;
                        }
                        if (locationId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.locationId,
                            referencedTable:
                                $$InventoryReservationsTableTableReferences
                                    ._locationIdTable(db),
                            referencedColumn:
                                $$InventoryReservationsTableTableReferences
                                    ._locationIdTable(db)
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

typedef $$InventoryReservationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $InventoryReservationsTableTable,
      InventoryReservationRow,
      $$InventoryReservationsTableTableFilterComposer,
      $$InventoryReservationsTableTableOrderingComposer,
      $$InventoryReservationsTableTableAnnotationComposer,
      $$InventoryReservationsTableTableCreateCompanionBuilder,
      $$InventoryReservationsTableTableUpdateCompanionBuilder,
      (InventoryReservationRow, $$InventoryReservationsTableTableReferences),
      InventoryReservationRow,
      PrefetchHooks Function({
        bool workspaceId,
        bool productId,
        bool locationId,
      })
    >;
typedef $$StockTransactionsTableTableCreateCompanionBuilder =
    StockTransactionsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String transactionType,
      required String status,
      required String locationId,
      required String productId,
      Value<String?> physicalBatchId,
      required int canonicalQuantityDeltaScaled,
      required String unitSnapshotJson,
      Value<String> reason,
      required String actorDisplayName,
      required String actorRole,
      Value<String?> approverDisplayName,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$StockTransactionsTableTableUpdateCompanionBuilder =
    StockTransactionsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> transactionType,
      Value<String> status,
      Value<String> locationId,
      Value<String> productId,
      Value<String?> physicalBatchId,
      Value<int> canonicalQuantityDeltaScaled,
      Value<String> unitSnapshotJson,
      Value<String> reason,
      Value<String> actorDisplayName,
      Value<String> actorRole,
      Value<String?> approverDisplayName,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$StockTransactionsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $StockTransactionsTableTable,
          StockTransactionRow
        > {
  $$StockTransactionsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'stock_transactions__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StockTransactionsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $StockTransactionsTableTable> {
  $$StockTransactionsTableTableFilterComposer({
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

  ColumnFilters<String> get transactionType => $composableBuilder(
    column: $table.transactionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get canonicalQuantityDeltaScaled => $composableBuilder(
    column: $table.canonicalQuantityDeltaScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitSnapshotJson => $composableBuilder(
    column: $table.unitSnapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorRole => $composableBuilder(
    column: $table.actorRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get approverDisplayName => $composableBuilder(
    column: $table.approverDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockTransactionsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $StockTransactionsTableTable> {
  $$StockTransactionsTableTableOrderingComposer({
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

  ColumnOrderings<String> get transactionType => $composableBuilder(
    column: $table.transactionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get canonicalQuantityDeltaScaled => $composableBuilder(
    column: $table.canonicalQuantityDeltaScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitSnapshotJson => $composableBuilder(
    column: $table.unitSnapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorRole => $composableBuilder(
    column: $table.actorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get approverDisplayName => $composableBuilder(
    column: $table.approverDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockTransactionsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $StockTransactionsTableTable> {
  $$StockTransactionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get transactionType => $composableBuilder(
    column: $table.transactionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get locationId => $composableBuilder(
    column: $table.locationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get canonicalQuantityDeltaScaled => $composableBuilder(
    column: $table.canonicalQuantityDeltaScaled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitSnapshotJson => $composableBuilder(
    column: $table.unitSnapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actorRole =>
      $composableBuilder(column: $table.actorRole, builder: (column) => column);

  GeneratedColumn<String> get approverDisplayName => $composableBuilder(
    column: $table.approverDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockTransactionsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $StockTransactionsTableTable,
          StockTransactionRow,
          $$StockTransactionsTableTableFilterComposer,
          $$StockTransactionsTableTableOrderingComposer,
          $$StockTransactionsTableTableAnnotationComposer,
          $$StockTransactionsTableTableCreateCompanionBuilder,
          $$StockTransactionsTableTableUpdateCompanionBuilder,
          (StockTransactionRow, $$StockTransactionsTableTableReferences),
          StockTransactionRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$StockTransactionsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $StockTransactionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockTransactionsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$StockTransactionsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StockTransactionsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> transactionType = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> locationId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> physicalBatchId = const Value.absent(),
                Value<int> canonicalQuantityDeltaScaled = const Value.absent(),
                Value<String> unitSnapshotJson = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> actorDisplayName = const Value.absent(),
                Value<String> actorRole = const Value.absent(),
                Value<String?> approverDisplayName = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockTransactionsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                transactionType: transactionType,
                status: status,
                locationId: locationId,
                productId: productId,
                physicalBatchId: physicalBatchId,
                canonicalQuantityDeltaScaled: canonicalQuantityDeltaScaled,
                unitSnapshotJson: unitSnapshotJson,
                reason: reason,
                actorDisplayName: actorDisplayName,
                actorRole: actorRole,
                approverDisplayName: approverDisplayName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String transactionType,
                required String status,
                required String locationId,
                required String productId,
                Value<String?> physicalBatchId = const Value.absent(),
                required int canonicalQuantityDeltaScaled,
                required String unitSnapshotJson,
                Value<String> reason = const Value.absent(),
                required String actorDisplayName,
                required String actorRole,
                Value<String?> approverDisplayName = const Value.absent(),
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => StockTransactionsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                transactionType: transactionType,
                status: status,
                locationId: locationId,
                productId: productId,
                physicalBatchId: physicalBatchId,
                canonicalQuantityDeltaScaled: canonicalQuantityDeltaScaled,
                unitSnapshotJson: unitSnapshotJson,
                reason: reason,
                actorDisplayName: actorDisplayName,
                actorRole: actorRole,
                approverDisplayName: approverDisplayName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StockTransactionsTableTable,
                    StockTransactionRow
                  >(table),
                  $$StockTransactionsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$StockTransactionsTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn:
                            $$StockTransactionsTableTableReferences
                                ._workspaceIdTable(db)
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

typedef $$StockTransactionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $StockTransactionsTableTable,
      StockTransactionRow,
      $$StockTransactionsTableTableFilterComposer,
      $$StockTransactionsTableTableOrderingComposer,
      $$StockTransactionsTableTableAnnotationComposer,
      $$StockTransactionsTableTableCreateCompanionBuilder,
      $$StockTransactionsTableTableUpdateCompanionBuilder,
      (StockTransactionRow, $$StockTransactionsTableTableReferences),
      StockTransactionRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$TransactionUnitSnapshotsTableTableCreateCompanionBuilder =
    TransactionUnitSnapshotsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String transactionId,
      required String enteredUnitCode,
      required String baseUnitCode,
      required int conversionNumerator,
      required int conversionDenominator,
      required int enteredQuantityScaled,
      required int canonicalQuantityScaled,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$TransactionUnitSnapshotsTableTableUpdateCompanionBuilder =
    TransactionUnitSnapshotsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> transactionId,
      Value<String> enteredUnitCode,
      Value<String> baseUnitCode,
      Value<int> conversionNumerator,
      Value<int> conversionDenominator,
      Value<int> enteredQuantityScaled,
      Value<int> canonicalQuantityScaled,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$TransactionUnitSnapshotsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $TransactionUnitSnapshotsTableTable,
          TransactionUnitSnapshotRow
        > {
  $$TransactionUnitSnapshotsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'transaction_unit_snapshots__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionUnitSnapshotsTableTableFilterComposer
    extends
        Composer<
          _$SmartInventoryDatabase,
          $TransactionUnitSnapshotsTableTable
        > {
  $$TransactionUnitSnapshotsTableTableFilterComposer({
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

  ColumnFilters<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enteredUnitCode => $composableBuilder(
    column: $table.enteredUnitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUnitCode => $composableBuilder(
    column: $table.baseUnitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conversionNumerator => $composableBuilder(
    column: $table.conversionNumerator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get conversionDenominator => $composableBuilder(
    column: $table.conversionDenominator,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get enteredQuantityScaled => $composableBuilder(
    column: $table.enteredQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get canonicalQuantityScaled => $composableBuilder(
    column: $table.canonicalQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionUnitSnapshotsTableTableOrderingComposer
    extends
        Composer<
          _$SmartInventoryDatabase,
          $TransactionUnitSnapshotsTableTable
        > {
  $$TransactionUnitSnapshotsTableTableOrderingComposer({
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

  ColumnOrderings<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enteredUnitCode => $composableBuilder(
    column: $table.enteredUnitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUnitCode => $composableBuilder(
    column: $table.baseUnitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conversionNumerator => $composableBuilder(
    column: $table.conversionNumerator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get conversionDenominator => $composableBuilder(
    column: $table.conversionDenominator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get enteredQuantityScaled => $composableBuilder(
    column: $table.enteredQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get canonicalQuantityScaled => $composableBuilder(
    column: $table.canonicalQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionUnitSnapshotsTableTableAnnotationComposer
    extends
        Composer<
          _$SmartInventoryDatabase,
          $TransactionUnitSnapshotsTableTable
        > {
  $$TransactionUnitSnapshotsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get enteredUnitCode => $composableBuilder(
    column: $table.enteredUnitCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseUnitCode => $composableBuilder(
    column: $table.baseUnitCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get conversionNumerator => $composableBuilder(
    column: $table.conversionNumerator,
    builder: (column) => column,
  );

  GeneratedColumn<int> get conversionDenominator => $composableBuilder(
    column: $table.conversionDenominator,
    builder: (column) => column,
  );

  GeneratedColumn<int> get enteredQuantityScaled => $composableBuilder(
    column: $table.enteredQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get canonicalQuantityScaled => $composableBuilder(
    column: $table.canonicalQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionUnitSnapshotsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $TransactionUnitSnapshotsTableTable,
          TransactionUnitSnapshotRow,
          $$TransactionUnitSnapshotsTableTableFilterComposer,
          $$TransactionUnitSnapshotsTableTableOrderingComposer,
          $$TransactionUnitSnapshotsTableTableAnnotationComposer,
          $$TransactionUnitSnapshotsTableTableCreateCompanionBuilder,
          $$TransactionUnitSnapshotsTableTableUpdateCompanionBuilder,
          (
            TransactionUnitSnapshotRow,
            $$TransactionUnitSnapshotsTableTableReferences,
          ),
          TransactionUnitSnapshotRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$TransactionUnitSnapshotsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $TransactionUnitSnapshotsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionUnitSnapshotsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$TransactionUnitSnapshotsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TransactionUnitSnapshotsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> transactionId = const Value.absent(),
                Value<String> enteredUnitCode = const Value.absent(),
                Value<String> baseUnitCode = const Value.absent(),
                Value<int> conversionNumerator = const Value.absent(),
                Value<int> conversionDenominator = const Value.absent(),
                Value<int> enteredQuantityScaled = const Value.absent(),
                Value<int> canonicalQuantityScaled = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionUnitSnapshotsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                transactionId: transactionId,
                enteredUnitCode: enteredUnitCode,
                baseUnitCode: baseUnitCode,
                conversionNumerator: conversionNumerator,
                conversionDenominator: conversionDenominator,
                enteredQuantityScaled: enteredQuantityScaled,
                canonicalQuantityScaled: canonicalQuantityScaled,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String transactionId,
                required String enteredUnitCode,
                required String baseUnitCode,
                required int conversionNumerator,
                required int conversionDenominator,
                required int enteredQuantityScaled,
                required int canonicalQuantityScaled,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TransactionUnitSnapshotsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                transactionId: transactionId,
                enteredUnitCode: enteredUnitCode,
                baseUnitCode: baseUnitCode,
                conversionNumerator: conversionNumerator,
                conversionDenominator: conversionDenominator,
                enteredQuantityScaled: enteredQuantityScaled,
                canonicalQuantityScaled: canonicalQuantityScaled,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $TransactionUnitSnapshotsTableTable,
                    TransactionUnitSnapshotRow
                  >(table),
                  $$TransactionUnitSnapshotsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable:
                            $$TransactionUnitSnapshotsTableTableReferences
                                ._workspaceIdTable(db),
                        referencedColumn:
                            $$TransactionUnitSnapshotsTableTableReferences
                                ._workspaceIdTable(db)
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

typedef $$TransactionUnitSnapshotsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $TransactionUnitSnapshotsTableTable,
      TransactionUnitSnapshotRow,
      $$TransactionUnitSnapshotsTableTableFilterComposer,
      $$TransactionUnitSnapshotsTableTableOrderingComposer,
      $$TransactionUnitSnapshotsTableTableAnnotationComposer,
      $$TransactionUnitSnapshotsTableTableCreateCompanionBuilder,
      $$TransactionUnitSnapshotsTableTableUpdateCompanionBuilder,
      (
        TransactionUnitSnapshotRow,
        $$TransactionUnitSnapshotsTableTableReferences,
      ),
      TransactionUnitSnapshotRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$TransactionReversalsTableTableCreateCompanionBuilder =
    TransactionReversalsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String originalTransactionId,
      required String reversalTransactionId,
      required int reversedQuantityScaled,
      required String reason,
      required String actorDisplayName,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$TransactionReversalsTableTableUpdateCompanionBuilder =
    TransactionReversalsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> originalTransactionId,
      Value<String> reversalTransactionId,
      Value<int> reversedQuantityScaled,
      Value<String> reason,
      Value<String> actorDisplayName,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$TransactionReversalsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $TransactionReversalsTableTable,
          TransactionReversalRow
        > {
  $$TransactionReversalsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'transaction_reversals__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionReversalsTableTableFilterComposer
    extends
        Composer<_$SmartInventoryDatabase, $TransactionReversalsTableTable> {
  $$TransactionReversalsTableTableFilterComposer({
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

  ColumnFilters<String> get originalTransactionId => $composableBuilder(
    column: $table.originalTransactionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reversalTransactionId => $composableBuilder(
    column: $table.reversalTransactionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reversedQuantityScaled => $composableBuilder(
    column: $table.reversedQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionReversalsTableTableOrderingComposer
    extends
        Composer<_$SmartInventoryDatabase, $TransactionReversalsTableTable> {
  $$TransactionReversalsTableTableOrderingComposer({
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

  ColumnOrderings<String> get originalTransactionId => $composableBuilder(
    column: $table.originalTransactionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reversalTransactionId => $composableBuilder(
    column: $table.reversalTransactionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reversedQuantityScaled => $composableBuilder(
    column: $table.reversedQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionReversalsTableTableAnnotationComposer
    extends
        Composer<_$SmartInventoryDatabase, $TransactionReversalsTableTable> {
  $$TransactionReversalsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get originalTransactionId => $composableBuilder(
    column: $table.originalTransactionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reversalTransactionId => $composableBuilder(
    column: $table.reversalTransactionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reversedQuantityScaled => $composableBuilder(
    column: $table.reversedQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionReversalsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $TransactionReversalsTableTable,
          TransactionReversalRow,
          $$TransactionReversalsTableTableFilterComposer,
          $$TransactionReversalsTableTableOrderingComposer,
          $$TransactionReversalsTableTableAnnotationComposer,
          $$TransactionReversalsTableTableCreateCompanionBuilder,
          $$TransactionReversalsTableTableUpdateCompanionBuilder,
          (TransactionReversalRow, $$TransactionReversalsTableTableReferences),
          TransactionReversalRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$TransactionReversalsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $TransactionReversalsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionReversalsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$TransactionReversalsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$TransactionReversalsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> originalTransactionId = const Value.absent(),
                Value<String> reversalTransactionId = const Value.absent(),
                Value<int> reversedQuantityScaled = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> actorDisplayName = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionReversalsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                originalTransactionId: originalTransactionId,
                reversalTransactionId: reversalTransactionId,
                reversedQuantityScaled: reversedQuantityScaled,
                reason: reason,
                actorDisplayName: actorDisplayName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String originalTransactionId,
                required String reversalTransactionId,
                required int reversedQuantityScaled,
                required String reason,
                required String actorDisplayName,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TransactionReversalsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                originalTransactionId: originalTransactionId,
                reversalTransactionId: reversalTransactionId,
                reversedQuantityScaled: reversedQuantityScaled,
                reason: reason,
                actorDisplayName: actorDisplayName,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $TransactionReversalsTableTable,
                    TransactionReversalRow
                  >(table),
                  $$TransactionReversalsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable:
                            $$TransactionReversalsTableTableReferences
                                ._workspaceIdTable(db),
                        referencedColumn:
                            $$TransactionReversalsTableTableReferences
                                ._workspaceIdTable(db)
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

typedef $$TransactionReversalsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $TransactionReversalsTableTable,
      TransactionReversalRow,
      $$TransactionReversalsTableTableFilterComposer,
      $$TransactionReversalsTableTableOrderingComposer,
      $$TransactionReversalsTableTableAnnotationComposer,
      $$TransactionReversalsTableTableCreateCompanionBuilder,
      $$TransactionReversalsTableTableUpdateCompanionBuilder,
      (TransactionReversalRow, $$TransactionReversalsTableTableReferences),
      TransactionReversalRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$StockTransfersTableTableCreateCompanionBuilder =
    StockTransfersTableCompanion Function({
      required String id,
      required String workspaceId,
      required String productId,
      Value<String?> physicalBatchId,
      required String sourceLocationId,
      required String destinationLocationId,
      required int requestedQuantityScaled,
      Value<int> shippedQuantityScaled,
      Value<int> receivedQuantityScaled,
      Value<int> resolvedVarianceScaled,
      required String status,
      Value<int> version,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$StockTransfersTableTableUpdateCompanionBuilder =
    StockTransfersTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> productId,
      Value<String?> physicalBatchId,
      Value<String> sourceLocationId,
      Value<String> destinationLocationId,
      Value<int> requestedQuantityScaled,
      Value<int> shippedQuantityScaled,
      Value<int> receivedQuantityScaled,
      Value<int> resolvedVarianceScaled,
      Value<String> status,
      Value<int> version,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$StockTransfersTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $StockTransfersTableTable,
          StockTransferRow
        > {
  $$StockTransfersTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'stock_transfers__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StockTransfersTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $StockTransfersTableTable> {
  $$StockTransfersTableTableFilterComposer({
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

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceLocationId => $composableBuilder(
    column: $table.sourceLocationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationLocationId => $composableBuilder(
    column: $table.destinationLocationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requestedQuantityScaled => $composableBuilder(
    column: $table.requestedQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shippedQuantityScaled => $composableBuilder(
    column: $table.shippedQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedQuantityScaled => $composableBuilder(
    column: $table.receivedQuantityScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resolvedVarianceScaled => $composableBuilder(
    column: $table.resolvedVarianceScaled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockTransfersTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $StockTransfersTableTable> {
  $$StockTransfersTableTableOrderingComposer({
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

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceLocationId => $composableBuilder(
    column: $table.sourceLocationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationLocationId => $composableBuilder(
    column: $table.destinationLocationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requestedQuantityScaled => $composableBuilder(
    column: $table.requestedQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shippedQuantityScaled => $composableBuilder(
    column: $table.shippedQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedQuantityScaled => $composableBuilder(
    column: $table.receivedQuantityScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resolvedVarianceScaled => $composableBuilder(
    column: $table.resolvedVarianceScaled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockTransfersTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $StockTransfersTableTable> {
  $$StockTransfersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get physicalBatchId => $composableBuilder(
    column: $table.physicalBatchId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceLocationId => $composableBuilder(
    column: $table.sourceLocationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationLocationId => $composableBuilder(
    column: $table.destinationLocationId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get requestedQuantityScaled => $composableBuilder(
    column: $table.requestedQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get shippedQuantityScaled => $composableBuilder(
    column: $table.shippedQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedQuantityScaled => $composableBuilder(
    column: $table.receivedQuantityScaled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resolvedVarianceScaled => $composableBuilder(
    column: $table.resolvedVarianceScaled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StockTransfersTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $StockTransfersTableTable,
          StockTransferRow,
          $$StockTransfersTableTableFilterComposer,
          $$StockTransfersTableTableOrderingComposer,
          $$StockTransfersTableTableAnnotationComposer,
          $$StockTransfersTableTableCreateCompanionBuilder,
          $$StockTransfersTableTableUpdateCompanionBuilder,
          (StockTransferRow, $$StockTransfersTableTableReferences),
          StockTransferRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$StockTransfersTableTableTableManager(
    _$SmartInventoryDatabase db,
    $StockTransfersTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockTransfersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockTransfersTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StockTransfersTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> physicalBatchId = const Value.absent(),
                Value<String> sourceLocationId = const Value.absent(),
                Value<String> destinationLocationId = const Value.absent(),
                Value<int> requestedQuantityScaled = const Value.absent(),
                Value<int> shippedQuantityScaled = const Value.absent(),
                Value<int> receivedQuantityScaled = const Value.absent(),
                Value<int> resolvedVarianceScaled = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StockTransfersTableCompanion(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                physicalBatchId: physicalBatchId,
                sourceLocationId: sourceLocationId,
                destinationLocationId: destinationLocationId,
                requestedQuantityScaled: requestedQuantityScaled,
                shippedQuantityScaled: shippedQuantityScaled,
                receivedQuantityScaled: receivedQuantityScaled,
                resolvedVarianceScaled: resolvedVarianceScaled,
                status: status,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String productId,
                Value<String?> physicalBatchId = const Value.absent(),
                required String sourceLocationId,
                required String destinationLocationId,
                required int requestedQuantityScaled,
                Value<int> shippedQuantityScaled = const Value.absent(),
                Value<int> receivedQuantityScaled = const Value.absent(),
                Value<int> resolvedVarianceScaled = const Value.absent(),
                required String status,
                Value<int> version = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => StockTransfersTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                productId: productId,
                physicalBatchId: physicalBatchId,
                sourceLocationId: sourceLocationId,
                destinationLocationId: destinationLocationId,
                requestedQuantityScaled: requestedQuantityScaled,
                shippedQuantityScaled: shippedQuantityScaled,
                receivedQuantityScaled: receivedQuantityScaled,
                resolvedVarianceScaled: resolvedVarianceScaled,
                status: status,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StockTransfersTableTable, StockTransferRow>(
                    table,
                  ),
                  $$StockTransfersTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$StockTransfersTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$StockTransfersTableTableReferences
                            ._workspaceIdTable(db)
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

typedef $$StockTransfersTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $StockTransfersTableTable,
      StockTransferRow,
      $$StockTransfersTableTableFilterComposer,
      $$StockTransfersTableTableOrderingComposer,
      $$StockTransfersTableTableAnnotationComposer,
      $$StockTransfersTableTableCreateCompanionBuilder,
      $$StockTransfersTableTableUpdateCompanionBuilder,
      (StockTransferRow, $$StockTransfersTableTableReferences),
      StockTransferRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$AuditLogsTableTableCreateCompanionBuilder =
    AuditLogsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String actorDisplayName,
      required String actorRole,
      required String action,
      required String summary,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$AuditLogsTableTableUpdateCompanionBuilder =
    AuditLogsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> actorDisplayName,
      Value<String> actorRole,
      Value<String> action,
      Value<String> summary,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$AuditLogsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $AuditLogsTableTable,
          AuditLogRow
        > {
  $$AuditLogsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'audit_logs__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AuditLogsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $AuditLogsTableTable> {
  $$AuditLogsTableTableFilterComposer({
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

  ColumnFilters<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorRole => $composableBuilder(
    column: $table.actorRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AuditLogsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $AuditLogsTableTable> {
  $$AuditLogsTableTableOrderingComposer({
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

  ColumnOrderings<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorRole => $composableBuilder(
    column: $table.actorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AuditLogsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $AuditLogsTableTable> {
  $$AuditLogsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get actorDisplayName => $composableBuilder(
    column: $table.actorDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actorRole =>
      $composableBuilder(column: $table.actorRole, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AuditLogsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $AuditLogsTableTable,
          AuditLogRow,
          $$AuditLogsTableTableFilterComposer,
          $$AuditLogsTableTableOrderingComposer,
          $$AuditLogsTableTableAnnotationComposer,
          $$AuditLogsTableTableCreateCompanionBuilder,
          $$AuditLogsTableTableUpdateCompanionBuilder,
          (AuditLogRow, $$AuditLogsTableTableReferences),
          AuditLogRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$AuditLogsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $AuditLogsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditLogsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditLogsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditLogsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> actorDisplayName = const Value.absent(),
                Value<String> actorRole = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuditLogsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                actorDisplayName: actorDisplayName,
                actorRole: actorRole,
                action: action,
                summary: summary,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String actorDisplayName,
                required String actorRole,
                required String action,
                required String summary,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => AuditLogsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                actorDisplayName: actorDisplayName,
                actorRole: actorRole,
                action: action,
                summary: summary,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AuditLogsTableTable, AuditLogRow>(table),
                  $$AuditLogsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$AuditLogsTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$AuditLogsTableTableReferences
                            ._workspaceIdTable(db)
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

typedef $$AuditLogsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $AuditLogsTableTable,
      AuditLogRow,
      $$AuditLogsTableTableFilterComposer,
      $$AuditLogsTableTableOrderingComposer,
      $$AuditLogsTableTableAnnotationComposer,
      $$AuditLogsTableTableCreateCompanionBuilder,
      $$AuditLogsTableTableUpdateCompanionBuilder,
      (AuditLogRow, $$AuditLogsTableTableReferences),
      AuditLogRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$NotificationsTableTableCreateCompanionBuilder =
    NotificationsTableCompanion Function({
      required String id,
      required String workspaceId,
      required String title,
      required String body,
      required String severity,
      Value<String> readByUserIdsJson,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$NotificationsTableTableUpdateCompanionBuilder =
    NotificationsTableCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> title,
      Value<String> body,
      Value<String> severity,
      Value<String> readByUserIdsJson,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $$NotificationsTableTableReferences
    extends
        BaseReferences<
          _$SmartInventoryDatabase,
          $NotificationsTableTable,
          NotificationRow
        > {
  $$NotificationsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTableTable _workspaceIdTable(_$SmartInventoryDatabase db) =>
      db.workspacesTable.createAlias(
        'notifications__workspace_id__workspaces__id',
      );

  $$WorkspacesTableTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableTableManager(
      $_db,
      $_db.workspacesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$NotificationsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readByUserIdsJson => $composableBuilder(
    column: $table.readByUserIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableTableFilterComposer get workspaceId {
    final $$WorkspacesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableFilterComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readByUserIdsJson => $composableBuilder(
    column: $table.readByUserIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableTableOrderingComposer get workspaceId {
    final $$WorkspacesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableOrderingComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $NotificationsTableTable> {
  $$NotificationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get readByUserIdsJson => $composableBuilder(
    column: $table.readByUserIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspacesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.workspacesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $NotificationsTableTable,
          NotificationRow,
          $$NotificationsTableTableFilterComposer,
          $$NotificationsTableTableOrderingComposer,
          $$NotificationsTableTableAnnotationComposer,
          $$NotificationsTableTableCreateCompanionBuilder,
          $$NotificationsTableTableUpdateCompanionBuilder,
          (NotificationRow, $$NotificationsTableTableReferences),
          NotificationRow,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$NotificationsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $NotificationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<String> readByUserIdsJson = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationsTableCompanion(
                id: id,
                workspaceId: workspaceId,
                title: title,
                body: body,
                severity: severity,
                readByUserIdsJson: readByUserIdsJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String title,
                required String body,
                required String severity,
                Value<String> readByUserIdsJson = const Value.absent(),
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => NotificationsTableCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                title: title,
                body: body,
                severity: severity,
                readByUserIdsJson: readByUserIdsJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationsTableTable, NotificationRow>(table),
                  $$NotificationsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$NotificationsTableTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$NotificationsTableTableReferences
                            ._workspaceIdTable(db)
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

typedef $$NotificationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $NotificationsTableTable,
      NotificationRow,
      $$NotificationsTableTableFilterComposer,
      $$NotificationsTableTableOrderingComposer,
      $$NotificationsTableTableAnnotationComposer,
      $$NotificationsTableTableCreateCompanionBuilder,
      $$NotificationsTableTableUpdateCompanionBuilder,
      (NotificationRow, $$NotificationsTableTableReferences),
      NotificationRow,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$SyncQueueItemsTableTableCreateCompanionBuilder =
    SyncQueueItemsTableCompanion Function({
      required String operationId,
      required String workspaceId,
      required String aggregateKey,
      required String operationType,
      required String idempotencyKey,
      required String payloadHash,
      required String payloadJson,
      Value<int?> expectedVersion,
      required String status,
      Value<int> attemptCount,
      Value<int?> lastStatusCode,
      Value<String?> lastErrorMessage,
      Value<String?> nextRetryAt,
      Value<String?> conflictServerPayloadJson,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$SyncQueueItemsTableTableUpdateCompanionBuilder =
    SyncQueueItemsTableCompanion Function({
      Value<String> operationId,
      Value<String> workspaceId,
      Value<String> aggregateKey,
      Value<String> operationType,
      Value<String> idempotencyKey,
      Value<String> payloadHash,
      Value<String> payloadJson,
      Value<int?> expectedVersion,
      Value<String> status,
      Value<int> attemptCount,
      Value<int?> lastStatusCode,
      Value<String?> lastErrorMessage,
      Value<String?> nextRetryAt,
      Value<String?> conflictServerPayloadJson,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$SyncQueueItemsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $SyncQueueItemsTableTable> {
  $$SyncQueueItemsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aggregateKey => $composableBuilder(
    column: $table.aggregateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastStatusCode => $composableBuilder(
    column: $table.lastStatusCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conflictServerPayloadJson => $composableBuilder(
    column: $table.conflictServerPayloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncQueueItemsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $SyncQueueItemsTableTable> {
  $$SyncQueueItemsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aggregateKey => $composableBuilder(
    column: $table.aggregateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastStatusCode => $composableBuilder(
    column: $table.lastStatusCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conflictServerPayloadJson => $composableBuilder(
    column: $table.conflictServerPayloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncQueueItemsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $SyncQueueItemsTableTable> {
  $$SyncQueueItemsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get aggregateKey => $composableBuilder(
    column: $table.aggregateKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadHash => $composableBuilder(
    column: $table.payloadHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expectedVersion => $composableBuilder(
    column: $table.expectedVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastStatusCode => $composableBuilder(
    column: $table.lastStatusCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get conflictServerPayloadJson => $composableBuilder(
    column: $table.conflictServerPayloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncQueueItemsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $SyncQueueItemsTableTable,
          SyncQueueItemRow,
          $$SyncQueueItemsTableTableFilterComposer,
          $$SyncQueueItemsTableTableOrderingComposer,
          $$SyncQueueItemsTableTableAnnotationComposer,
          $$SyncQueueItemsTableTableCreateCompanionBuilder,
          $$SyncQueueItemsTableTableUpdateCompanionBuilder,
          (
            SyncQueueItemRow,
            BaseReferences<
              _$SmartInventoryDatabase,
              $SyncQueueItemsTableTable,
              SyncQueueItemRow
            >,
          ),
          SyncQueueItemRow,
          PrefetchHooks Function()
        > {
  $$SyncQueueItemsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $SyncQueueItemsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncQueueItemsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncQueueItemsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SyncQueueItemsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> aggregateKey = const Value.absent(),
                Value<String> operationType = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> payloadHash = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int?> expectedVersion = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<int?> lastStatusCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                Value<String?> nextRetryAt = const Value.absent(),
                Value<String?> conflictServerPayloadJson = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncQueueItemsTableCompanion(
                operationId: operationId,
                workspaceId: workspaceId,
                aggregateKey: aggregateKey,
                operationType: operationType,
                idempotencyKey: idempotencyKey,
                payloadHash: payloadHash,
                payloadJson: payloadJson,
                expectedVersion: expectedVersion,
                status: status,
                attemptCount: attemptCount,
                lastStatusCode: lastStatusCode,
                lastErrorMessage: lastErrorMessage,
                nextRetryAt: nextRetryAt,
                conflictServerPayloadJson: conflictServerPayloadJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required String workspaceId,
                required String aggregateKey,
                required String operationType,
                required String idempotencyKey,
                required String payloadHash,
                required String payloadJson,
                Value<int?> expectedVersion = const Value.absent(),
                required String status,
                Value<int> attemptCount = const Value.absent(),
                Value<int?> lastStatusCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                Value<String?> nextRetryAt = const Value.absent(),
                Value<String?> conflictServerPayloadJson = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncQueueItemsTableCompanion.insert(
                operationId: operationId,
                workspaceId: workspaceId,
                aggregateKey: aggregateKey,
                operationType: operationType,
                idempotencyKey: idempotencyKey,
                payloadHash: payloadHash,
                payloadJson: payloadJson,
                expectedVersion: expectedVersion,
                status: status,
                attemptCount: attemptCount,
                lastStatusCode: lastStatusCode,
                lastErrorMessage: lastErrorMessage,
                nextRetryAt: nextRetryAt,
                conflictServerPayloadJson: conflictServerPayloadJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncQueueItemsTableTable, SyncQueueItemRow>(
                    table,
                  ),
                  BaseReferences<
                    _$SmartInventoryDatabase,
                    $SyncQueueItemsTableTable,
                    SyncQueueItemRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncQueueItemsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $SyncQueueItemsTableTable,
      SyncQueueItemRow,
      $$SyncQueueItemsTableTableFilterComposer,
      $$SyncQueueItemsTableTableOrderingComposer,
      $$SyncQueueItemsTableTableAnnotationComposer,
      $$SyncQueueItemsTableTableCreateCompanionBuilder,
      $$SyncQueueItemsTableTableUpdateCompanionBuilder,
      (
        SyncQueueItemRow,
        BaseReferences<
          _$SmartInventoryDatabase,
          $SyncQueueItemsTableTable,
          SyncQueueItemRow
        >,
      ),
      SyncQueueItemRow,
      PrefetchHooks Function()
    >;
typedef $$SyncCheckpointsTableTableCreateCompanionBuilder =
    SyncCheckpointsTableCompanion Function({
      required String workspaceId,
      required String deviceId,
      Value<String?> lastCursor,
      required String lastSyncedAt,
      Value<int> serverSequence,
      Value<int> rowid,
    });
typedef $$SyncCheckpointsTableTableUpdateCompanionBuilder =
    SyncCheckpointsTableCompanion Function({
      Value<String> workspaceId,
      Value<String> deviceId,
      Value<String?> lastCursor,
      Value<String> lastSyncedAt,
      Value<int> serverSequence,
      Value<int> rowid,
    });

class $$SyncCheckpointsTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $SyncCheckpointsTableTable> {
  $$SyncCheckpointsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastCursor => $composableBuilder(
    column: $table.lastCursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverSequence => $composableBuilder(
    column: $table.serverSequence,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCheckpointsTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $SyncCheckpointsTableTable> {
  $$SyncCheckpointsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastCursor => $composableBuilder(
    column: $table.lastCursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverSequence => $composableBuilder(
    column: $table.serverSequence,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCheckpointsTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $SyncCheckpointsTableTable> {
  $$SyncCheckpointsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get lastCursor => $composableBuilder(
    column: $table.lastCursor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serverSequence => $composableBuilder(
    column: $table.serverSequence,
    builder: (column) => column,
  );
}

class $$SyncCheckpointsTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $SyncCheckpointsTableTable,
          SyncCheckpointRow,
          $$SyncCheckpointsTableTableFilterComposer,
          $$SyncCheckpointsTableTableOrderingComposer,
          $$SyncCheckpointsTableTableAnnotationComposer,
          $$SyncCheckpointsTableTableCreateCompanionBuilder,
          $$SyncCheckpointsTableTableUpdateCompanionBuilder,
          (
            SyncCheckpointRow,
            BaseReferences<
              _$SmartInventoryDatabase,
              $SyncCheckpointsTableTable,
              SyncCheckpointRow
            >,
          ),
          SyncCheckpointRow,
          PrefetchHooks Function()
        > {
  $$SyncCheckpointsTableTableTableManager(
    _$SmartInventoryDatabase db,
    $SyncCheckpointsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCheckpointsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCheckpointsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SyncCheckpointsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> workspaceId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> lastCursor = const Value.absent(),
                Value<String> lastSyncedAt = const Value.absent(),
                Value<int> serverSequence = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCheckpointsTableCompanion(
                workspaceId: workspaceId,
                deviceId: deviceId,
                lastCursor: lastCursor,
                lastSyncedAt: lastSyncedAt,
                serverSequence: serverSequence,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String workspaceId,
                required String deviceId,
                Value<String?> lastCursor = const Value.absent(),
                required String lastSyncedAt,
                Value<int> serverSequence = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCheckpointsTableCompanion.insert(
                workspaceId: workspaceId,
                deviceId: deviceId,
                lastCursor: lastCursor,
                lastSyncedAt: lastSyncedAt,
                serverSequence: serverSequence,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncCheckpointsTableTable, SyncCheckpointRow>(
                    table,
                  ),
                  BaseReferences<
                    _$SmartInventoryDatabase,
                    $SyncCheckpointsTableTable,
                    SyncCheckpointRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCheckpointsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $SyncCheckpointsTableTable,
      SyncCheckpointRow,
      $$SyncCheckpointsTableTableFilterComposer,
      $$SyncCheckpointsTableTableOrderingComposer,
      $$SyncCheckpointsTableTableAnnotationComposer,
      $$SyncCheckpointsTableTableCreateCompanionBuilder,
      $$SyncCheckpointsTableTableUpdateCompanionBuilder,
      (
        SyncCheckpointRow,
        BaseReferences<
          _$SmartInventoryDatabase,
          $SyncCheckpointsTableTable,
          SyncCheckpointRow
        >,
      ),
      SyncCheckpointRow,
      PrefetchHooks Function()
    >;
typedef $$LocalAppMetadataTableTableCreateCompanionBuilder =
    LocalAppMetadataTableCompanion Function({
      required String key,
      required String valueJson,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$LocalAppMetadataTableTableUpdateCompanionBuilder =
    LocalAppMetadataTableCompanion Function({
      Value<String> key,
      Value<String> valueJson,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$LocalAppMetadataTableTableFilterComposer
    extends Composer<_$SmartInventoryDatabase, $LocalAppMetadataTableTable> {
  $$LocalAppMetadataTableTableFilterComposer({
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

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalAppMetadataTableTableOrderingComposer
    extends Composer<_$SmartInventoryDatabase, $LocalAppMetadataTableTable> {
  $$LocalAppMetadataTableTableOrderingComposer({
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

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalAppMetadataTableTableAnnotationComposer
    extends Composer<_$SmartInventoryDatabase, $LocalAppMetadataTableTable> {
  $$LocalAppMetadataTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get valueJson =>
      $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalAppMetadataTableTableTableManager
    extends
        RootTableManager<
          _$SmartInventoryDatabase,
          $LocalAppMetadataTableTable,
          LocalAppMetadataRow,
          $$LocalAppMetadataTableTableFilterComposer,
          $$LocalAppMetadataTableTableOrderingComposer,
          $$LocalAppMetadataTableTableAnnotationComposer,
          $$LocalAppMetadataTableTableCreateCompanionBuilder,
          $$LocalAppMetadataTableTableUpdateCompanionBuilder,
          (
            LocalAppMetadataRow,
            BaseReferences<
              _$SmartInventoryDatabase,
              $LocalAppMetadataTableTable,
              LocalAppMetadataRow
            >,
          ),
          LocalAppMetadataRow,
          PrefetchHooks Function()
        > {
  $$LocalAppMetadataTableTableTableManager(
    _$SmartInventoryDatabase db,
    $LocalAppMetadataTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAppMetadataTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalAppMetadataTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalAppMetadataTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAppMetadataTableCompanion(
                key: key,
                valueJson: valueJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String valueJson,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalAppMetadataTableCompanion.insert(
                key: key,
                valueJson: valueJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAppMetadataTableTable, LocalAppMetadataRow>(
                    table,
                  ),
                  BaseReferences<
                    _$SmartInventoryDatabase,
                    $LocalAppMetadataTableTable,
                    LocalAppMetadataRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAppMetadataTableTableProcessedTableManager =
    ProcessedTableManager<
      _$SmartInventoryDatabase,
      $LocalAppMetadataTableTable,
      LocalAppMetadataRow,
      $$LocalAppMetadataTableTableFilterComposer,
      $$LocalAppMetadataTableTableOrderingComposer,
      $$LocalAppMetadataTableTableAnnotationComposer,
      $$LocalAppMetadataTableTableCreateCompanionBuilder,
      $$LocalAppMetadataTableTableUpdateCompanionBuilder,
      (
        LocalAppMetadataRow,
        BaseReferences<
          _$SmartInventoryDatabase,
          $LocalAppMetadataTableTable,
          LocalAppMetadataRow
        >,
      ),
      LocalAppMetadataRow,
      PrefetchHooks Function()
    >;

class $SmartInventoryDatabaseManager {
  final _$SmartInventoryDatabase _db;
  $SmartInventoryDatabaseManager(this._db);
  $$UnitsOfMeasureTableTableTableManager get unitsOfMeasureTable =>
      $$UnitsOfMeasureTableTableTableManager(_db, _db.unitsOfMeasureTable);
  $$WorkspacesTableTableTableManager get workspacesTable =>
      $$WorkspacesTableTableTableManager(_db, _db.workspacesTable);
  $$WarehousesTableTableTableManager get warehousesTable =>
      $$WarehousesTableTableTableManager(_db, _db.warehousesTable);
  $$StorageLocationsTableTableTableManager get storageLocationsTable =>
      $$StorageLocationsTableTableTableManager(_db, _db.storageLocationsTable);
  $$CustomRolesTableTableTableManager get customRolesTable =>
      $$CustomRolesTableTableTableManager(_db, _db.customRolesTable);
  $$WorkspaceMembershipsTableTableTableManager get workspaceMembershipsTable =>
      $$WorkspaceMembershipsTableTableTableManager(
        _db,
        _db.workspaceMembershipsTable,
      );
  $$CategoriesTableTableTableManager get categoriesTable =>
      $$CategoriesTableTableTableManager(_db, _db.categoriesTable);
  $$ProductsTableTableTableManager get productsTable =>
      $$ProductsTableTableTableManager(_db, _db.productsTable);
  $$ProductPackagingConfigsTableTableTableManager
  get productPackagingConfigsTable =>
      $$ProductPackagingConfigsTableTableTableManager(
        _db,
        _db.productPackagingConfigsTable,
      );
  $$PhysicalBatchesTableTableTableManager get physicalBatchesTable =>
      $$PhysicalBatchesTableTableTableManager(_db, _db.physicalBatchesTable);
  $$InventoryBalancesTableTableTableManager get inventoryBalancesTable =>
      $$InventoryBalancesTableTableTableManager(
        _db,
        _db.inventoryBalancesTable,
      );
  $$InventoryReservationsTableTableTableManager
  get inventoryReservationsTable =>
      $$InventoryReservationsTableTableTableManager(
        _db,
        _db.inventoryReservationsTable,
      );
  $$StockTransactionsTableTableTableManager get stockTransactionsTable =>
      $$StockTransactionsTableTableTableManager(
        _db,
        _db.stockTransactionsTable,
      );
  $$TransactionUnitSnapshotsTableTableTableManager
  get transactionUnitSnapshotsTable =>
      $$TransactionUnitSnapshotsTableTableTableManager(
        _db,
        _db.transactionUnitSnapshotsTable,
      );
  $$TransactionReversalsTableTableTableManager get transactionReversalsTable =>
      $$TransactionReversalsTableTableTableManager(
        _db,
        _db.transactionReversalsTable,
      );
  $$StockTransfersTableTableTableManager get stockTransfersTable =>
      $$StockTransfersTableTableTableManager(_db, _db.stockTransfersTable);
  $$AuditLogsTableTableTableManager get auditLogsTable =>
      $$AuditLogsTableTableTableManager(_db, _db.auditLogsTable);
  $$NotificationsTableTableTableManager get notificationsTable =>
      $$NotificationsTableTableTableManager(_db, _db.notificationsTable);
  $$SyncQueueItemsTableTableTableManager get syncQueueItemsTable =>
      $$SyncQueueItemsTableTableTableManager(_db, _db.syncQueueItemsTable);
  $$SyncCheckpointsTableTableTableManager get syncCheckpointsTable =>
      $$SyncCheckpointsTableTableTableManager(_db, _db.syncCheckpointsTable);
  $$LocalAppMetadataTableTableTableManager get localAppMetadataTable =>
      $$LocalAppMetadataTableTableTableManager(_db, _db.localAppMetadataTable);
}
