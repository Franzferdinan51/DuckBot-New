import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/duck_cli_service.dart';
import '../models/connection_status.dart';

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  List<ToolDef> _tools = [];
  bool _isLoading = true;
  bool _isRunning = false;
  String? _runningTool;

  @override
  void initState() {
    super.initState();
    _loadTools();
  }

  Future<void> _loadTools() async {
    final service = context.read<DuckCLIService>();
    final tools = await service.getTools();
    if (mounted) {
      setState(() {
        _tools = tools;
        _isLoading = false;
      });
    }
  }

  List<ToolDef> get _filteredTools {
    var filtered = _tools;

    if (_selectedCategory != 'All') {
      filtered = filtered.where((t) => t.category == _selectedCategory).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((t) =>
          t.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.description.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16213E),
        title: const Text('Tools', style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search tools...',
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white.withAlpha(10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Category filter
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _buildCategoryChip('All'),
                ...ToolCategories.all.map((c) => _buildCategoryChip(c)),
              ],
            ),
          ),

          // Tools list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredTools.length,
                    itemBuilder: (context, index) {
                      return _buildToolCard(_filteredTools[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String category) {
    final isSelected = _selectedCategory == category;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(category),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _selectedCategory = category);
        },
        backgroundColor: Colors.white.withAlpha(10),
        selectedColor: Colors.orange.withAlpha(50),
        labelStyle: TextStyle(
          color: isSelected ? Colors.orange : Colors.grey,
          fontSize: 12,
        ),
        side: BorderSide(
          color: isSelected ? Colors.orange : Colors.grey.withAlpha(50),
        ),
      ),
    );
  }

  Widget _buildToolCard(ToolDef tool) {
    final isRunning = _isRunning && _runningTool == tool.name;
    final categoryColor = _getCategoryColor(tool.category);

    return Card(
      color: const Color(0xFF16213E),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showToolDialog(tool),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: categoryColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      tool.category,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: categoryColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (tool.isDangerous)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.withAlpha(30),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.warning, size: 12, color: Colors.red),
                          SizedBox(width: 4),
                          Text(
                            '⚠️',
                            style: TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                tool.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tool.description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[400],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isRunning ? null : () => _runTool(tool),
                      icon: isRunning
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange),
                            )
                          : const Icon(Icons.play_arrow, size: 16),
                      label: Text(isRunning ? 'Running...' : 'Run'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.info_outline, size: 20),
                    color: Colors.grey,
                    onPressed: () => _showToolDialog(tool),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Android':
        return Colors.green;
      case 'Desktop':
        return Colors.blue;
      case 'Web':
        return Colors.purple;
      case 'Crypto':
        return Colors.amber;
      case 'Grow':
        return Colors.teal;
      case 'Memory':
        return Colors.pink;
      case 'Agent':
        return Colors.red;
      case 'Cron':
        return Colors.indigo;
      case 'Skills':
        return Colors.cyan;
      case 'Workflow':
        return Colors.lime;
      default:
        return Colors.grey;
    }
  }

  Future<void> _runTool(ToolDef tool) async {
    setState(() {
      _isRunning = true;
      _runningTool = tool.name;
    });

    final service = context.read<DuckCLIService>();
    final result = await service.runTool(tool.name, {});

    if (mounted) {
      setState(() {
        _isRunning = false;
        _runningTool = null;
      });

      _showResultDialog(tool, result);
    }
  }

  void _showToolDialog(ToolDef tool) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: Text(
          tool.name,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getCategoryColor(tool.category).withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.category, color: _getCategoryColor(tool.category), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      tool.category,
                      style: TextStyle(color: _getCategoryColor(tool.category)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('Description', style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 4),
              Text(tool.description, style: const TextStyle(color: Colors.white)),
              if (tool.parameters.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('Parameters', style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                ...tool.parameters.map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• $p', style: const TextStyle(color: Colors.white70)),
                )),
              ],
              if (tool.isDangerous) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withAlpha(50)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This tool can modify system state. Use with caution.',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _runTool(tool);
            },
            icon: const Icon(Icons.play_arrow, size: 16),
            label: const Text('Run'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _showResultDialog(ToolDef tool, Map<String, dynamic>? result) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF16213E),
        title: Row(
          children: [
            Icon(
              result?['error'] != null ? Icons.error_outline : Icons.check_circle_outline,
              color: result?['error'] != null ? Colors.red : Colors.green,
            ),
            const SizedBox(width: 8),
            Text(
              result?['error'] != null ? 'Error' : 'Success',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: SelectableText(
            result?.toString() ?? 'No result',
            style: const TextStyle(color: Colors.white70, fontFamily: 'monospace'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
