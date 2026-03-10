import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'game_screen.dart';

class WaitingScreen extends StatelessWidget {
  final String gameId;
  final String playerName;

  const WaitingScreen({
    super.key,
    required this.gameId,
    required this.playerName,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('games')
          .doc(gameId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            backgroundColor: Color(0xFF46178F),
            body: Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }

        final gameData = snapshot.data!.data() as Map<String, dynamic>?;
        if (gameData == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF46178F),
            body: Center(
              child: Text(
                'Game Ended',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
          );
        }

        // If game status changes to 'playing', navigate to GameScreen
        if (gameData['status'] == 'playing') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => GameScreen(
                  gameCode: gameId,
                  playerId: FirebaseAuth.instance.currentUser!.uid,
                ),
              ),
            );
          });
        }

        return Scaffold(
          backgroundColor: const Color(0xFF46178F),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "You're in!",
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'See your nickname on screen?',
                  style: TextStyle(fontSize: 18, color: Colors.white70),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    playerName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 60),
                const CircularProgressIndicator(color: Colors.white),
              ],
            ),
          ),
        );
      },
    );
  }
}
