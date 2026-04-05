import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/connection_status.dart';

class DuckCLIService extends ChangeNotifier {
  String _baseUrl = 'http://127.0.0.1:18789';
  String? _authToken;
  DuckCLIConnectionState _state = DuckCLIConnectionState.disconnected;
  WebSocketChannel? _wsChannel;

  String get baseUrl => _baseUrl;
  DuckCLIConnectionState get state => _state;

  // Test connection to a URL
  Future<bool> testConnection(String url) async {
    try {
      final uri = Uri.parse(url);
      final response = await http.get(
        uri.replace(path: '${uri.path}/health'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      // Try WebSocket connection
      try {
        final channel = WebSocketChannel.connect(
          Uri.parse(url.replaceFirst('http', 'ws')),
        );
        await channel.ready.timeout(const Duration(seconds: 3));
        channel.sink.close();
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  // Auto-discover local duck-cli
  Future<String?> discoverLocal() async {
    final candidates = [
      'http://127.0.0.1:18789',
      'http://localhost:18789',
      'http://192.168.1.251:18789',
    ];

    for (final url in candidates) {
      if (await testConnection(url)) {
        return url;
      }
    }
    return null;
  }

  // Get duck-cli status
  Future<DuckCLIStatus?> getStatus() async {
    try {
      _state = DuckCLIConnectionState.connecting;
      notifyListeners();
      
      final response = await http.get(
        Uri.parse('$_baseUrl/status'),
        headers: {
          'Accept': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        _state = DuckCLIConnectionState.connected;
        notifyListeners();
        return DuckCLIStatus.fromJson(json.decode(response.body));
      } else {
        _state = DuckCLIConnectionState.error;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _state = DuckCLIConnectionState.error;
      notifyListeners();
      return null;
    }
  }

  // Get list of tools
  Future<List<ToolDef>> getTools() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/tools'),
        headers: {
          'Accept': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((t) => ToolDef.fromJson(t)).toList();
      }
      return _getDefaultTools();
    } catch (e) {
      return _getDefaultTools();
    }
  }

  // Run a tool
  Future<Map<String, dynamic>?> runTool(String name, Map<String, dynamic> params) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/tools/run'),
        headers: {
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: json.encode({
          'tool': name,
          'parameters': params,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return {'error': 'Tool execution failed', 'code': response.statusCode};
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  // Send raw command
  Future<String?> sendCommand(String cmd) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/exec'),
        headers: {
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: json.encode({'command': cmd}),
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['output'] ?? data['result'];
      }
      return 'Command failed: ${response.statusCode}';
    } catch (e) {
      return 'Error: $e';
    }
  }

  // Connect to a specific URL
  void connect(String url, {String? token}) {
    _baseUrl = url;
    _authToken = token;
    notifyListeners();
  }

  // Disconnect
  void disconnect() {
    _wsChannel?.sink.close();
    _wsChannel = null;
    _state = DuckCLIConnectionState.disconnected;
    notifyListeners();
  }

  // Default tools list
  List<ToolDef> _getDefaultTools() {
    return [
      ToolDef(name: 'android_screenshot', description: 'Take a screenshot on Android device', category: 'Android'),
      ToolDef(name: 'android_tap', description: 'Tap at coordinates on Android', category: 'Android'),
      ToolDef(name: 'android_input', description: 'Input text on Android device', category: 'Android'),
      ToolDef(name: 'android_shell', description: 'Execute shell command on Android', category: 'Android'),
      ToolDef(name: 'android_install', description: 'Install APK on Android', category: 'Android', isDangerous: true),
      ToolDef(name: 'android_pull', description: 'Pull file from Android device', category: 'Android'),
      ToolDef(name: 'android_push', description: 'Push file to Android device', category: 'Android'),
      ToolDef(name: 'android_wifi', description: 'Control WiFi on Android', category: 'Android'),
      ToolDef(name: 'android_battery', description: 'Get battery status on Android', category: 'Android'),
      ToolDef(name: 'android_apps', description: 'List installed apps on Android', category: 'Android'),
      ToolDef(name: 'desktop_screenshot', description: 'Take screenshot on desktop', category: 'Desktop'),
      ToolDef(name: 'desktop_click', description: 'Click at coordinates on desktop', category: 'Desktop'),
      ToolDef(name: 'desktop_type', description: 'Type text on desktop', category: 'Desktop'),
      ToolDef(name: 'desktop_open', description: 'Open application on desktop', category: 'Desktop'),
      ToolDef(name: 'desktop_window', description: 'Manage window positions', category: 'Desktop'),
      ToolDef(name: 'web_search', description: 'Search the web', category: 'Web'),
      ToolDef(name: 'web_scrape', description: 'Scrape content from a URL', category: 'Web'),
      ToolDef(name: 'web_screenshot', description: 'Take screenshot of a webpage', category: 'Web'),
      ToolDef(name: 'crypto_price', description: 'Get cryptocurrency price', category: 'Crypto'),
      ToolDef(name: 'crypto_wallet', description: 'Check wallet balance', category: 'Crypto'),
      ToolDef(name: 'crypto_swap', description: 'Swap cryptocurrencies', category: 'Crypto', isDangerous: true),
      ToolDef(name: 'grow_status', description: 'Get grow operation status', category: 'Grow'),
      ToolDef(name: 'grow_camera', description: 'Take photo from grow camera', category: 'Grow'),
      ToolDef(name: 'grow_environment', description: 'Get environment readings', category: 'Grow'),
      ToolDef(name: 'memory_save', description: 'Save to long-term memory', category: 'Memory'),
      ToolDef(name: 'memory_search', description: 'Search long-term memory', category: 'Memory'),
      ToolDef(name: 'memory_stats', description: 'Get memory statistics', category: 'Memory'),
      ToolDef(name: 'agent_spawn', description: 'Spawn a sub-agent', category: 'Agent'),
      ToolDef(name: 'agent_list', description: 'List active agents', category: 'Agent'),
      ToolDef(name: 'agent_kill', description: 'Terminate an agent', category: 'Agent', isDangerous: true),
      ToolDef(name: 'cron_list', description: 'List scheduled cron jobs', category: 'Cron'),
      ToolDef(name: 'cron_add', description: 'Add a new cron job', category: 'Cron'),
      ToolDef(name: 'cron_remove', description: 'Remove a cron job', category: 'Cron', isDangerous: true),
      ToolDef(name: 'skill_install', description: 'Install a new skill', category: 'Skills'),
      ToolDef(name: 'skill_list', description: 'List installed skills', category: 'Skills'),
      ToolDef(name: 'skill_run', description: 'Run a skill', category: 'Skills'),
      ToolDef(name: 'workflow_create', description: 'Create a new workflow', category: 'Workflow'),
      ToolDef(name: 'workflow_run', description: 'Execute a workflow', category: 'Workflow'),
      ToolDef(name: 'workflow_list', description: 'List all workflows', category: 'Workflow'),
    ];
  }
}
