/// Response of `GET /health` (see packages/contracts/openapi.yaml).
class ApiHealth {
  const ApiHealth({
    required this.status,
    required this.app,
    required this.version,
  });

  factory ApiHealth.fromJson(Map<String, dynamic> json) => ApiHealth(
    status: json['status'] as String,
    app: json['app'] as String,
    version: json['version'] as String,
  );

  final String status;
  final String app;
  final String version;

  bool get isOk => status == 'ok';
}
