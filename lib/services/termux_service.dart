import 'dart:io';

class TermuxService {
  // Check if Termux is installed
  Future<bool> isTermuxInstalled() async {
    try {
      // Try to query Termux package
      final result = await Process.run('pm', ['list', 'packages', 'com.termux']);
      return result.exitCode == 0;
    } catch (e) {
      return false;
    }
  }

  // Check if duck-cli is installed in Termux
  Future<bool> isDuckCLIInstalled() async {
    try {
      // Check common locations
      final paths = [
        '/data/data/com.termux/files/home/bin/duck',
        '/data/data/com.termux/files/usr/bin/duck',
      ];

      for (final path in paths) {
        final file = File(path);
        if (await file.exists()) {
          return true;
        }
      }

      // Try running duck version via shell
      final result = await Process.run(
        'su', ['-c', 'ls /data/data/com.termux/files/usr/bin/duck'],
      );
      return result.exitCode == 0;
    } catch (e) {
      return false;
    }
  }

  // Get Termux API availability
  Future<bool> isTermuxAPIInstalled() async {
    try {
      final result = await Process.run('pm', ['list', 'packages', 'com.termux.api']);
      return result.exitCode == 0;
    } catch (e) {
      return false;
    }
  }

  // Run command via Termux:API
  Future<String?> runTermuxAPI(String action, Map<String, String> params) async {
    try {
      final uri = Uri(
        scheme: 'intent',
        host: 'com.termux.api',
        path: '/$action',
        queryParameters: params,
      );

      final result = await Process.run(
        'am',
        ['start', '-a', 'android.intent.action.VIEW', '-d', uri.toString()],
      );

      return result.exitCode == 0 ? 'OK' : 'Failed: ${result.stderr}';
    } catch (e) {
      return 'Error: $e';
    }
  }

  // Get installation status
  Future<Map<String, bool>> getInstallationStatus() async {
    final termux = await isTermuxInstalled();
    final duckcli = await isDuckCLIInstalled();
    final termuxApi = await isTermuxAPIInstalled();

    return {
      'termux': termux,
      'duckcli': duckcli,
      'termux_api': termuxApi,
    };
  }
}
