import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../builder/domain/services/cv_improver.dart';
import '../../../builder/domain/services/cv_importer.dart';
import '../../../builder/presentation/widgets/make_best_card.dart';
import '../../../saved/data/saved_analyses_repository.dart';
import '../../domain/models/cv_analysis.dart';
import '../../domain/services/job_match.dart';
import '../widgets/score_ring.dart';

/// The result of one analysis: score ring, verdict, score breakdown,
/// role-fit matches, skills by category, the concrete fix list, an
/// optional job-description match, and the bridge into the CV builder.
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
    this.jobMatch,
    this.jobDescription,
    this.onBuildFromCv,
  });

  final String cvText;
  final CvAnalysis analysis;
  final SavedAnalysesRepository savedRepository;
  final String? savedId;

  /// Present when the user pasted a job description on the Analyse tab.
  final JobMatchResult? jobMatch;

  /// The pasted job description, when there is one. "Make my CV best"
  /// uses it so missing JD skills land in still-to-fix, never auto-added.
  final String? jobDescription;

  /// Opens the Build CV tab with the improved CV + report.
  final void Function(ImprovementReport report)? onBuildFromCv;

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

  void _buildImproved() {
    final report = CvImprover.improve(
      CvImporter.fromText(widget.cvText),
      widget.analysis,
      jobDescription: widget.jobDescription,
      originalText: widget.cvText,
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onBuildFromCv?.call(report);
  }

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
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.bandColorOf(
                              context,
                              analysis.score,
                            ),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${analysis.wordCount} words · '
                          '${analysis.foundSkills.length} skills detected · '
                          'best fit: '
                          '${analysis.bestRoleFit?.role.title ?? 'none yet'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedOf(context),
                            fontFeatures: AppTheme.tabular,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.onBuildFromCv != null) ...[
                  const SizedBox(height: 12),
                  MakeBestCard(onPressed: _buildImproved),
                ],
                if (widget.jobMatch != null) ...[
                  const SizedBox(height: 24),
                  const SectionTitle(
                    'Job description match',
                    subtitle:
                        'Skills named in the job ad, checked against your CV.',
                  ),
                  const SizedBox(height: 8),
                  _JobMatchCard(result: widget.jobMatch!),
                ],
                const SizedBox(height: 24),
                const SectionTitle('Score breakdown'),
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
                const SectionTitle(
                  'Role fits',
                  subtitle:
                      'How much of each role’s required skills your CV '
                      'already shows.',
                ),
                const SizedBox(height: 8),
                for (final fit in analysis.roleFits)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RoleFitCard(fit: fit),
                  ),
                const SizedBox(height: 24),
                const SectionTitle('Skills found'),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: analysis.foundSkills.isEmpty
                        ? Text(
                            'No skills from the checklist were found. Name '
                            'the tools you used in each project.',
                            style: TextStyle(color: AppTheme.mutedOf(context)),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final skill in analysis.foundSkills)
                                CategorySkillChip(skill: skill),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                const SectionTitle('What to fix'),
                const SizedBox(height: 8),
                if (analysis.suggestions.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Nothing to fix — this CV covers the basics. Keep it '
                        'to one page and tailor the summary for each role.',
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
                            width: 4,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppTheme.priorityColors(
                                context,
                                suggestion.priority,
                              ).$2,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          title: Text(
                            suggestion.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            suggestion.detail,
                            style: TextStyle(
                              color: AppTheme.secondaryOf(context),
                            ),
                          ),
                          trailing: PriorityTag(priority: suggestion.priority),
                        ),
                      ),
                    ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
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

class _JobMatchCard extends StatelessWidget {
  const _JobMatchCard({required this.result});

  final JobMatchResult result;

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
                    result.totalSkills == 0
                        ? 'No checklist skills were named in that job '
                              'description.'
                        : '${result.matchedSkills.length} of '
                              '${result.totalSkills} job skills matched',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '${result.percent}%',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.bandColorOf(context, result.percent),
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            BandBar(percent: result.percent),
            if (result.matchedSkills.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Matched',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final skill in result.matchedSkills)
                    CategorySkillChip(skill: skill),
                ],
              ),
            ],
            if (result.missingSkills.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Missing from your CV',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final skill in result.missingSkills)
                    CategorySkillChip(skill: skill),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Add a missing skill only if you genuinely have it — '
                'keyword stuffing fails in the interview.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.mutedOf(context),
                ),
              ),
            ],
          ],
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
    final percent = section.max == 0 ? 0.0 : section.earned / section.max * 100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              section.label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              '${section.earned}/${section.max}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.bandColorOf(context, percent),
                fontFeatures: AppTheme.tabular,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        BandBar(percent: percent),
        const SizedBox(height: 4),
        Text(
          section.detail,
          style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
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
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${fit.percent}%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.bandColorOf(context, fit.percent),
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              fit.role.tagline,
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
            const SizedBox(height: 8),
            BandBar(percent: fit.percent),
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
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.isDark(context)
                      ? const Color(0xFFFFC9C4)
                      : const Color(0xFF7A1610),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
