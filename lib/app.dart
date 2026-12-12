import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/analyzer/presentation/pages/analyzer_page.dart';
import 'features/saved/data/saved_analyses_repository.dart';
import 'features/saved/presentation/pages/saved_page.dart';

/// App root: light professional theme + bottom navigation.
///
/// Two tabs: Analyse (paste or import a CV, see the score, role fits and
/// fixes) and Saved (analyses stored on the device). The analysis itself is
/// rule-based and runs fully offline — no account, no API key, no upload.
class CvAnalyzerApp extends StatelessWidget {
  const CvAnalyzerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CV Analyzer',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const _HomeShell(),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;
  int _savedRefreshToken = 0;
  final SavedAnalysesRepository _savedRepository = SavedAnalysesRepository();

  List<Widget> get _pages => [
    AnalyzerPage(savedRepository: _savedRepository),
    SavedPage(repository: _savedRepository, refreshToken: _savedRefreshToken),
  ];

  void _onTabTapped(int value) {
    setState(() {
      // The Saved page stays alive in the IndexedStack; bumping the token
      // makes it reload each time the tab is opened.
      if (value == 1) _savedRefreshToken++;
      _index = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppTheme.card,
          border: Border(top: BorderSide(color: AppTheme.hairline, width: 1.2)),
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
