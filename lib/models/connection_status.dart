// Connection state enum
enum DuckCLIConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

// Connection configuration
class ConnectionConfig {
  final String url;
  final String? token;
  final String name;
  final ConnectionType type;

  ConnectionConfig({
    required this.url,
    this.token,
    required this.name,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
        'url': url,
        'token': token,
        'name': name,
        'type': type.name,
      };

  factory ConnectionConfig.fromJson(Map<String, dynamic> json) {
    return ConnectionConfig(
      url: json['url'] ?? 'http://127.0.0.1:18789',
      token: json['token'],
      name: json['name'] ?? 'Local',
      type: ConnectionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ConnectionType.local,
      ),
    );
  }
}

enum ConnectionType {
  local,
  remote,
  tailscale,
}

// Duck-cli status response
class DuckCLIStatus {
  final bool connected;
  final String version;
  final int toolsCount;
  final String? os;
  final String? hostname;
  final Map<String, dynamic>? systemInfo;

  DuckCLIStatus({
    required this.connected,
    required this.version,
    required this.toolsCount,
    this.os,
    this.hostname,
    this.systemInfo,
  });

  factory DuckCLIStatus.fromJson(Map<String, dynamic> json) {
    return DuckCLIStatus(
      connected: json['connected'] ?? false,
      version: json['version'] ?? 'unknown',
      toolsCount: json['tools_count'] ?? 0,
      os: json['os'],
      hostname: json['hostname'],
      systemInfo: json['system_info'],
    );
  }
}

// Tool definition
class ToolDef {
  final String name;
  final String description;
  final String category;
  final bool isDangerous;
  final List<String> parameters;

  ToolDef({
    required this.name,
    required this.description,
    required this.category,
    this.isDangerous = false,
    this.parameters = const [],
  });

  factory ToolDef.fromJson(Map<String, dynamic> json) {
    return ToolDef(
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? 'General',
      isDangerous: json['dangerous'] ?? false,
      parameters: List<String>.from(json['parameters'] ?? []),
    );
  }
}

// Tool categories
class ToolCategories {
  static const List<String> all = [
    'Android',
    'Desktop',
    'Web',
    'Crypto',
    'Grow',
    'Memory',
    'Agent',
    'Cron',
    'Skills',
    'Workflow',
    'General',
  ];
}
