import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_selectionarea/flutter_markdown_selectionarea.dart';

const markdownCunks = [
  '''
### Problem

We're building an LLM based tool for one of our FilledStacks clients. 
  ''',
  '''
As with ChatGPT, the response from the LLM is streamed back to us.
  ''',
  '''
The text comes back as it 
  ''',
  '''
is being completed. 
  ''',
  '''
Here's an example of how
  ''',
  '''
paragraph would be returned:
  ''',
  '''
**The full paragraph**

"I need every new
  ''',
  '''
word being added to the text to animate i
  ''',
  '''
n using a fade functionality. This an
  ''',
  '''
example of this can be seen when using Gemini chat."
  ''',
  '''
**How it's returned**

"I need"
  ''',
  '''
"I need every new word"
  ''',
  '''
"I need every new word
  ''',
  '''
being added to"
  ''',
  '''
"I need every new word being
  ''',
  '''
added to the text"
  ''',
  '''
"I need every new word being added to the text to animate in"
  ''',
];

const defaultMessage = 'Tap FAB to add markdown';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage>
    with SingleTickerProviderStateMixin {
  String _currentMarkdown = defaultMessage;
  String _previousMarkdown = defaultMessage;
  int _markdownIndex = 0;

  late final AnimationController _fadeController;
  late final CurvedAnimation _fadeAnimation;

  Timer? _wordTimer;
  final List<String> _pendingWords = [];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
      value: 1.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _wordTimer?.cancel();
    _fadeAnimation.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _addMarkdown() {
    if (_markdownIndex >= markdownCunks.length) return;

    final chunk = markdownCunks[_markdownIndex];
    _markdownIndex++;

    final tokens =
        RegExp(r'\S+\s*|\s+').allMatches(chunk).map((m) => m.group(0)!).toList();
    _pendingWords.addAll(tokens);

    if (_wordTimer == null || !_wordTimer!.isActive) {
      _startStreaming();
    }
  }

  void _startStreaming() {
    _wordTimer = Timer.periodic(const Duration(milliseconds: 70), (timer) {
      if (_pendingWords.isEmpty) {
        timer.cancel();
        _wordTimer = null;
        return;
      }

      setState(() {
        _previousMarkdown = _currentMarkdown;
        final word = _pendingWords.removeAt(0);
        if (_currentMarkdown == defaultMessage) {
          _currentMarkdown = word;
        } else {
          _currentMarkdown += word;
        }
      });

      _fadeController.forward(from: 0.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, _) {
                final t = _fadeAnimation.value;
                return Stack(
                  children: [
                    // Old text crossfading out — keeps old text stable
                    // Combined opacity: (1-t) from this + t from below = 1.0
                    Opacity(
                      opacity: 1.0 - t,
                      child: RepaintBoundary(
                        child: MarkdownBody(data: _previousMarkdown),
                      ),
                    ),
                    // Full text (old + new) crossfading in
                    // New text appears at opacity t (fades from 0→1)
                    Opacity(
                      opacity: t,
                      child: RepaintBoundary(
                        child: MarkdownBody(data: _currentMarkdown),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addMarkdown,
        tooltip: 'Add markdown',
        child: const Icon(Icons.add),
      ),
    );
  }
}
