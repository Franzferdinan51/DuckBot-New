import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/duck_cli_service.dart';
import '../models/connection_status.dart';
import '../widgets/buttons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isRefreshing = false;
  DuckCLIStatus? _status;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);

    final service = context.read<DuckCLIService>();
    final status = await service.getStatus();

    if (mounted) {
      setState(() {
        _status = status;
        _isRefreshing = false;
      });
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
        title: const Row(
          children: [
            Text('🦆', style: TextStyle(fontSize: 24)),
            SizedBox(width: 8),
            Text('DuckBot', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshStatus,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshStatus,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Connection Status Banner
              _buildConnectionBanner(isConnected),
              const SizedBox(height: 16),

              // Quick Actions Grid
              _buildQuickActions(),
              const SizedBox(height: 16),

              // System Info Card
              _buildSystemInfo(),
              const SizedBox(height: 16),

              // Status Details
              _buildStatusDetails(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionBanner(bool isConnected) {
    final color = isConnected ? Colors.green : Colors.orange;
    final icon = isConnected ? Icons.wifi : Icons.wifi_off;
    final text = isConnected ? 'Connected to duck-cli' : 'Not Connected';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withAlpha(50), color.withAlpha(20)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(100)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                if (_status != null)
                  Text(
                    'v${_status!.version} • ${_status!.toolsCount} tools',
                    style: TextStyle(fontSize: 12, color: color.withAlpha(180)),
                  ),
              ],
            ),
          ),
          if (isConnected)
            StatusBadge(text: 'Active', color: Colors.green, icon: Icons.check)
          else
            StatusBadge(text: 'Offline', color: Colors.grey, icon: Icons.circle),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1,
          children: [
            ActionButton(
              icon: Icons.play_arrow,
              label: 'Run Task',
              color: Colors.orange,
              onPressed: () => _navigateToTab(1),
            ),
            ActionButton(
              icon: Icons.chat,
              label: 'Chat',
              color: Colors.blue,
              onPressed: () => _navigateToTab(4),
            ),
            ActionButton(
              icon: Icons.info_outline,
              label: 'Status',
              color: Colors.purple,
              onPressed: _refreshStatus,
            ),
            ActionButton(
              icon: Icons.build,
              label: 'Tools',
              color: Colors.teal,
              onPressed: () => _navigateToTab(1),
            ),
            ActionButton(
              icon: Icons.groups,
              label: 'Council',
              color: Colors.pink,
              onPressed: () => _showCouncilDialog(),
            ),
            ActionButton(
              icon: Icons.settings,
              label: 'Settings',
              color: Colors.grey,
              onPressed: () => _navigateToTab(4),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSystemInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'System Info',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SystemInfoCard(
                icon: Icons.battery_full,
                label: 'Battery',
                value: _status?.systemInfo?['battery']?.toString() ?? '--',
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SystemInfoCard(
                icon: Icons.wifi,
                label: 'Network',
                value: _status?.systemInfo?['network'] ?? 'WiFi',
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SystemInfoCard(
                icon: Icons.storage,
                label: 'Storage',
                value: _status?.systemInfo?['storage']?.toString() ?? '--',
                color: Colors.amber,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusDetails() {
    if (_status == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'Pull down to refresh status',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'duck-cli Details',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          _buildDetailRow('Version', _status!.version),
          _status!.os != null ? _buildDetailRow('OS', _status!.os!) : const SizedBox(),
          _status!.hostname != null ? _buildDetailRow('Hostname', _status!.hostname!) : const SizedBox(),
          _buildDetailRow('Tools', '${_status!.toolsCount} available'),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  void _navigateToTab(int index) {
    // Navigate using the parent's tab controller
    DefaultTabController.of(context).animateTo(index);
  }

  void _showCouncilDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Row(
          children: [
            Text('🤖', style: TextStyle(fontSize: 24)),
            SizedBox(width: 8),
            Text('AI Council', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          'The AI Council provides deliberation on complex tasks.\n\n'
          'Send a complex query to engage the council.',
          style: TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
