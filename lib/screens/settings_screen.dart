import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/duck_cli_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = true;
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  bool _hapticEnabled = true;

  final TextEditingController _telegramBotTokenController = TextEditingController();
  final TextEditingController _lmStudioUrlController = TextEditingController(text: 'http://127.0.0.1:1234');
  final TextEditingController _openClawUrlController = TextEditingController(text: 'http://localhost:18789');

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _darkMode = prefs.getBool('dark_mode') ?? true;
        _notificationsEnabled = prefs.getBool('notifications') ?? true;
        _soundEnabled = prefs.getBool('sound') ?? true;
        _hapticEnabled = prefs.getBool('haptic') ?? true;
        _telegramBotTokenController.text = prefs.getString('telegram_token') ?? '';
        _lmStudioUrlController.text = prefs.getString('lmstudio_url') ?? 'http://127.0.0.1:1234';
        _openClawUrlController.text = prefs.getString('openclaw_url') ?? 'http://localhost:18789';
      });
    } catch (e) {
      // Use defaults
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      }
    } catch (e) {
      // Ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Telegram Bot Section
          _buildSectionHeader('Telegram Bot'),
          _buildSettingCard([
            _buildTextField(
              'Bot Token',
              _telegramBotTokenController,
              'Enter your Telegram bot token',
              Icons.key,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                _saveSetting('telegram_token', _telegramBotTokenController.text);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Telegram token saved'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Save Token'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // LM Studio Section
          _buildSectionHeader('LM Studio Connection'),
          _buildSettingCard([
            _buildTextField(
              'LM Studio URL',
              _lmStudioUrlController,
              'http://127.0.0.1:1234',
              Icons.cloud,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final service = DuckCLIService();
                      final success = await service.testConnection(_lmStudioUrlController.text);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? '✓ LM Studio connected!' : '✗ Connection failed'),
                          backgroundColor: success ? Colors.green : Colors.red,
                        ),
                      );
                    },
                    icon: const Icon(Icons.wifi_find, size: 18),
                    label: const Text('Test'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _saveSetting('lmstudio_url', _lmStudioUrlController.text);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('LM Studio URL saved'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.save, size: 18),
                    label: const Text('Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 24),

          // OpenClaw Gateway Section
          _buildSectionHeader('OpenClaw Gateway'),
          _buildSettingCard([
            _buildTextField(
              'Gateway URL',
              _openClawUrlController,
              'http://localhost:18789',
              Icons.settings_ethernet,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                _saveSetting('openclaw_url', _openClawUrlController.text);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Gateway URL saved'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Save'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ]),
          const SizedBox(height: 24),

          // Appearance Section
          _buildSectionHeader('Appearance'),
          _buildSettingCard([
            _buildSwitch(
              'Dark Mode',
              'Use dark theme',
              _darkMode,
              Icons.dark_mode,
              (v) {
                setState(() => _darkMode = v);
                _saveSetting('dark_mode', v);
              },
            ),
          ]),
          const SizedBox(height: 24),

          // Notifications Section
          _buildSectionHeader('Notifications'),
          _buildSettingCard([
            _buildSwitch(
              'Push Notifications',
              'Receive notifications from duck-cli',
              _notificationsEnabled,
              Icons.notifications,
              (v) {
                setState(() => _notificationsEnabled = v);
                _saveSetting('notifications', v);
              },
            ),
            const Divider(color: Colors.grey),
            _buildSwitch(
              'Sound',
              'Play sound on notifications',
              _soundEnabled,
              Icons.volume_up,
              (v) {
                setState(() => _soundEnabled = v);
                _saveSetting('sound', v);
              },
            ),
            const Divider(color: Colors.grey),
            _buildSwitch(
              'Haptic Feedback',
              'Vibrate on actions',
              _hapticEnabled,
              Icons.vibration,
              (v) {
                setState(() => _hapticEnabled = v);
                _saveSetting('haptic', v);
              },
            ),
          ]),
          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader('About'),
          _buildSettingCard([
            _buildInfoRow('App Version', '1.0.0'),
            const Divider(color: Colors.grey),
            _buildInfoRow('duck-cli Version', '0.6.0'),
            const Divider(color: Colors.grey),
            _buildInfoRow('Flutter Version', '3.x'),
            const Divider(color: Colors.grey),
            ListTile(
              leading: const Icon(Icons.info_outline, color: Colors.orange),
              title: const Text('About DuckBot', style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                'duck-cli companion app for Android',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              onTap: () => _showAboutDialog(),
            ),
          ]),
          const SizedBox(height: 24),

          // Danger Zone
          _buildSectionHeader('Danger Zone'),
          _buildSettingCard([
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text('Clear All Data', style: TextStyle(color: Colors.red)),
              subtitle: const Text(
                'Remove all saved connections and settings',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              onTap: _showClearDataDialog,
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.orange,
        ),
      ),
    );
  }

  Widget _buildSettingCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    String hint,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey),
            prefixIcon: Icon(icon, color: Colors.grey, size: 20),
            filled: true,
            fillColor: Colors.white.withAlpha(10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitch(
    String title,
    String subtitle,
    bool value,
    IconData icon,
    Function(bool) onChanged,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.orange.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.orange, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.orange,
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Row(
          children: [
            Text('🦆', style: TextStyle(fontSize: 28)),
            SizedBox(width: 12),
            Text('DuckBot', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'duck-cli Companion App',
              style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text(
              'A powerful companion app for duck-cli that lets you manage tools, '
              'run commands, and control your AI assistant from your Android device.',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 16),
            Text(
              '© 2026 DuckBot\nBuilt with Flutter & ❤️',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Text('Clear All Data?', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          'This will remove all saved connections, settings, and cached data. '
          'This action cannot be undone.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All data cleared'),
                    backgroundColor: Colors.red,
                  ),
                );
                _loadSettings();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _telegramBotTokenController.dispose();
    _lmStudioUrlController.dispose();
    _openClawUrlController.dispose();
    super.dispose();
  }
}
