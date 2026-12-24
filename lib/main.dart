/// Mm Exam — GED + Grade 12 mock exam app. Fully offline, no account, no API.
///
/// Startup: runApp immediately with a light loading screen, then load
/// content + saved state asynchronously. Storage is never awaited before
/// the first frame (black-screen lesson from the YBS app).
library;

import 'package:flutter/material.dart';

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
    const seed = Color(0xFF1565C0);
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: brightness,
      ),
      fontFamily: 'NotoSansMyanmar',
      useMaterial3: true,
    );
    return MaterialApp(
      title: 'Mm Exam',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: ThemeMode.system, // dark follows system, no toggle
      home: AnimatedBuilder(
        animation: state,
        builder: (context, _) => state.loaded
            ? ShellScreen(state: state)
            : Scaffold(
                backgroundColor: Colors.white, // light launch background
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.school, size: 64, color: seed),
                      const SizedBox(height: 16),
                      Text(
                        'Mm Exam',
                        style: Theme.of(context).textTheme.headlineMedium,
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: s.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            label: s.lessons,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.dueWrong.isNotEmpty,
              label: Text('${state.dueWrong.length}'),
              child: const Icon(Icons.book_outlined),
            ),
            label: s.t('အမှား', 'Wrong'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            label: s.t('အစီအစဉ်', 'Plan'),
          ),
        ],
      ),
    );
  }
}
