/// Generic application status model for Foundation state verification.
class AppStatus {
  final String appName;
  final String version;
  final bool isDatabaseReady;
  final bool isSecureStorageReady;

  const AppStatus({
    required this.appName,
    required this.version,
    required this.isDatabaseReady,
    required this.isSecureStorageReady,
  });
}
