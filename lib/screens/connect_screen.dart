import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/duck_cli_service.dart';
import '../models/connection_status.dart';

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final TextEditingController _urlController = TextEditingController(text: 'http://127.0.0.1:18789');
  final TextEditingController _tokenController = TextEditingController();
  
  ConnectionType _connectionType = ConnectionType.local;
  bool _isTesting = false;
  bool _isConnecting = false;
  bool _autoReconnect = true;
  String? _testResult;
  bool _testSuccess = false;

  List<ConnectionConfig> _savedConnections = [];
  String? _selectedConnection;

  static const List<String> _urlPresets = [
    'http://127.0.0.1:18789',
    'http://localhost:18789',
    'http://192.168.1.251:18789',
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedConnections();
  }

  Future<void> _loadSavedConnections() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final connectionsJson = prefs.getStringList('saved_connections') ?? [];
      setState(() {
        _savedConnections = connectionsJson
            .map((json) => ConnectionConfig.fromJson(jsonDecode(json)))
            .toList();
      });
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _saveConnection(ConnectionConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final connections = List<ConnectionConfig>.from(_savedConnections);
      
      // Remove existing with same name
      connections.removeWhere((c) => c.name == config.name);
      connections.add(config);

      await prefs.setStringList(
        'saved_connections',
        connections.map((c) => jsonEncode(c.toJson())).toList(),
      );

      setState(() => _savedConnections = connections);
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _deleteConnection(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final connections = List<ConnectionConfig>.from(_savedConnections);
      connections.removeWhere((c) => c.name == name);

      await prefs.setStringList(
        'saved_connections',
        connections.map((c) => jsonEncode(c.toJson())).toList(),
      );

      setState(() {
        _savedConnections = connections;
        if (_selectedConnection == name) {
          _selectedConnection = null;
        }
      });
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final service = DuckCLIService();
    final success = await service.testConnection(_urlController.text);

    if (mounted) {
      setState(() {
        _isTesting = false;
        _testSuccess = success;
        _testResult = success
            ? '✓ Connection successful!'
            : '✗ Connection failed. Check URL and ensure duck-cli is running.';
      });
    }
  }

  Future<void> _autoDiscover() async {
    setState(() {
      _isTesting = true;
      _testResult = '🔍 Searching for duck-cli...';
    });

    final service = DuckCLIService();
    final discoveredUrl = await service.discoverLocal();

    if (mounted) {
      setState(() {
        _isTesting = false;
        if (discoveredUrl != null) {
          _urlController.text = discoveredUrl;
          _testSuccess = true;
          _testResult = '✓ Found duck-cli at $discoveredUrl';
        } else {
          _testSuccess = false;
          _testResult = '✗ No duck-cli found on local network.\nMake sure duck-cli is running on your phone.';
        }
      });
    }
  }

  Future<void> _connect() async {
    setState(() => _isConnecting = true);

    final service = context.read<DuckCLIService>();
    service.connect(
      _urlController.text,
      token: _tokenController.text.isNotEmpty ? _tokenController.text : null,
    );

    final status = await service.getStatus();

    if (mounted) {
      setState(() => _isConnecting = false);

      if (status != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connected to duck-cli v${status.version}'),
            backgroundColor: Colors.green,
          ),
        );

        // Save connection
        final config = ConnectionConfig(
          url: _urlController.text,
          token: _tokenController.text.isNotEmpty ? _tokenController.text : null,
          name: 'Connection ${DateTime.now().millisecondsSinceEpoch}',
          type: _connectionType,
        );
        _saveConnection(config);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to connect. Check the URL and try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<DuckCLIService>();
    final isConnected = service.state == DuckCLIConnectionState.connected;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Connect', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (isConnected)
            IconButton(
              icon: const Icon(Icons.link_off, color: Colors.red),
              onPressed: () {
                service.disconnect();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Disconnected'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Status
            _buildStatusCard(isConnected, service),
            const SizedBox(height: 24),

            // Connection Type
            _buildConnectionTypeSelector(),
            const SizedBox(height: 16),

            // Saved Connections
            if (_savedConnections.isNotEmpty) ...[
              _buildSavedConnections(),
              const SizedBox(height: 16),
            ],

            // URL Input
            _buildUrlInput(),
            const SizedBox(height: 16),

            // Token Input
            _buildTokenInput(),
            const SizedBox(height: 16),

            // Auto-reconnect toggle
            _buildAutoReconnect(),
            const SizedBox(height: 24),

            // Test Result
            if (_testResult != null) _buildTestResult(),
            const SizedBox(height: 16),

            // Action Buttons
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(bool isConnected, DuckCLIService service) {
    final color = isConnected ? Colors.green : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withAlpha(30), color.withAlpha(10)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isConnected ? Icons.cloud_done : Icons.cloud_off,
              color: color,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isConnected ? 'Connected' : 'Not Connected',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isConnected
                      ? 'Connected to ${service.baseUrl}'
                      : 'Tap "Connect" to establish connection',
                  style: TextStyle(
                    fontSize: 12,
                    color: color.withAlpha(180),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Connection Method',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTypeButton(
                ConnectionType.local,
                '📱 Local',
                'Phone',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTypeButton(
                ConnectionType.remote,
                '💻 Remote',
                'Mac/PC',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildTypeButton(
                ConnectionType.tailscale,
                '🌐 Tailscale',
                'VPN',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeButton(ConnectionType type, String title, String subtitle) {
    final isSelected = _connectionType == type;
    return GestureDetector(
      onTap: () => setState(() => _connectionType = type),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange.withAlpha(30) : Colors.white.withAlpha(5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.orange : Colors.grey.withAlpha(30),
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.orange : Colors.grey,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: isSelected ? Colors.orange.withAlpha(180) : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedConnections() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Saved Connections',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        ...List.generate(_savedConnections.length, (index) {
          final conn = _savedConnections[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              dense: true,
              leading: Icon(
                _getTypeIcon(conn.type),
                color: Colors.orange,
                size: 20,
              ),
              title: Text(
                conn.name,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              subtitle: Text(
                conn.url,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    color: Colors.grey,
                    onPressed: () => _deleteConnection(conn.name),
                  ),
                  IconButton(
                    icon: const Icon(Icons.link, size: 18),
                    color: Colors.orange,
                    onPressed: () {
                      setState(() {
                        _urlController.text = conn.url;
                        _tokenController.text = conn.token ?? '';
                        _connectionType = conn.type;
                      });
                    },
                  ),
                ],
              ),
              onTap: () {
                setState(() {
                  _urlController.text = conn.url;
                  _tokenController.text = conn.token ?? '';
                  _connectionType = conn.type;
                });
              },
            ),
          );
        }),
      ],
    );
  }

  IconData _getTypeIcon(ConnectionType type) {
    switch (type) {
      case ConnectionType.local:
        return Icons.phone_android;
      case ConnectionType.remote:
        return Icons.computer;
      case ConnectionType.tailscale:
        return Icons.vpn_key;
    }
  }

  Widget _buildUrlInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gateway URL',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _urlController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'http://127.0.0.1:18789',
            hintStyle: const TextStyle(color: Colors.grey),
            prefixIcon: const Icon(Icons.link, color: Colors.grey),
            filled: true,
            fillColor: Colors.white.withAlpha(10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // URL Presets
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ..._urlPresets.map((preset) => ActionChip(
              label: Text(preset, style: const TextStyle(fontSize: 10)),
              backgroundColor: Colors.white.withAlpha(5),
              side: BorderSide(color: Colors.grey.withAlpha(30)),
              onPressed: () => _urlController.text = preset,
            )),
            ActionChip(
              label: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search, size: 14),
                  SizedBox(width: 4),
                  Text('Auto', style: TextStyle(fontSize: 10)),
                ],
              ),
              backgroundColor: Colors.blue.withAlpha(20),
              side: const BorderSide(color: Colors.blue),
              onPressed: _autoDiscover,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTokenInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Auth Token (optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _tokenController,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter token if required',
            hintStyle: const TextStyle(color: Colors.grey),
            prefixIcon: const Icon(Icons.key, color: Colors.grey),
            filled: true,
            fillColor: Colors.white.withAlpha(10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAutoReconnect() {
    return Row(
      children: [
        Switch(
          value: _autoReconnect,
          onChanged: (v) => setState(() => _autoReconnect = v),
          activeColor: Colors.orange,
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Auto-reconnect',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Automatically reconnect on app launch',
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTestResult() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _testSuccess ? Colors.green.withAlpha(20) : Colors.red.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _testSuccess ? Colors.green.withAlpha(50) : Colors.red.withAlpha(50),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _testSuccess ? Icons.check_circle : Icons.error,
            color: _testSuccess ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _testResult!,
              style: TextStyle(
                color: _testSuccess ? Colors.green : Colors.red,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isTesting ? null : _testConnection,
                icon: _isTesting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_find, size: 18),
                label: Text(_isTesting ? 'Testing...' : 'Test'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue,
                  side: const BorderSide(color: Colors.blue),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _isConnecting ? null : _connect,
                icon: _isConnecting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.link, size: 18),
                label: Text(_isConnecting ? 'Connecting...' : 'Connect'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }
}
