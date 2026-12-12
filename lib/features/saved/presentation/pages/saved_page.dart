import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../analyzer/domain/services/cv_analyzer.dart';
import '../../../analyzer/presentation/pages/analysis_result_page.dart';
import '../../../builder/data/cv_drafts_repository.dart';
import '../../../builder/data/cv_templates.dart';
import '../../../builder/domain/models/cv_draft.dart';
import '../../../builder/domain/services/cv_improver.dart';
import '../../data/saved_analyses_repository.dart';

/// The Saved tab: CV drafts from the builder and saved analyses, both
/// stored only on this device (local database, no cloud).
class SavedPage extends StatefulWidget {
  const SavedPage({
    super.key,
    required this.repository,
    required this.draftsRepository,
    required this.refreshToken,
    required this.isDark,
    required this.onToggleTheme,
    required this.onOpenDraft,
    required this.onBuildFromCv,
  });

  final SavedAnalysesRepository repository;
  final CvDraftsRepository draftsRepository;

  /// Bumped by the home shell every time the tab is opened, so the lists
  /// reload after a save on another tab.
  final int refreshToken;
  final bool isDark;
  final VoidCallback onToggleTheme;

  /// Opens a draft in the Build CV tab.
  final void Function(CvDraft draft) onOpenDraft;

  /// "Make my CV best" from a saved analysis result.
  final void Function(ImprovementReport report) onBuildFromCv;

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  List<SavedAnalysis> _saved = [];
  List<CvDraft> _drafts = [];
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
    final analyses = await widget.repository.loadAll();
    final drafts = await widget.draftsRepository.loadAll();
    if (!mounted) return;
    setState(() {
      _saved = analyses;
      _drafts = drafts;
      _loading = false;
    });
  }

  Future<void> _deleteAnalysis(SavedAnalysis item) async {
    await widget.repository.delete(item.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Analysis deleted.')));
  }

  Future<void> _deleteDraft(CvDraft draft) async {
    await widget.draftsRepository.delete(draft.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Draft deleted.')));
  }

  Future<void> _duplicateDraft(CvDraft draft) async {
    final copy = draft.copyWith(
      id: CvDraft.newId(),
      title: draft.title.isEmpty ? 'Copy of draft' : '${draft.title} (copy)',
      updatedAt: DateTime.now(),
    );
    await widget.draftsRepository.save(copy);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Draft duplicated.')));
  }

  void _openAnalysis(SavedAnalysis item) {
    final analysis = CvAnalyzer.analyze(item.text);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnalysisResultPage(
          cvText: item.text,
          analysis: analysis,
          savedRepository: widget.repository,
          savedId: item.id,
          onBuildFromCv: widget.onBuildFromCv,
        ),
      ),
    );
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Saved', style: TextStyle(fontWeight: FontWeight.w600)),
            Text(
              'CV drafts and analyses, on this device only',
              style: TextStyle(fontSize: 12, color: Color(0xFFB9CBD9)),
            ),
          ],
        ),
        actions: [
          ThemeToggleButton(
            isDark: widget.isDark,
            onToggle: widget.onToggleTheme,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionTitle(
                        'CV drafts',
                        subtitle:
                            'From the Build CV tab. Stored in a local '
                            'database on this device — no cloud, no account.',
                      ),
                      const SizedBox(height: 8),
                      if (_drafts.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No saved CV drafts yet. Build a CV and tap '
                              '“Save draft” to keep it here.',
                              style: TextStyle(
                                color: AppTheme.secondaryOf(context),
                              ),
                            ),
                          ),
                        )
                      else
                        for (final draft in _drafts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: CvAccents.byId(draft.accentId).color,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.description,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                title: Text(
                                  draft.title.isEmpty
                                      ? (draft.fullName.isEmpty
                                            ? 'Untitled draft'
                                            : draft.fullName)
                                      : draft.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${draft.targetRole.isEmpty ? 'No target role yet' : draft.targetRole} · '
                                  '${CvTemplates.byId(draft.templateId).name} template · '
                                  'updated ${_dateLabel(draft.updatedAt)}',
                                  style: TextStyle(
                                    color: AppTheme.mutedOf(context),
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.copy_outlined,
                                        size: 20,
                                      ),
                                      tooltip: 'Duplicate draft',
                                      onPressed: () => _duplicateDraft(draft),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                      ),
                                      tooltip: 'Delete draft',
                                      onPressed: () => _deleteDraft(draft),
                                    ),
                                  ],
                                ),
                                onTap: () => widget.onOpenDraft(draft),
                              ),
                            ),
                          ),
                      const SizedBox(height: 24),
                      const SectionTitle('Saved analyses'),
                      const SizedBox(height: 8),
                      if (_saved.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'No saved analyses yet.\nAnalyse a CV and tap '
                              '“Save this analysis” to keep it here.',
                              style: TextStyle(
                                color: AppTheme.secondaryOf(context),
                              ),
                            ),
                          ),
                        )
                      else
                        for (final item in _saved)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppTheme.bandColorOf(
                                      context,
                                      item.score,
                                    ).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppTheme.bandColorOf(
                                        context,
                                        item.score,
                                      ),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    '${item.score}',
                                    style: TextStyle(
                                      color: AppTheme.bandColorOf(
                                        context,
                                        item.score,
                                      ),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      fontFeatures: AppTheme.tabular,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.bestRole} · '
                                  '${_dateLabel(item.analyzedAt)}',
                                  style: TextStyle(
                                    color: AppTheme.mutedOf(context),
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                  ),
                                  onPressed: () => _deleteAnalysis(item),
                                  tooltip: 'Delete',
                                ),
                                onTap: () => _openAnalysis(item),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
