import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/termux_service.dart';
import '../widgets/buttons.dart';

class InstallScreen extends StatefulWidget {
  const InstallScreen({super.key});

  @override
  State<InstallScreen> createState() => _InstallScreenState();
}

class _InstallScreenState extends State<InstallScreen> {
  final TermuxService _termuxService = TermuxService();
  int _currentStep = 0;
  bool _isVerifying = false;
  bool _termuxInstalled = false;
  bool _duckcliInstalled = false;
  bool _termuxApiInstalled = false;
  final List<String> _installLog = [];
  bool _showLog = false;

  static const List<String> _steps = [
    'Install Termux',
    'Install Termux:API',
    'Bootstrap Termux',
    'Install duck-cli',
    'Verify Installation',
  ];

  static const String _bootstrapCommand = '''
pkg update && pkg upgrade -y && pkg install -y git curl wget termux-api

# Clone duck-cli
git clone https://github.com/your-repo/duck-cli.git ~/duck-cli

# Run setup
cd ~/duck-cli && bash setup.sh
''';

  static const String _quickInstallCommand = '''
curl -fsSL https://raw.githubusercontent.com/duck-cli/duck-cli/main/install.sh | bash
''';

  @override
  void initState() {
    super.initState();
    _checkInstallation();
  }

  Future<void> _checkInstallation() async {
    setState(() => _isVerifying = true);

    final status = await _termuxService.getInstallationStatus();

    if (mounted) {
      setState(() {
        _termuxInstalled = status['termux'] ?? false;
        _duckcliInstalled = status['duckcli'] ?? false;
        _termuxApiInstalled = status['termux_api'] ?? false;
        _isVerifying = false;

        // Auto-advance if already installed
        if (_termuxInstalled && _duckcliInstalled) {
          _currentStep = 4;
        } else if (_termuxInstalled) {
          _currentStep = 2;
        }
      });
    }
  }

  void _addLog(String message) {
    setState(() {
      _installLog.add('[${DateTime.now().toString().substring(11, 19)}] $message');
      _showLog = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Install duck-cli', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _checkInstallation,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress Overview
            _buildProgressOverview(),
            const SizedBox(height: 24),

            // Current Step Detail
            _buildCurrentStepDetail(),
            const SizedBox(height: 24),

            // Installation Status
            if (_isVerifying)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: Colors.orange),
                ),
              )
            else
              _buildInstallationStatus(),
            const SizedBox(height: 24),

            // Action Buttons
            _buildActionButtons(),
            const SizedBox(height: 24),

            // Install Log
            if (_showLog) _buildInstallLog(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressOverview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.orange.withAlpha(30),
            Colors.orange.withAlpha(10),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withAlpha(50)),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Text('🦆', style: TextStyle(fontSize: 32)),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Install duck-cli on Your Phone',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Follow the steps below to set up duck-cli',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          StepIndicator(currentStep: _currentStep, steps: _steps),
        ],
      ),
    );
  }

  Widget _buildCurrentStepDetail() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_currentStep + 1}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _steps[_currentStep],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStepContent(),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep0Content();
      case 1:
        return _buildStep1Content();
      case 2:
        return _buildStep2Content();
      case 3:
        return _buildStep3Content();
      case 4:
        return _buildStep4Content();
      default:
        return const SizedBox();
    }
  }

  Widget _buildStep0Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Install Termux from F-Droid (recommended) or Google Play:',
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 16),
        _buildInstallButton(
          '📱 Install from F-Droid',
          'https://f-droid.org/repo/com.termux_1000.apk',
          Icons.download,
          Colors.green,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _showInstructions(
            'Termux Installation',
            '1. Download Termux from F-Droid (recommended) or Google Play\n'
                '2. Open Termux after installation\n'
                '3. Grant storage permissions if prompted\n'
                '4. Wait for package manager to initialize\n'
                '5. Return to this app and tap "Already Installed?"',
          ),
          icon: const Icon(Icons.help_outline, size: 18),
          label: const Text('Installation Help'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.grey,
            side: const BorderSide(color: Colors.grey),
          ),
        ),
      ],
    );
  }

  Widget _buildStep1Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Termux:API allows duck-cli to interact with Android system features.',
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 16),
        if (!_termuxInstalled)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withAlpha(20),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.withAlpha(50)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning, color: Colors.amber, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Please install Termux first (Step 1)',
                    style: TextStyle(color: Colors.amber, fontSize: 12),
                  ),
                ),
              ],
            ),
          )
        else
          _buildInstallButton(
            '📦 Install Termux:API',
            'https://f-droid.org/repo/com.termux.api_1001.apk',
            Icons.download,
            Colors.blue,
          ),
        const SizedBox(height: 12),
        const Text(
          'Commands to run in Termux:\n'
          'pkg install termux-api',
          style: TextStyle(color: Colors.grey, fontFamily: 'monospace', fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildStep2Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Bootstrap Termux with required packages:',
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Run these commands in Termux:',
                style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SelectableText(
                _bootstrapCommand,
                style: const TextStyle(color: Colors.green, fontFamily: 'monospace', fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _copyToClipboard(_bootstrapCommand, 'Bootstrap commands copied!'),
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy All'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep3Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Install duck-cli on your phone:',
          style: TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Install (run in Termux):',
                style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SelectableText(
                _quickInstallCommand,
                style: const TextStyle(color: Colors.green, fontFamily: 'monospace', fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () => _copyToClipboard(_quickInstallCommand, 'Quick install command copied!'),
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Copy Install Command'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Or manually:\n'
          'git clone https://github.com/your-repo/duck-cli.git ~/duck-cli\n'
          'cd ~/duck-cli && bash setup.sh',
          style: TextStyle(color: Colors.grey, fontFamily: 'monospace', fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildStep4Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_duckcliInstalled)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withAlpha(50)),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🎉 duck-cli is installed!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'You can now connect to duck-cli',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withAlpha(50)),
            ),
            child: const Row(
              children: [
                Icon(Icons.hourglass_empty, color: Colors.amber, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification in progress...',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber,
                        ),
                      ),
                      Text(
                        'Make sure you completed all previous steps',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _checkInstallation,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Verify Again'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.orange,
            side: const BorderSide(color: Colors.orange),
          ),
        ),
      ],
    );
  }

  Widget _buildInstallButton(String label, String url, IconData icon, Color color) {
    return ElevatedButton.icon(
      onPressed: () => _openUrl(url),
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    );
  }

  Widget _buildInstallationStatus() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Installation Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          _buildStatusRow('Termux', _termuxInstalled, Icons.terminal),
          const SizedBox(height: 8),
          _buildStatusRow('Termux:API', _termuxApiInstalled, Icons.api),
          const SizedBox(height: 8),
          _buildStatusRow('duck-cli', _duckcliInstalled, Icons.flash_on),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, bool installed, IconData icon) {
    return Row(
      children: [
        Icon(
          installed ? Icons.check_circle : Icons.radio_button_unchecked,
          color: installed ? Colors.green : Colors.grey,
          size: 20,
        ),
        const SizedBox(width: 12),
        Icon(icon, color: Colors.grey, size: 18),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: installed ? Colors.white : Colors.grey,
          ),
        ),
        const Spacer(),
        Text(
          installed ? 'Installed' : 'Not installed',
          style: TextStyle(
            fontSize: 12,
            color: installed ? Colors.green : Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Already installed button
        OutlinedButton.icon(
          onPressed: _checkInstallation,
          icon: const Icon(Icons.verified, size: 18),
          label: const Text('Already Installed? Verify'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.white.withAlpha(50)),
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 12),

        // Navigation buttons
        Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _currentStep--),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey,
                    side: const BorderSide(color: Colors.grey),
                  ),
                  child: const Text('← Previous'),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 12),
            if (_currentStep < 4)
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _currentStep++),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Next →'),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildInstallLog() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withAlpha(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.terminal, color: Colors.green, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Installation Log',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                color: Colors.grey,
                onPressed: () => setState(() => _showLog = false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(50),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _installLog.length,
              itemBuilder: (context, index) {
                return Text(
                  _installLog[index],
                  style: const TextStyle(
                    color: Colors.green,
                    fontFamily: 'monospace',
                    fontSize: 11,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showInstructions(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Text(content, style: const TextStyle(color: Colors.white70)),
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
