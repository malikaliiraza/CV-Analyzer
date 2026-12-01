import 'package:flutter/material.dart';

import '../../../analyzer/domain/services/cv_analyzer.dart';
import '../../../analyzer/presentation/pages/analysis_result_page.dart';
import '../../data/saved_analyses_repository.dart';

/// The Saved tab: analyses stored on this device, newest first.
/// Tapping one re-runs the (deterministic) analysis on the stored text and
/// opens the full result page.
class SavedPage extends StatefulWidget {
  const SavedPage({
    super.key,
    required this.repository,
    required this.refreshToken,
  });

  final SavedAnalysesRepository repository;

  /// Bumped by the home shell every time the tab is opened, so the list
  /// reloads after a save on the other tab.
  final int refreshToken;

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  List<SavedAnalysis> _saved = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SavedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  Future<void> _load() async {
    final items = await widget.repository.loadAll();
    if (!mounted) return;
    setState(() {
      _saved = items;
      _loading = false;
    });
  }

  Future<void> _delete(SavedAnalysis item) async {
    await widget.repository.delete(item.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analysis deleted.')),
    );
  }

  void _open(SavedAnalysis item) {
    final analysis = CvAnalyzer.analyze(item.text);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnalysisResultPage(
          cvText: item.text,
          analysis: analysis,
          savedRepository: widget.repository,
          savedId: item.id,
        ),
      ),
    );
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved analyses')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _saved.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No saved analyses yet.\nAnalyse a CV and tap '
                      '“Save this analysis” to keep it here.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _saved.length,
                  itemBuilder: (context, index) {
                    final item = _saved[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF0F2A43),
                            child: Text(
                              '${item.score}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          title: Text(item.title),
                          subtitle: Text(
                            '${item.bestRole} · ${_dateLabel(item.analyzedAt)}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(item),
                            tooltip: 'Delete',
                          ),
                          onTap: () => _open(item),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
