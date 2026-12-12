import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../builder/domain/services/cv_improver.dart';
import '../../../builder/domain/services/cv_importer.dart';
import '../../../builder/presentation/widgets/make_best_card.dart';
import '../../../saved/data/saved_analyses_repository.dart';
import '../../data/pdf_text_extractor.dart';
import '../../data/sample_cvs.dart';
import '../../domain/services/cv_analyzer.dart';
import '../../domain/services/job_match.dart';
import 'analysis_result_page.dart';

/// The Analyse tab: paste CV text, import a .txt or .pdf file, or try a
/// sample — then see the ATS score, role fits and concrete fixes.
/// Optionally paste a job description for a keyword match.
///
/// Import is honest about its limits: a .txt file is read as UTF-8, a PDF
/// is read from its text layer, and a scanned PDF (no text layer) shows a
/// clear error instead of a made-up result.
class AnalyzerPage extends StatefulWidget {
  const AnalyzerPage({
    super.key,
    required this.savedRepository,
    required this.isDark,
    required this.onToggleTheme,
    required this.onBuildFromCv,
  });

  final SavedAnalysesRepository savedRepository;
  final bool isDark;
  final VoidCallback onToggleTheme;

  /// "Make my CV best": opens the builder with the improved CV + report.
  final void Function(ImprovementReport report) onBuildFromCv;

  @override
  State<AnalyzerPage> createState() => _AnalyzerPageState();
}

class _AnalyzerPageState extends State<AnalyzerPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _jobController = TextEditingController();
  String? _importError;
  bool _isImporting = false;

  int get _wordCount {
    final text = _controller.text.trim();
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).length;
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _jobController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _jobController.dispose();
    super.dispose();
  }

  Future<void> _importFile() async {
    setState(() {
      _isImporting = true;
      _importError = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'pdf'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        setState(() => _importError = 'Could not read that file. Try again.');
        return;
      }
      final name = (file.name).toLowerCase();
      String text;
      if (name.endsWith('.pdf')) {
        text = PdfTextExtractor.extract(bytes);
        if (text.trim().isEmpty) {
          setState(
            () => _importError =
                'This PDF has no readable text layer — it may be a scanned '
                'image. Copy the text from the PDF and paste it here instead.',
          );
          return;
        }
      } else {
        text = utf8.decode(bytes, allowMalformed: true);
      }
      setState(() => _controller.text = text);
    } catch (_) {
      setState(
        () => _importError =
            'Could not read that file. Try a .txt file or paste the text.',
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  void _loadSample(String sample) {
    setState(() {
      _controller.text = sample;
      _importError = null;
    });
  }

  void _analyse() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final analysis = CvAnalyzer.analyze(text);
    final jobDescription = _jobController.text.trim();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnalysisResultPage(
          cvText: text,
          analysis: analysis,
          savedRepository: widget.savedRepository,
          jobMatch: jobDescription.isEmpty
              ? null
              : JobMatch.matchText(text, jobDescription),
          jobDescription: jobDescription.isEmpty ? null : jobDescription,
          onBuildFromCv: widget.onBuildFromCv,
        ),
      ),
    );
  }

  void _makeBest() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final report = CvImprover.improve(
      CvImporter.fromText(text),
      CvAnalyzer.analyze(text),
      jobDescription: _jobController.text.trim().isEmpty
          ? null
          : _jobController.text.trim(),
      originalText: text,
    );
    widget.onBuildFromCv(report);
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CV Analyzer', style: TextStyle(fontWeight: FontWeight.w600)),
            Text(
              'ATS score, role fits, free CV builder — offline',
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.fact_check_outlined,
                              size: 20,
                              color: AppTheme.isDark(context)
                                  ? AppTheme.tealBright
                                  : AppTheme.teal,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'How it works',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Paste your CV or import a .txt or .pdf file. The '
                          'app scores it like an ATS, checking contact info, '
                          'sections, skills, numbers and action verbs. It '
                          'then matches the CV against nine student-friendly '
                          'roles, including Flutter Intern, Backend '
                          'Developer Intern and QA / Software Testing '
                          'Intern, and lists the exact fixes. Rule-based '
                          'and offline, so your CV never leaves this device. '
                          'Already have a CV? Tap "Make my CV best" to rebuild '
                          'it in ATS format and fix it. No CV yet? The Build '
                          'CV tab makes a free ATS CV with a PDF download.',
                          style: TextStyle(
                            color: AppTheme.secondaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  maxLines: 12,
                  minLines: 8,
                  decoration: const InputDecoration(
                    hintText: 'Paste your CV text',
                    labelText: 'Your CV',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_wordCount words',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.mutedOf(context),
                        fontFeatures: AppTheme.tabular,
                      ),
                    ),
                    if (_controller.text.isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() => _controller.clear()),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                if (_importError != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.danger.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      _importError!,
                      style: TextStyle(
                        color: AppTheme.isDark(context)
                            ? const Color(0xFFFFC9C4)
                            : const Color(0xFF7A1610),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: ExpansionTile(
                    leading: Icon(
                      Icons.work_outline,
                      color: AppTheme.isDark(context)
                          ? const Color(0xFF7FB3E8)
                          : AppTheme.info,
                    ),
                    title: const Text(
                      'Match against a job description (optional)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Paste the job ad to see matched and missing skills.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.mutedOf(context),
                      ),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      TextField(
                        controller: _jobController,
                        maxLines: 6,
                        minLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Paste the job description here',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isImporting ? null : _importFile,
                  icon: const Icon(Icons.upload_file, size: 18),
                  label: Text(
                    _isImporting ? 'Reading file…' : 'Import .txt or .pdf file',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _loadSample(SampleCvs.strong),
                        child: const Text('Try a strong CV'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _loadSample(SampleCvs.weak),
                        child: const Text('Try a weak CV'),
                      ),
                    ),
                  ],
                ),
                if (hasText) ...[
                  const SizedBox(height: 16),
                  MakeBestCard(onPressed: _makeBest),
                ],
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: hasText ? _analyse : null,
                  icon: const Icon(Icons.analytics_outlined, size: 18),
                  label: const Text('Analyse my CV'),
                ),
                const SizedBox(height: 8),
                Text(
                  'No account, no upload, no AI model. The score is computed '
                  'on your device from rules you can read in the result '
                  'breakdown.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedOf(context),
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
