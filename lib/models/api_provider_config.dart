enum ProviderHealthStatus { unknown, healthy, degraded, down }

class ApiKeyEntry {
  final String id;
  final String label;
  final String value;
  final String headerName; // e.g., 'Authorization', 'x-api-key'
  final bool isBearer;
  final bool enabled;
  final int successCount;
  final int failureCount;
  final DateTime? cooldownUntil;
  final String? lastError;

  const ApiKeyEntry({
    required this.id,
    required this.label,
    required this.value,
    this.headerName = 'Authorization',
    this.isBearer = true,
    this.enabled = true,
    this.successCount = 0,
    this.failureCount = 0,
    this.cooldownUntil,
    this.lastError,
  });

  bool get isInCooldown =>
      cooldownUntil != null && cooldownUntil!.isAfter(DateTime.now());

  bool get isAvailable => enabled && value.trim().isNotEmpty && !isInCooldown;

  ApiKeyEntry copyWith({
    String? label,
    String? value,
    String? headerName,
    bool? isBearer,
    bool? enabled,
    int? successCount,
    int? failureCount,
    DateTime? cooldownUntil,
    bool clearCooldown = false,
    String? lastError,
  }) =>
      ApiKeyEntry(
        id: id,
        label: label ?? this.label,
        value: value ?? this.value,
        headerName: headerName ?? this.headerName,
        isBearer: isBearer ?? this.isBearer,
        enabled: enabled ?? this.enabled,
        successCount: successCount ?? this.successCount,
        failureCount: failureCount ?? this.failureCount,
        cooldownUntil: clearCooldown ? null : (cooldownUntil ?? this.cooldownUntil),
        lastError: clearCooldown ? null : (lastError ?? this.lastError),
      );

  factory ApiKeyEntry.fromJson(Map<String, dynamic> json) => ApiKeyEntry(
        id: json['id'] as String,
        label: (json['label'] ?? 'مفتاح API').toString(),
        value: (json['value'] ?? '').toString(),
        headerName: (json['headerName'] ?? 'Authorization').toString(),
        isBearer: (json['isBearer'] ?? true) as bool,
        enabled: (json['enabled'] ?? true) as bool,
        successCount: (json['successCount'] ?? 0) as int,
        failureCount: (json['failureCount'] ?? 0) as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'value': value,
        'headerName': headerName,
        'isBearer': isBearer,
        'enabled': enabled,
        'successCount': successCount,
        'failureCount': failureCount,
      };
}

class ApiProviderHealth {
  final String id;
  final String name;
  final String baseUrl;
  final String description;
  final ProviderHealthStatus status;
  final int? latencyMs;
  final int? statusCode;
  final String? message;
  final DateTime? lastChecked;

  const ApiProviderHealth({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.description,
    this.status = ProviderHealthStatus.unknown,
    this.latencyMs,
    this.statusCode,
    this.message,
    this.lastChecked,
  });

  ApiProviderHealth copyWith({
    String? baseUrl,
    ProviderHealthStatus? status,
    int? latencyMs,
    int? statusCode,
    String? message,
    DateTime? lastChecked,
  }) =>
      ApiProviderHealth(
        id: id,
        name: name,
        baseUrl: baseUrl ?? this.baseUrl,
        description: description,
        status: status ?? this.status,
        latencyMs: latencyMs ?? this.latencyMs,
        statusCode: statusCode ?? this.statusCode,
        message: message ?? this.message,
        lastChecked: lastChecked ?? this.lastChecked,
      );
}
