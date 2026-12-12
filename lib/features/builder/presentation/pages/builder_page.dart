import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../analyzer/data/skill_database.dart';
import '../../../analyzer/domain/services/cv_analyzer.dart';
import '../../../analyzer/domain/services/job_match.dart';
import '../../data/cv_drafts_repository.dart';
import '../../data/cv_pdf_writer.dart';
import '../../data/cv_templates.dart';
import '../../domain/models/cv_draft.dart';
import '../../domain/services/cv_improver.dart';
import '../../domain/services/cv_text_builder.dart';
import '../widgets/cv_preview.dart';

/// The Build CV tab: a free ATS CV builder with live preview, live score,
/// templates, PDF/TXT export, job-description match and a cover-letter
/// helper. Everything runs on the device; drafts autosave to the local
/// database so leaving or refreshing does not lose work.
class BuilderPage extends StatefulWidget {
  const BuilderPage({
    super.key,
    required this.draftsRepository,
    required this.isDark,
    required this.onToggleTheme,
  });

  final CvDraftsRepository draftsRepository;
  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<BuilderPage> createState() => BuilderPageState();
}

class _ExpControllers {
  _ExpControllers([ExperienceEntry e = const ExperienceEntry()])
    : title = TextEditingController(text: e.title),
      organisation = TextEditingController(text: e.organisation),
      dates = TextEditingController(text: e.dates),
      bullets = TextEditingController(text: e.bullets);
  final TextEditingController title;
  final TextEditingController organisation;
  final TextEditingController dates;
  final TextEditingController bullets;
  List<TextEditingController> get all => [title, organisation, dates, bullets];
  ExperienceEntry get entry => ExperienceEntry(
    title: title.text,
    organisation: organisation.text,
    dates: dates.text,
    bullets: bullets.text,
  );
  void dispose() {
    for (final c in all) {
      c.dispose();
    }
  }
}

class _ProjControllers {
  _ProjControllers([ProjectEntry e = const ProjectEntry()])
    : title = TextEditingController(text: e.title),
      tech = TextEditingController(text: e.tech),
      dates = TextEditingController(text: e.dates),
      bullets = TextEditingController(text: e.bullets);
  final TextEditingController title;
  final TextEditingController tech;
  final TextEditingController dates;
  final TextEditingController bullets;
  List<TextEditingController> get all => [title, tech, dates, bullets];
  ProjectEntry get entry => ProjectEntry(
    title: title.text,
    tech: tech.text,
    dates: dates.text,
    bullets: bullets.text,
  );
  void dispose() {
    for (final c in all) {
      c.dispose();
    }
  }
}

class _EduControllers {
  _EduControllers([EducationEntry e = const EducationEntry()])
    : degree = TextEditingController(text: e.degree),
      institution = TextEditingController(text: e.institution),
      years = TextEditingController(text: e.years),
      details = TextEditingController(text: e.details);
  final TextEditingController degree;
  final TextEditingController institution;
  final TextEditingController years;
  final TextEditingController details;
  List<TextEditingController> get all => [degree, institution, years, details];
  EducationEntry get entry => EducationEntry(
    degree: degree.text,
    institution: institution.text,
    years: years.text,
    details: details.text,
  );
  void dispose() {
    for (final c in all) {
      c.dispose();
    }
  }
}

class BuilderPageState extends State<BuilderPage> {
  final _fullName = TextEditingController();
  final _targetRole = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _linkedin = TextEditingController();
  final _github = TextEditingController();
  final _summary = TextEditingController();
  final _certifications = TextEditingController();
  final _languages = TextEditingController();
  final _skillSearch = TextEditingController();
  final _customSkill = TextEditingController();
  final _jobDescription = TextEditingController();
  final _coverCompany = TextEditingController();
  final _coverRole = TextEditingController();
  final _coverLetter = TextEditingController();

  List<_ExpControllers> _experiences = [_ExpControllers()];
  List<_ProjControllers> _projects = [_ProjControllers()];
  List<_EduControllers> _education = [_EduControllers()];
  List<String> _skills = [];
  String _templateId = 'classic';
  String _accentId = 'navy';
  String _draftId = CvDraft.newId();
  String _draftTitle = '';
  bool _exportAttempted = false;
  ImprovementReport? _improvementReport;
  bool _userEdited = false;
  Timer? _autosaveTimer;
  String _autosaveNote = 'Drafts autosave on this device only.';

  List<TextEditingController> get _scalarControllers => [
    _fullName,
    _targetRole,
    _email,
    _phone,
    _city,
    _linkedin,
    _github,
    _summary,
    _certifications,
    _languages,
  ];

  CvDraft get _draft => CvDraft(
    id: _draftId,
    title: _draftTitle,
    fullName: _fullName.text,
    targetRole: _targetRole.text,
    email: _email.text,
    phone: _phone.text,
    city: _city.text,
    linkedin: _linkedin.text,
    github: _github.text,
    summary: _summary.text,
    skills: List.of(_skills),
    experiences: _experiences.map((e) => e.entry).toList(),
    projects: _projects.map((e) => e.entry).toList(),
    education: _education.map((e) => e.entry).toList(),
    certifications: _certifications.text,
    languages: _languages.text,
    templateId: _templateId,
    accentId: _accentId,
  );

  @override
  void initState() {
    super.initState();
    for (final c in _scalarControllers) {
      c.addListener(_onChanged);
    }
    _skillSearch.addListener(() => setState(() {}));
    _jobDescription.addListener(() => setState(() {}));
    _attachEntryListeners();
    _restoreAutosave();
  }

  void _attachEntryListeners() {
    for (final e in _experiences) {
      for (final c in e.all) {
        c.addListener(_onChanged);
      }
    }
    for (final e in _projects) {
      for (final c in e.all) {
        c.addListener(_onChanged);
      }
    }
    for (final e in _education) {
      for (final c in e.all) {
        c.addListener(_onChanged);
      }
    }
  }

  Future<void> _restoreAutosave() async {
    final saved = await widget.draftsRepository.loadAutosave();
    if (!mounted || saved == null || saved.isBlank || _userEdited) return;
    _applyDraft(saved, note: 'Restored your autosaved draft.');
  }

  void _onChanged() {
    if (!mounted) return;
    _userEdited = true;
    setState(() {});
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 700), () async {
      await widget.draftsRepository.saveAutosave(_draft);
      if (mounted) {
        setState(() => _autosaveNote = 'Autosaved on this device.');
      }
    });
  }

  /// Loads a draft into the form (Saved tab, example).
  void loadDraft(CvDraft draft) {
    _userEdited = true;
    _improvementReport = null;
    _applyDraft(draft, note: 'Draft loaded. Changes autosave on this device.');
  }

  /// Loads a "Make my CV best" result: improved draft plus the report
  /// banner (before/after score, what was fixed, still to fix).
  void loadImproved(ImprovementReport report) {
    _userEdited = true;
    _improvementReport = report;
    _applyDraft(
      report.draft,
      note: 'Improved CV loaded. Changes autosave on this device.',
    );
  }

  void _applyDraft(CvDraft draft, {required String note}) {
    for (final e in _experiences) {
      e.dispose();
    }
    for (final e in _projects) {
      e.dispose();
    }
    for (final e in _education) {
      e.dispose();
    }
    _draftId = draft.id.isEmpty ? CvDraft.newId() : draft.id;
    _draftTitle = draft.title;
    _fullName.text = draft.fullName;
    _targetRole.text = draft.targetRole;
    _email.text = draft.email;
    _phone.text = draft.phone;
    _city.text = draft.city;
    _linkedin.text = draft.linkedin;
    _github.text = draft.github;
    _summary.text = draft.summary;
    _certifications.text = draft.certifications;
    _languages.text = draft.languages;
    _skills = List.of(draft.skills);
    _experiences = draft.experiences.isEmpty
        ? [_ExpControllers()]
        : draft.experiences.map(_ExpControllers.new).toList();
    _projects = draft.projects.isEmpty
        ? [_ProjControllers()]
        : draft.projects.map(_ProjControllers.new).toList();
    _education = draft.education.isEmpty
        ? [_EduControllers()]
        : draft.education.map(_EduControllers.new).toList();
    _templateId = draft.templateId;
    _accentId = draft.accentId;
    _exportAttempted = false;
    _autosaveNote = note;
    _attachEntryListeners();
    if (mounted) setState(() {});
    widget.draftsRepository.saveAutosave(_draft);
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    for (final c in [
      ..._scalarControllers,
      _skillSearch,
      _customSkill,
      _jobDescription,
      _coverCompany,
      _coverRole,
      _coverLetter,
    ]) {
      c.dispose();
    }
    for (final e in _experiences) {
      e.dispose();
    }
    for (final e in _projects) {
      e.dispose();
    }
    for (final e in _education) {
      e.dispose();
    }
    super.dispose();
  }

  // --- Actions ---------------------------------------------------------------

  void _fillExample() {
    loadDraft(CvDraft.example());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Example filled in — replace every line with your own '
          'facts before sending.',
        ),
      ),
    );
  }

  void _startBlank() {
    loadDraft(CvDraft.blank());
    _coverLetter.clear();
    _jobDescription.clear();
  }

  void _writeSummary() {
    final summary = CvTextBuilder.generateSummary(_draft);
    _summary.text = summary;
    _onChanged();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Summary written from your role, skills and projects. '
          'Edit it so it sounds like you.',
        ),
      ),
    );
  }

  Future<void> _saveDraft() async {
    final draft = _draft;
    final suggested = draft.title.isNotEmpty
        ? draft.title
        : (draft.fullName.trim().isEmpty
              ? 'My CV draft'
              : '${draft.fullName.trim()}'
                    '${draft.targetRole.trim().isEmpty ? '' : ' — ${draft.targetRole.trim()}'}');
    final titleController = TextEditingController(text: suggested);
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save CV draft'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Draft name'),
              autofocus: true,
            ),
            const SizedBox(height: 8),
            Text(
              'Saved in the local database on this device only. '
              'Nothing is uploaded.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(context).pop(titleController.text.trim()),
            child: const Text('Save draft'),
          ),
        ],
      ),
    );
    if (title == null || title.isEmpty || !mounted) return;
    _draftTitle = title;
    await widget.draftsRepository.save(_draft.copyWith(title: title));
    if (!mounted) return;
    setState(() => _autosaveNote = 'Draft “$title” saved on this device.');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft saved. Find it in the Saved tab.')),
    );
  }

  bool _validateForExport() {
    setState(() => _exportAttempted = true);
    if (_fullName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add your full name first — it goes at the top of '
            'the CV and in the file name.',
          ),
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _download(String fileName, Uint8List bytes, String label) async {
    try {
      await FilePicker.platform.saveFile(
        dialogTitle: label,
        fileName: fileName,
        bytes: bytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$label started: $fileName')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Download could not start here. Use Copy plain '
            'text instead.',
          ),
        ),
      );
    }
  }

  Future<void> _exportPdf() async {
    if (!_validateForExport()) return;
    final draft = _draft;
    await _download(
      CvTextBuilder.fileName(draft, 'pdf'),
      CvPdfWriter.build(draft),
      'Download PDF',
    );
  }

  Future<void> _exportTxt() async {
    if (!_validateForExport()) return;
    final draft = _draft;
    await _download(
      CvTextBuilder.fileName(draft, 'txt'),
      Uint8List.fromList(utf8.encode(CvTextBuilder.plainText(draft))),
      'Download .txt',
    );
  }

  Future<void> _copyPlainText() async {
    await Clipboard.setData(
      ClipboardData(text: CvTextBuilder.plainText(_draft)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Plain-text CV copied.')));
  }

  void _generateCoverLetter() {
    _coverLetter.text = CvTextBuilder.generateCoverLetter(
      _draft,
      company: _coverCompany.text,
      role: _coverRole.text,
    );
    setState(() {});
  }

  Future<void> _copyCoverLetter() async {
    if (_coverLetter.text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _coverLetter.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Cover letter copied.')));
  }

  Future<void> _downloadCoverLetter() async {
    if (_coverLetter.text.trim().isEmpty) return;
    final name = _fullName.text.trim().isEmpty
        ? 'Cover-Letter.txt'
        : '${CvTextBuilder.fileName(_draft, 'txt').replaceAll('-CV.txt', '')}'
              '-Cover-Letter.txt';
    await _download(
      name,
      Uint8List.fromList(utf8.encode(_coverLetter.text)),
      'Download cover letter',
    );
  }

  // --- Build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Build CV', style: TextStyle(fontWeight: FontWeight.w600)),
            Text(
              'Free ATS CV builder — no watermark, offline',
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1000;
          if (wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_improvementReport != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: _improvedBanner(draft),
                  ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 11,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: _formColumn(draft),
                        ),
                      ),
                      Expanded(
                        flex: 9,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                          child: _previewColumn(draft),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_improvementReport != null) ...[
                  _improvedBanner(draft),
                  const SizedBox(height: 16),
                ],
                _scoreCard(draft),
                const SizedBox(height: 16),
                _formColumn(draft, includeScore: false),
                const SizedBox(height: 24),
                const SectionTitle(
                  'Preview',
                  subtitle:
                      'Exactly what the PDF export contains: one column, '
                      'standard headings, selectable text.',
                ),
                const SizedBox(height: 8),
                _previewColumn(draft, includeScore: false),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _improvedBanner(CvDraft draft) {
    final report = _improvementReport!;
    final liveScore = CvAnalyzer.analyze(CvTextBuilder.plainText(draft)).score;
    final dark = AppTheme.isDark(context);
    return Card(
      color: dark ? const Color(0xFF0C3333) : const Color(0xFFE0F2F1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: dark ? AppTheme.tealBright : AppTheme.teal,
          width: 1.6,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_fix_high,
                  size: 22,
                  color: dark ? AppTheme.tealBright : AppTheme.teal,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Your improved CV is ready',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Before ${report.beforeScore} -> Now $liveScore. '
              'Edit anything below — the score updates live, and the '
              'draft autosaves on this device.',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.bandColorOf(context, liveScore),
                fontFeatures: AppTheme.tabular,
              ),
            ),
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: Icon(
                Icons.check_circle_outline,
                color: dark ? const Color(0xFF4CC38A) : AppTheme.success,
              ),
              title: Text(
                'What was fixed (${report.changesMade.length})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              children: [
                for (final change in report.changesMade)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.check, size: 18),
                    title: Text(change),
                  ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: Icon(
                Icons.pending_actions_outlined,
                color: dark ? AppTheme.amberFill : AppTheme.warning,
              ),
              title: Text(
                'Still to fix (${report.stillToFix.length})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              children: [
                if (report.stillToFix.isEmpty)
                  const ListTile(
                    dense: true,
                    title: Text(
                      'Nothing left — check every line is true, then '
                      'download the PDF.',
                    ),
                  )
                else
                  for (final fix in report.stillToFix)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.arrow_right, size: 18),
                      title: Text(fix),
                    ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _exportPdf,
                  icon: const Icon(Icons.download, size: 18),
                  label: const Text('Download PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: _saveDraft,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save draft'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _formColumn(CvDraft draft, {bool includeScore = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Build a CV an ATS can actually read',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Single column, standard headings, contact in the body, '
                  'exact job keywords used honestly, quantified bullets. '
                  'Free PDF and .txt export, no watermark, no account. '
                  'Drafts are stored in a local database on this device '
                  'only — there is no cloud upload, so your CV stays '
                  'private.',
                  style: TextStyle(color: AppTheme.secondaryOf(context)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _fillExample,
                      icon: const Icon(Icons.auto_fix_high, size: 18),
                      label: const Text('Fill an example'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _startBlank,
                      icon: const Icon(Icons.note_add_outlined, size: 18),
                      label: const Text('Start blank'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _saveDraft,
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('Save draft'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 16,
                      color: AppTheme.mutedOf(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _autosaveNote,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _sectionCard(
          icon: Icons.person_outline,
          title: 'Your details',
          children: [
            _field(
              _fullName,
              'Full name *',
              hint: 'e.g. Ayesha Khan',
              errorText: _exportAttempted && _fullName.text.trim().isEmpty
                  ? 'Your name is required before export.'
                  : null,
            ),
            _field(
              _targetRole,
              'Target role / title',
              hint: 'e.g. Flutter Developer Intern',
            ),
            _twoFields(
              _field(
                _email,
                'Email',
                hint: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
              ),
              _field(
                _phone,
                'Phone',
                hint: '+92 300 1234567',
                keyboardType: TextInputType.phone,
                errorText: _phoneError,
              ),
            ),
            _field(_city, 'City', hint: 'e.g. Sahiwal, Pakistan'),
            _twoFields(
              _field(_linkedin, 'LinkedIn', hint: 'linkedin.com/in/you'),
              _field(_github, 'GitHub / portfolio', hint: 'github.com/you'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _sectionCard(
          icon: Icons.summarize_outlined,
          title: 'Professional summary',
          children: [
            TextField(
              controller: _summary,
              maxLines: 4,
              minLines: 3,
              decoration: const InputDecoration(
                hintText:
                    'Two or three lines: who you are, what you build, '
                    'the role you want.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _writeSummary,
              icon: const Icon(Icons.edit_note, size: 18),
              label: const Text('Write my summary'),
            ),
            const SizedBox(height: 6),
            Text(
              'Built only from your role, skills and projects above — it '
              'invents no numbers or experience. Edit it afterwards.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _skillsCard(),
        const SizedBox(height: 16),
        _experiencesCard(),
        const SizedBox(height: 16),
        _projectsCard(),
        const SizedBox(height: 16),
        _educationCard(),
        const SizedBox(height: 16),
        _sectionCard(
          icon: Icons.workspace_premium_outlined,
          title: 'Certifications and languages',
          children: [
            TextField(
              controller: _certifications,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(
                labelText: 'Certifications (one per line)',
                hintText: 'e.g. Google UX Design Certificate (2026)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            _field(
              _languages,
              'Languages',
              hint: 'e.g. Urdu (native), English (professional)',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _jobMatchCard(draft),
        const SizedBox(height: 16),
        _coverLetterCard(),
      ],
    );
  }

  String? get _emailError {
    final value = _email.text.trim();
    if (value.isEmpty) return null;
    final ok = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
        .hasMatch(value);
    return ok ? null : 'That email does not look complete.';
  }

  String? get _phoneError {
    final value = _phone.text.trim();
    if (value.isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return (digits.length >= 10 && digits.length <= 13)
        ? null
        : 'Use 10-13 digits, e.g. +92 300 1234567.';
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: AppTheme.isDark(context)
                      ? AppTheme.tealBright
                      : AppTheme.teal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    String? errorText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
        ),
      ),
    );
  }

  /// Two fields side by side when there is room, stacked on narrow phones.
  Widget _twoFields(Widget a, Widget b) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(children: [a, b]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        );
      },
    );
  }

  Widget _skillsCard() {
    final query = _skillSearch.text.trim().toLowerCase();
    final grouped = SkillDatabase.byCategory;
    return _sectionCard(
      icon: Icons.psychology_outlined,
      title: 'Skills (${_skills.length} selected)',
      children: [
        Text(
          'Pick the skills you genuinely have. In the CV they are grouped '
          'by category so an ATS can parse them.',
          style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
        ),
        const SizedBox(height: 10),
        if (_skills.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in _skills)
                CategorySkillChip(
                  skill: skill,
                  selected: true,
                  onDeleted: () {
                    setState(() => _skills.remove(skill));
                    _onChanged();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _skillSearch,
          decoration: const InputDecoration(
            labelText: 'Search skills',
            hintText: 'e.g. Flutter, SQL, Postman',
            prefixIcon: Icon(Icons.search, size: 18),
          ),
        ),
        const SizedBox(height: 12),
        for (final entry in grouped.entries) ...[
          Builder(
            builder: (context) {
              final visible = entry.value
                  .where(
                    (s) => query.isEmpty || s.toLowerCase().contains(query),
                  )
                  .toList();
              if (visible.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.secondaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final skill in visible)
                          CategorySkillChip(
                            skill: skill,
                            selected: _skills.contains(skill),
                            onTap: () {
                              setState(() {
                                if (_skills.contains(skill)) {
                                  _skills.remove(skill);
                                } else {
                                  _skills.add(skill);
                                }
                              });
                              _onChanged();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _customSkill,
                decoration: const InputDecoration(
                  labelText: 'Add your own skill',
                  hintText: 'e.g. Riverpod',
                ),
                onSubmitted: (_) => _addCustomSkill(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _addCustomSkill,
              child: const Text('Add'),
            ),
          ],
        ),
      ],
    );
  }

  void _addCustomSkill() {
    final skill = _customSkill.text.trim();
    if (skill.isEmpty) return;
    setState(() {
      if (!_skills.contains(skill)) _skills.add(skill);
      _customSkill.clear();
    });
    _onChanged();
  }

  /// Action-verb starters + quantified-results prompt for bullet fields.
  /// They insert a verb only — numbers are the user's to add honestly.
  Widget _bulletHelp(TextEditingController bullets) {
    const verbs = [
      'Built',
      'Developed',
      'Designed',
      'Launched',
      'Improved',
      'Tested',
      'Automated',
      'Delivered',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final verb in verbs)
              ActionChip(
                label: Text(verb),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final text = bullets.text;
                  final needsNewLine = text.isNotEmpty && !text.endsWith('\n');
                  bullets.text = '$text${needsNewLine ? '\n' : ''}$verb ';
                  bullets.selection = TextSelection.collapsed(
                    offset: bullets.text.length,
                  );
                  _onChanged();
                },
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'One bullet per line. Add a real number where you can: users, '
          'students, %, counts or time saved — only numbers you can '
          'defend in an interview.',
          style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
        ),
      ],
    );
  }

  Widget _entryHeader(String label, VoidCallback? onRemove) {
    // Bottom padding keeps the heading clear of the floating label of the
    // first field below it (a filled field's label sits above its border).
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (onRemove != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              tooltip: 'Remove',
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }

  Widget _experiencesCard() {
    return _sectionCard(
      icon: Icons.work_outline,
      title: 'Experience',
      children: [
        for (var i = 0; i < _experiences.length; i++) ...[
          _entryHeader(
            'Experience ${i + 1}',
            _experiences.length > 1
                ? () {
                    setState(() => _experiences.removeAt(i).dispose());
                    _onChanged();
                  }
                : null,
          ),
          _twoFields(
            _field(
              _experiences[i].title,
              'Job title',
              hint: 'e.g. Flutter Intern',
            ),
            _field(_experiences[i].organisation, 'Organisation / company'),
          ),
          _field(
            _experiences[i].dates,
            'Dates',
            hint: 'e.g. Jun 2026 - Aug 2026',
          ),
          TextField(
            controller: _experiences[i].bullets,
            maxLines: 4,
            minLines: 3,
            decoration: const InputDecoration(
              labelText: 'Achievements (one bullet per line)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          _bulletHelp(_experiences[i].bullets),
          const SizedBox(height: 16),
        ],
        OutlinedButton.icon(
          onPressed: () {
            final entry = _ExpControllers();
            setState(() => _experiences.add(entry));
            for (final c in entry.all) {
              c.addListener(_onChanged);
            }
            _onChanged();
          },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add experience'),
        ),
      ],
    );
  }

  Widget _projectsCard() {
    return _sectionCard(
      icon: Icons.folder_open_outlined,
      title: 'Projects',
      children: [
        Text(
          'Students: projects are your experience. List 2-3 real ones.',
          style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _projects.length; i++) ...[
          _entryHeader(
            'Project ${i + 1}',
            _projects.length > 1
                ? () {
                    setState(() => _projects.removeAt(i).dispose());
                    _onChanged();
                  }
                : null,
          ),
          _twoFields(
            _field(_projects[i].title, 'Project name'),
            _field(
              _projects[i].tech,
              'Tech used',
              hint: 'e.g. Flutter, Firebase',
            ),
          ),
          _field(_projects[i].dates, 'Dates', hint: 'e.g. 2026'),
          TextField(
            controller: _projects[i].bullets,
            maxLines: 4,
            minLines: 3,
            decoration: const InputDecoration(
              labelText: 'What you built (one bullet per line)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          _bulletHelp(_projects[i].bullets),
          const SizedBox(height: 16),
        ],
        OutlinedButton.icon(
          onPressed: () {
            final entry = _ProjControllers();
            setState(() => _projects.add(entry));
            for (final c in entry.all) {
              c.addListener(_onChanged);
            }
            _onChanged();
          },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add project'),
        ),
      ],
    );
  }

  Widget _educationCard() {
    return _sectionCard(
      icon: Icons.school_outlined,
      title: 'Education',
      children: [
        for (var i = 0; i < _education.length; i++) ...[
          _entryHeader(
            'Education ${i + 1}',
            _education.length > 1
                ? () {
                    setState(() => _education.removeAt(i).dispose());
                    _onChanged();
                  }
                : null,
          ),
          _twoFields(
            _field(
              _education[i].degree,
              'Degree',
              hint: 'e.g. BS Software Engineering',
            ),
            _field(_education[i].institution, 'Institution'),
          ),
          _twoFields(
            _field(_education[i].years, 'Years', hint: 'e.g. 2024 - 2028'),
            _field(
              _education[i].details,
              'Details / CGPA',
              hint: 'e.g. CGPA 3.40',
            ),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: () {
            final entry = _EduControllers();
            setState(() => _education.add(entry));
            for (final c in entry.all) {
              c.addListener(_onChanged);
            }
            _onChanged();
          },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add education'),
        ),
      ],
    );
  }

  Widget _jobMatchCard(CvDraft draft) {
    final jd = _jobDescription.text.trim();
    final result = jd.isEmpty ? null : JobMatch.matchSkills(_skills, jd);
    return _sectionCard(
      icon: Icons.work_outline,
      title: 'Job description match',
      children: [
        Text(
          'Paste a job ad. You will see which of its skills your CV '
          'already shows and which are missing. Missing skills are never '
          'added for you — add one only if you genuinely have it.',
          style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _jobDescription,
          maxLines: 6,
          minLines: 3,
          decoration: const InputDecoration(
            hintText: 'Paste the job description here',
            alignLabelWithHint: true,
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  result.totalSkills == 0
                      ? 'No checklist skills were named in that job '
                            'description.'
                      : '${result.matchedSkills.length} of '
                            '${result.totalSkills} job skills in your CV',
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
                  CategorySkillChip(skill: skill, selected: true),
              ],
            ),
          ],
          if (result.missingSkills.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Missing — add only if you have it',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            for (final skill in result.missingSkills)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    CategorySkillChip(skill: skill),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          if (!_skills.contains(skill)) _skills.add(skill);
                        });
                        _onChanged();
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('I have this — add'),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ],
    );
  }

  Widget _coverLetterCard() {
    return _sectionCard(
      icon: Icons.mail_outline,
      title: 'Cover letter',
      children: [
        Text(
          'Generated from your CV details only — no invented '
          'achievements. Edit it before sending.',
          style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
        ),
        const SizedBox(height: 10),
        _twoFields(
          _field(_coverCompany, 'Company name'),
          _field(_coverRole, 'Role', hint: 'Defaults to your target role'),
        ),
        OutlinedButton.icon(
          onPressed: _generateCoverLetter,
          icon: const Icon(Icons.edit_note, size: 18),
          label: const Text('Generate cover letter'),
        ),
        if (_coverLetter.text.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _coverLetter,
            maxLines: 12,
            minLines: 8,
            decoration: const InputDecoration(
              labelText: 'Your cover letter (editable)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _copyCoverLetter,
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy cover letter'),
              ),
              OutlinedButton.icon(
                onPressed: _downloadCoverLetter,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Download .txt'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _previewColumn(CvDraft draft, {bool includeScore = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (includeScore) ...[
          _scoreCard(draft),
          const SizedBox(height: 16),
          const SectionTitle(
            'Preview',
            subtitle:
                'Exactly what the PDF export contains: one column, '
                'standard headings, selectable text.',
          ),
          const SizedBox(height: 8),
        ],
        _templateCard(),
        const SizedBox(height: 12),
        CvPreview(draft: draft),
        const SizedBox(height: 12),
        _exportCard(draft),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            leading: Icon(
              Icons.visibility_outlined,
              color: AppTheme.isDark(context)
                  ? const Color(0xFF7FB3E8)
                  : AppTheme.info,
            ),
            title: const Text(
              'ATS parser preview',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'The exact plain text an ATS reads from your CV.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.isDark(context)
                      ? AppTheme.darkBackground
                      : const Color(0xFFF6F1E3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.hairlineOf(context),
                    width: 1.2,
                  ),
                ),
                child: SelectableText(
                  CvTextBuilder.plainText(draft).isEmpty
                      ? '(nothing yet — start filling the form)'
                      : CvTextBuilder.plainText(draft),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _scoreCard(CvDraft draft) {
    final plain = CvTextBuilder.plainText(draft);
    final analysis = CvAnalyzer.analyze(plain);
    final checklist = CvTextBuilder.checklist(draft);
    final doneCount = checklist.where((c) => c.done).length;
    final pages = CvTextBuilder.estimatePages(draft);
    final pageLabel = draft.isBlank
        ? 'about 0 pages'
        : pages <= 1.05
        ? 'about 1 page'
        : 'about ${pages.toStringAsFixed(1)} pages';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.bandColorOf(context, analysis.score),
                      width: 4,
                    ),
                    color: AppTheme.cardOf(context),
                  ),
                  child: Text(
                    '${analysis.score}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.bandColorOf(context, analysis.score),
                      fontFeatures: AppTheme.tabular,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live ATS score: ${analysis.score} / 100',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${analysis.verdict} · '
                        '${CvTextBuilder.wordCount(draft)} words · '
                        '$pageLabel',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      BandBar(percent: analysis.score),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Completeness checklist ($doneCount/${checklist.length})',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final item in checklist)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      item.done
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: item.done
                          ? (AppTheme.isDark(context)
                                ? const Color(0xFF4CC38A)
                                : AppTheme.success)
                          : AppTheme.mutedOf(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: TextStyle(
                              fontWeight: item.done
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                            ),
                          ),
                          if (!item.done)
                            Text(
                              item.hint,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.mutedOf(context),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      item.done ? 'Done' : 'To do',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: item.done
                            ? (AppTheme.isDark(context)
                                  ? const Color(0xFF4CC38A)
                                  : AppTheme.success)
                            : (AppTheme.isDark(context)
                                  ? AppTheme.amberFill
                                  : AppTheme.warning),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _templateCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Template and accent',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'All templates are ATS-safe: one column, standard headings, '
              'no tables, icons or photo. They differ in typography and '
              'spacing only.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final template in CvTemplates.all)
                  ChoiceChip(
                    label: Text(template.name),
                    selected: _templateId == template.id,
                    onSelected: (_) {
                      setState(() {
                        _templateId = template.id;
                        _accentId = template.defaultAccentId;
                      });
                      _onChanged();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              CvTemplates.byId(_templateId).description,
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final accent in CvAccents.all)
                  ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: accent.color,
                      radius: 8,
                    ),
                    label: Text(accent.name),
                    selected: _accentId == accent.id,
                    onSelected: (_) {
                      setState(() => _accentId = accent.id);
                      _onChanged();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _exportCard(CvDraft draft) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Export — free, no watermark',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'PDF with real selectable text, named '
              '${CvTextBuilder.fileName(draft, 'pdf')}. The .txt is the '
              'plain ATS version. Note: the PDF uses a standard font, so '
              'non-Latin characters (for example Urdu) are simplified in '
              'the PDF — the .txt always keeps your full text.',
              style: TextStyle(fontSize: 12, color: AppTheme.mutedOf(context)),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _exportPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Download PDF'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exportTxt,
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('Download .txt'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyPlainText,
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy plain text'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
