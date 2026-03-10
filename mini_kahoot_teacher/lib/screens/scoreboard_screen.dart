import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ScoreboardScreen extends StatefulWidget {
  final String gameCode;
  final List<QueryDocumentSnapshot> questions;

  const ScoreboardScreen({
    super.key,
    required this.gameCode,
    required this.questions,
  });

  @override
  State<ScoreboardScreen> createState() => _ScoreboardScreenState();
}

class _ScoreboardScreenState extends State<ScoreboardScreen> {
  List<_PlayerScore> _scores = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _computeScores();
  }

  Future<void> _computeScores() async {
    final db = FirebaseFirestore.instance;

    // 1. Get all players
    final playersSnap = await db
        .collection('games')
        .doc(widget.gameCode)
        .collection('players')
        .get();

    // Map uid -> name
    final Map<String, String> playerNames = {
      for (final doc in playersSnap.docs)
        doc.id: (doc.data()['name'] as String?) ?? 'Unknown',
    };

    // Map uid -> correctCount
    final Map<String, int> correctCounts = {
      for (final uid in playerNames.keys) uid: 0,
    };

    // 2. For each question, get correct answer index and compare with players' answers
    for (int i = 0; i < widget.questions.length; i++) {
      final qData = widget.questions[i].data() as Map<String, dynamic>;
      final correctLetter = qData['correctAnswer'] as String? ?? '';
      // correctAnswer is stored as 'A','B','C','D' → convert to index
      final correctIndex = ['A', 'B', 'C', 'D'].indexOf(correctLetter);
      if (correctIndex == -1) continue;

      final answersSnap = await db
          .collection('games')
          .doc(widget.gameCode)
          .collection('questions')
          .doc(i.toString())
          .collection('answers')
          .get();

      for (final answerDoc in answersSnap.docs) {
        final uid = answerDoc.id;
        final answerIndex = answerDoc.data()['answerIndex'] as int? ?? -1;
        if (answerIndex == correctIndex && correctCounts.containsKey(uid)) {
          correctCounts[uid] = correctCounts[uid]! + 1;
        }
      }
    }

    // 3. Build sorted list
    final scores = playerNames.entries.map((e) {
      return _PlayerScore(
        name: e.value,
        correct: correctCounts[e.key] ?? 0,
        total: widget.questions.length,
      );
    }).toList()..sort((a, b) => b.correct.compareTo(a.correct));

    setState(() {
      _scores = scores;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F),
      appBar: AppBar(
        title: const Text('🏆 Resultados Finales'),
        backgroundColor: const Color(0xFF46178F),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    'Calculando puntuaciones...',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
            )
          : _scores.isEmpty
          ? const Center(
              child: Text(
                'No hay jugadores registrados.',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            )
          : Column(
              children: [
                const SizedBox(height: 12),
                Text(
                  '${widget.questions.length} preguntas · ${_scores.length} jugadores',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _scores.length,
                    itemBuilder: (context, index) {
                      final entry = _scores[index];
                      final isTop3 = index < 3;
                      final medals = ['🥇', '🥈', '🥉'];
                      final medal = isTop3 ? medals[index] : '${index + 1}.';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isTop3
                              ? Colors.white
                              : Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            if (isTop3)
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Rank / Medal
                            SizedBox(
                              width: 40,
                              child: Text(
                                medal,
                                style: TextStyle(
                                  fontSize: isTop3 ? 26 : 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Player name
                            Expanded(
                              child: Text(
                                entry.name,
                                style: TextStyle(
                                  fontSize: isTop3 ? 20 : 17,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF46178F),
                                ),
                              ),
                            ),
                            // Score bar + count
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${entry.correct}/${entry.total} ✔',
                                  style: TextStyle(
                                    fontSize: isTop3 ? 18 : 15,
                                    fontWeight: FontWeight.bold,
                                    color: entry.correct == entry.total
                                        ? Colors.green[700]
                                        : const Color(0xFF46178F),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 100,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: entry.total > 0
                                          ? entry.correct / entry.total
                                          : 0,
                                      backgroundColor: Colors.grey[300],
                                      color: _scoreColor(
                                        entry.correct,
                                        entry.total,
                                      ),
                                      minHeight: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    icon: const Icon(Icons.home),
                    label: const Text(
                      'Volver al inicio',
                      style: TextStyle(fontSize: 18),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF46178F),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Color _scoreColor(int correct, int total) {
    if (total == 0) return Colors.grey;
    final ratio = correct / total;
    if (ratio >= 0.8) return Colors.green;
    if (ratio >= 0.5) return Colors.orange;
    return Colors.red;
  }
}

class _PlayerScore {
  final String name;
  final int correct;
  final int total;

  _PlayerScore({
    required this.name,
    required this.correct,
    required this.total,
  });
}
