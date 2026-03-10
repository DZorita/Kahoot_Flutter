import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GameScreen extends StatefulWidget {
  final String gameCode;
  final String playerId;

  const GameScreen({super.key, required this.gameCode, required this.playerId});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _hasAnswered = false;
  int _lastQuestionIndex = -1;

  void _submitAnswer(int answerIndex) async {
    if (_hasAnswered) return;

    setState(() => _hasAnswered = true);

    // Save answer to subcollection
    // We need the current question index first, but for now we assume the stream handles logic
    // We'll get the latest index from the parent widget's build method stream if possible,
    // or just assume we answer the *current* active question.
    // For safety, we fetch the game state one time or use the Stream value.

    // Actually, better to do it inside the StreamBuilder or store current index in State.
    // See logic below in build()
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('games')
          .doc(widget.gameCode)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final dataObject = snapshot.data!.data();
        if (dataObject == null) {
          return const Scaffold(body: Center(child: Text('Game data is null')));
        }

        // SAFE CAST
        final data = dataObject as Map<String, dynamic>;

        if (data['status'] == 'finished') {
          return Scaffold(
            backgroundColor: const Color(0xFF46178F),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "¡Juego Terminado!",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    icon: const Icon(Icons.home),
                    label: const Text(
                      "Volver al Inicio",
                      style: TextStyle(fontSize: 18),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF46178F),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final currentQuestionIndex = data['currentQuestionIndex'] as int? ?? 0;
        final currentQuestionText =
            data['currentQuestion'] as String? ?? 'Waiting for question...';
        final timeLeft = data['timeLeft'] as int? ?? 25;
        const questionDuration = 25;

        // Check reset state
        if (currentQuestionIndex != _lastQuestionIndex) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _hasAnswered = false;
                _lastQuestionIndex = currentQuestionIndex;
              });
            }
          });
        }

        if (_hasAnswered) return _buildAnsweredScreen();

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text('Quiz Q${currentQuestionIndex + 1}'),
            automaticallyImplyLeading: false,
            backgroundColor: const Color(0xFF46178F),
            foregroundColor: Colors.white,
          ),
          body: Column(
            children: [
              // Progress bar synced with teacher timer
              LinearProgressIndicator(
                value: timeLeft / questionDuration,
                color: timeLeft < 6 ? Colors.red : const Color(0xFF46178F),
                backgroundColor: Colors.grey[300],
                minHeight: 8,
              ),
              // Countdown text
              Container(
                color: timeLeft < 6 ? Colors.red[50] : Colors.purple[50],
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.timer,
                      size: 18,
                      color: timeLeft < 6 ? Colors.red : Colors.purple,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$timeLeft s',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: timeLeft < 6 ? Colors.red : Colors.purple,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  currentQuestionText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _AnswerButton(
                        color: Colors.red,
                        icon: Icons.change_history,
                        onTap: () => _onAnswerTap(0, currentQuestionIndex),
                      ),
                    ),
                    Expanded(
                      child: _AnswerButton(
                        color: Colors.blue,
                        icon: Icons.crop_square,
                        onTap: () => _onAnswerTap(1, currentQuestionIndex),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _AnswerButton(
                        color: Colors.amber,
                        icon: Icons.circle_outlined,
                        onTap: () => _onAnswerTap(2, currentQuestionIndex),
                      ),
                    ),
                    Expanded(
                      child: _AnswerButton(
                        color: Colors.green,
                        icon: Icons.square,
                        onTap: () => _onAnswerTap(3, currentQuestionIndex),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _onAnswerTap(int index, int questionIndex) {
    setState(() => _hasAnswered = true);

    FirebaseFirestore.instance
        .collection('games')
        .doc(widget.gameCode)
        .collection('questions')
        .doc(questionIndex.toString())
        .collection('answers')
        .doc(widget.playerId) // Use userID as doc ID to prevent duplicates
        .set({
          'answerIndex': index,
          'timestamp': FieldValue.serverTimestamp(),
          'playerName': 'Unknown', // Could pass name if needed
        });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Answer Sent!')));
  }

  Widget _buildAnsweredScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 100),
            const SizedBox(height: 20),
            const Text(
              'Answer Sent!',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Wait for next question...',
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _AnswerButton({
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(child: Icon(icon, color: Colors.white, size: 60)),
      ),
    );
  }
}
