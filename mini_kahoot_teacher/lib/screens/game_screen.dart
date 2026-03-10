import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'scoreboard_screen.dart';

class GameScreen extends StatefulWidget {
  final String gameCode;

  const GameScreen({super.key, required this.gameCode});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  List<QueryDocumentSnapshot> _questions = [];
  int _currentQuestionIndex = 0;
  bool _isLoading = true;
  Timer? _timer;
  int _timeLeft = 25;
  bool _isTimerRunning = false;
  static const int _questionDuration = 25;
  int _totalPlayers = 0;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  Future<void> _initGame() async {
    // 1. Fetch Questions
    final questionsSnapshot = await FirebaseFirestore.instance
        .collection('questions')
        .get();

    if (questionsSnapshot.docs.isEmpty) {
      // Handle no questions case
      setState(() => _isLoading = false);
      return;
    }

    setState(() {
      _questions = questionsSnapshot.docs;
      _isLoading = false;
    });

    // 2. Count Players
    final playersSnapshot = await FirebaseFirestore.instance
        .collection('games')
        .doc(widget.gameCode)
        .collection('players')
        .get();

    _totalPlayers = playersSnapshot.docs.length;

    // 3. Start First Question
    _startQuestion();
  }

  void _startQuestion() async {
    if (_currentQuestionIndex >= _questions.length) {
      _endGame();
      return;
    }

    // Reset State
    _timer?.cancel();
    setState(() {
      _timeLeft = _questionDuration;
      _isTimerRunning = false;
    });

    final currentQ =
        _questions[_currentQuestionIndex].data() as Map<String, dynamic>;

    // Update Game State in Firestore for Students
    await FirebaseFirestore.instance
        .collection('games')
        .doc(widget.gameCode)
        .update({
          'currentQuestionIndex': _currentQuestionIndex,
          'currentQuestion': currentQ['question'],
          'answers': currentQ['answers'], // List of strings
          'questionState': 'active', // 'active' or 'showing_results'
          'timeLeft': _questionDuration,
          'timestamp': FieldValue.serverTimestamp(),
        });

    // Auto-start timer
    _startTimer();
  }

  void _startTimer() {
    setState(() => _isTimerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
        // Sync timeLeft to Firestore so students can show a progress bar
        FirebaseFirestore.instance
            .collection('games')
            .doc(widget.gameCode)
            .update({'timeLeft': _timeLeft});
      } else {
        timer.cancel();
        _nextQuestion();
      }
    });
  }

  void _nextQuestion() {
    _timer?.cancel();
    setState(() {
      _currentQuestionIndex++;
    });
    _startQuestion();
  }

  void _endGame() async {
    await FirebaseFirestore.instance
        .collection('games')
        .doc(widget.gameCode)
        .update({'status': 'finished'});

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ScoreboardScreen(gameCode: widget.gameCode, questions: _questions),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_questions.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("No questions found in database!")),
      );
    }

    final currentQ =
        _questions[_currentQuestionIndex].data() as Map<String, dynamic>;

    // Robust parsing for answers (can be List or Map)
    List<String> answers = [];
    final rawAnswers = currentQ['answers'];
    if (rawAnswers is List) {
      answers = List<String>.from(rawAnswers);
    } else if (rawAnswers is Map) {
      // If it's a Map (e.g., {'A': '...', 'B': '...'}), convert to sorted list
      final sortedKeys = rawAnswers.keys.toList()..sort();
      answers = sortedKeys.map((k) => rawAnswers[k].toString()).toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      appBar: AppBar(
        title: Text('Game PIN: ${widget.gameCode}'),
        automaticallyImplyLeading: false,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text(
                '${_currentQuestionIndex + 1}/${_questions.length}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Timer Bar - always visible
          LinearProgressIndicator(
            value: _timeLeft / _questionDuration,
            color: _timeLeft < 6 ? Colors.red : Colors.purple,
            backgroundColor: Colors.grey[300],
            minHeight: 10,
          ),

          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(30),
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Text(
                      currentQ['question'],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Answer Listener Logic
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('games')
                        .doc(widget.gameCode)
                        .collection('questions')
                        .doc(_currentQuestionIndex.toString())
                        .collection('answers')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox();

                      final answerCount = snapshot.data!.docs.length;

                      // AUTO-ADVANCE LOGIC:
                      // If all players answered AND timer isn't running, start it.
                      if (answerCount >= _totalPlayers &&
                          _totalPlayers > 0 &&
                          !_isTimerRunning) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _startTimer();
                        });
                      }

                      return Text(
                        '$answerCount / $_totalPlayers Answered',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _isTimerRunning ? Colors.red : Colors.grey,
                        ),
                      );
                    },
                  ),

                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      '⏱ $_timeLeft s',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _timeLeft < 6 ? Colors.red : Colors.blue[700],
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      _AnswerCard(
                        color: Colors.red,
                        text: answers.isNotEmpty ? answers[0] : '',
                        icon: Icons.change_history,
                      ),
                      _AnswerCard(
                        color: Colors.blue,
                        text: answers.length > 1 ? answers[1] : '',
                        icon: Icons.crop_square,
                      ),
                      _AnswerCard(
                        color: Colors.amber,
                        text: answers.length > 2 ? answers[2] : '',
                        icon: Icons.circle_outlined,
                      ),
                      _AnswerCard(
                        color: Colors.green,
                        text: answers.length > 3 ? answers[3] : '',
                        icon: Icons.square,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  final Color color;
  final String text;
  final IconData icon;

  const _AnswerCard({
    required this.color,
    required this.text,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      height: 100,
      color: color,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 30),
          const SizedBox(height: 5),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
