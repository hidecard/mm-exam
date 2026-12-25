/// Mm Exam — GED + Grade 12 mock exam app, part of the AtuThin Ecosystem
/// (https://www.atuthin.com/). Fully offline, no account, no API.
///
/// Startup: runApp immediately with a light loading screen, then load
/// content + saved state asynchronously. Storage is never awaited before
/// the first frame (black-screen lesson from the YBS app).
library;

import 'package:flutter/material.dart';

import 'src/design.dart';
import 'src/lessons_screens.dart';
import 'src/screens.dart';
import 'src/store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  runApp(MmExamApp(state: state));
  // Fire-and-forget: UI is already on screen with a loading state.
  state.load();
}

class MmExamApp extends StatelessWidget {
  final AppState state;
  const MmExamApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) => MaterialApp(
        title: 'Mm Exam',
        debugShowCheckedModeBanner: false,
        theme: mmTheme(Brightness.light),
        darkTheme: mmTheme(Brightness.dark),
        // Smith 2026-12-24: System / Light / Dark selector, persisted.
        themeMode: switch (state.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        home: state.loaded
            ? ShellScreen(state: state)
            : Scaffold(
                backgroundColor: Colors.white, // light launch background
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.school_rounded,
                        size: 64,
                        color: Brand.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Mm Exam',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.s.appSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Brand.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class ShellScreen extends StatefulWidget {
  final AppState state;
  const ShellScreen({super.key, required this.state});
  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final s = state.s;
    final tabs = <Widget>[
      HomeScreen(state: state),
      LessonsHomeScreen(state: state, embedded: true),
      WrongBookScreen(state: state),
      StudyPlanScreen(state: state),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(s.appName, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: Icon(switch (state.themeMode) {
              'light' => Icons.light_mode_rounded,
              'dark' => Icons.dark_mode_rounded,
              _ => Icons.brightness_auto_rounded,
            }),
            tooltip: s.theme,
            onPressed: () => showThemeSheet(
              context,
              current: state.themeMode,
              title: s.theme,
              systemLabel: s.themeSystem,
              lightLabel: s.themeLight,
              darkLabel: s.themeDark,
              onSelected: (v) {
                state.themeMode = v;
                state.save();
              },
            ),
          ),
          TextButton(
            onPressed: () {
              state.langMm = !state.langMm;
              state.save();
            },
            child: Text(s.language),
          ),
          IconButton(
            icon: const Icon(Icons.workspace_premium_outlined),
            visualDensity: VisualDensity.compact,
            tooltip: s.licence,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => LicenceScreen(state: state)),
            ),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) => tabs[_tab],
      ),
      bottomNavigationBar: FloatingNav(
        selectedIndex: _tab,
        onSelected: (i) => setState(() => _tab = i),
        items: [
          FloatingNavItem(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            label: s.home,
          ),
          FloatingNavItem(
            icon: Icons.menu_book_outlined,
            selectedIcon: Icons.menu_book_rounded,
            label: s.lessons,
          ),
          FloatingNavItem(
            icon: Icons.book_outlined,
            selectedIcon: Icons.book_rounded,
            label: s.t('အမှား', 'Wrong'),
            badge: state.dueWrong.length,
          ),
          FloatingNavItem(
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            label: s.t('အစီအစဉ်', 'Plan'),
          ),
        ],
      ),
    );
  }
}
