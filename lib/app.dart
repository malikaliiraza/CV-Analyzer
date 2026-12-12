import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/analyzer/presentation/pages/analyzer_page.dart';
import 'features/builder/data/cv_drafts_repository.dart';
import 'features/builder/domain/models/cv_draft.dart';
import 'features/builder/domain/services/cv_improver.dart';
import 'features/builder/presentation/pages/builder_page.dart';
import 'features/saved/data/saved_analyses_repository.dart';
import 'features/saved/presentation/pages/saved_page.dart';

/// App root: light/dark themes (persisted) + bottom navigation.
///
/// Three tabs: Analyse (paste or import a CV, see the score, role fits and
/// fixes, or tap "Make my CV best" to rebuild it), Build CV (free ATS CV builder with PDF export) and Saved (CV
/// drafts and analyses stored on the device). Everything is rule-based and
/// runs fully offline — no account, no API key, no upload, no cloud
/// database. Drafts live in a local database on the device only.
class CvAnalyzerApp extends StatefulWidget {
  const CvAnalyzerApp({super.key});

  @override
  State<CvAnalyzerApp> createState() => _CvAnalyzerAppState();
}

class _CvAnalyzerAppState extends State<CvAnalyzerApp> {
  static const String _themeKey = 'theme_dark_v1';
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _isDark = prefs.getBool(_themeKey) ?? false);
  }

  Future<void> _toggleTheme() async {
    setState(() => _isDark = !_isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, _isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CV Analyzer',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: _HomeShell(isDark: _isDark, onToggleTheme: _toggleTheme),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({required this.isDark, required this.onToggleTheme});

  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;
  int _savedRefreshToken = 0;
  final SavedAnalysesRepository _savedRepository = SavedAnalysesRepository();
  final CvDraftsRepository _draftsRepository = CvDraftsRepository();
  final GlobalKey<BuilderPageState> _builderKey = GlobalKey<BuilderPageState>();

  void _openInBuilder(CvDraft draft) {
    setState(() => _index = 1);
    // The builder stays alive in the IndexedStack, so its state is ready.
    _builderKey.currentState?.loadDraft(draft);
  }

  void _openImprovedInBuilder(ImprovementReport report) {
    setState(() => _index = 1);
    _builderKey.currentState?.loadImproved(report);
  }

  void _onTabTapped(int value) {
    setState(() {
      // The Saved page stays alive in the IndexedStack; bumping the token
      // makes it reload each time the tab is opened.
      if (value == 2) _savedRefreshToken++;
      _index = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      AnalyzerPage(
        savedRepository: _savedRepository,
        isDark: widget.isDark,
        onToggleTheme: widget.onToggleTheme,
        onBuildFromCv: _openImprovedInBuilder,
      ),
      BuilderPage(
        key: _builderKey,
        draftsRepository: _draftsRepository,
        isDark: widget.isDark,
        onToggleTheme: widget.onToggleTheme,
      ),
      SavedPage(
        repository: _savedRepository,
        draftsRepository: _draftsRepository,
        refreshToken: _savedRefreshToken,
        isDark: widget.isDark,
        onToggleTheme: widget.onToggleTheme,
        onOpenDraft: _openInBuilder,
        onBuildFromCv: _openImprovedInBuilder,
      ),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.cardOf(context),
          border: Border(
            top: BorderSide(color: AppTheme.hairlineOf(context), width: 1.2),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: _onTabTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.description_outlined),
              activeIcon: Icon(Icons.description),
              label: 'Analyse',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.edit_document),
              activeIcon: Icon(Icons.edit_document),
              label: 'Build CV',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bookmark_outline),
              activeIcon: Icon(Icons.bookmark),
              label: 'Saved',
            ),
          ],
        ),
      ),
    );
  }
}
