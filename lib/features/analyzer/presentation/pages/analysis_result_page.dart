import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../saved/data/saved_analyses_repository.dart';
import '../../domain/models/cv_analysis.dart';
import '../widgets/score_ring.dart';

/// The result of one analysis: score ring, verdict, score breakdown,
/// role-fit matches, missing skills and the concrete fix list.
///
/// The page is also used for saved analyses — in that case [savedId] is set
/// and the Save button is hidden because the analysis is already stored.
class AnalysisResultPage extends StatefulWidget {
  const AnalysisResultPage({
    super.key,
    required this.cvText,
    required this.analysis,
    required this.savedRepository,
    this.savedId,
  });

  final String cvText;
  final CvAnalysis analysis;
  final SavedAnalysesRepository savedRepository;
  final String? savedId;

  @override
  State<AnalysisResultPage> createState() => _AnalysisResultPageState();
}

class _AnalysisResultPageState extends State<AnalysisResultPage> {
  bool _saved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.savedId != null;
  }

  String get _defaultTitle {
    final firstLine = widget.cvText
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => 'My CV');
    return firstLine.length > 40 ? '${firstLine.substring(0, 40)}…' : firstLine;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final best = widget.analysis.bestRoleFit;
    await widget.savedRepository.save(
      SavedAnalysis(
        id: widget.savedId ?? DateTime.now().microsecondsSinceEpoch.toString(),
        title: _defaultTitle,
        text: widget.cvText,
        score: widget.analysis.score,
        bestRole: best == null ? 'No match' : best.role.title,
        analyzedAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analysis saved on this device.')),
    );
  }

  /// Margin-mark colour: the redline tick only where a fix is urgent.
  Color _priorityColor(String priority) =>
      priority == 'high' ? AppTheme.accent : AppTheme.raised;

  String _priorityLabel(String priority) => priority.isEmpty
      ? priority
      : '${priority[0].toUpperCase()}${priority.substring(1)}';

  @override
  Widget build(BuildContext context) {
    final analysis = widget.analysis;
    return Scaffold(
      appBar: AppBar(title: const Text('Your result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        ScoreRing(score: analysis.score),
                        const SizedBox(height: 12),
                        Text(
                          analysis.verdict,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${analysis.wordCount} words · '
                          '${analysis.foundSkills.length} skills detected',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.muted,
                            fontFeatures: AppTheme.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Score breakdown',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        for (final section in analysis.scoreSections) ...[
                          _BreakdownRow(section: section),
                          const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Role fits',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                const Text(
                  'How much of each role’s required skills your CV already shows.',
                  style: TextStyle(color: AppTheme.muted),
                ),
                const SizedBox(height: 8),
                for (final fit in analysis.roleFits)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RoleFitCard(fit: fit),
                  ),
                const SizedBox(height: 24),
                const Text(
                  'Skills found',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: analysis.foundSkills.isEmpty
                        ? const Text(
                            'No skills from the checklist were found. Name the '
                            'tools you used in each project.',
                            style: TextStyle(color: AppTheme.muted),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final skill in analysis.foundSkills)
                                Chip(label: Text(skill)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'What to fix',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                if (analysis.suggestions.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Nothing to fix — this CV covers the basics. Keep it to '
                        'one page and tailor the summary for each role.',
                      ),
                    ),
                  )
                else
                  for (final suggestion in analysis.suggestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Container(
                            width: 2,
                            height: 40,
                            color: _priorityColor(suggestion.priority),
                          ),
                          title: Text(
                            suggestion.title,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          subtitle: Text(
                            suggestion.detail,
                            style: const TextStyle(color: AppTheme.secondary),
                          ),
                          trailing: Text(
                            _priorityLabel(suggestion.priority),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: (_saved || _saving) ? null : _save,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: Text(
                    _saved
                        ? 'Saved on this device'
                        : _saving
                        ? 'Saving…'
                        : 'Save this analysis',
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.section});

  final ScoreSection section;

  @override
  Widget build(BuildContext context) {
    final fraction = section.max == 0 ? 0.0 : section.earned / section.max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              section.label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Text(
              '${section.earned}/${section.max}',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppTheme.secondary,
                fontFeatures: AppTheme.tabular,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: fraction,
          backgroundColor: AppTheme.raised,
          color: AppTheme.ink,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
        const SizedBox(height: 4),
        Text(
          section.detail,
          style: const TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
      ],
    );
  }
}

class _RoleFitCard extends StatelessWidget {
  const _RoleFitCard({required this.fit});

  final RoleFit fit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    fit.role.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '${fit.percent}%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.ink,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              fit.role.tagline,
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: fit.percent / 100,
              backgroundColor: AppTheme.raised,
              color: AppTheme.ink,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            if (fit.matchedSkills.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Matched: ${fit.matchedSkills.join(', ')}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
            if (fit.missingSkills.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Missing: ${fit.missingSkills.join(', ')}',
                style: const TextStyle(fontSize: 12, color: AppTheme.accent),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
