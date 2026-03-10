import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'lobby_screen.dart';
import 'creator/question_creator_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = false;

  Future<void> _createGame() async {
    setState(() => _isLoading = true);

    try {
      final code = (100000 + Random().nextInt(900000)).toString();

      await FirebaseFirestore.instance.collection('games').doc(code).set({
        'code': code,
        'status': 'waiting',
        'createdAt': FieldValue.serverTimestamp(),
        'currentQuestionIndex': 0,
      });

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => LobbyScreen(gameCode: code)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error creating game: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF46178F),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Kahoot!',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 50),

              // TEACHER BUTTON
              _MenuButton(
                title: 'CREATE GAME',
                subtitle: '(Teacher)',
                icon: Icons.school,
                color: Colors.white,
                textColor: const Color(0xFF46178F),
                onTap: _createGame,
                isLoading: _isLoading,
              ),

              const SizedBox(height: 20),

              // CREATOR BUTTON
              _MenuButton(
                title: 'CREATE QUESTIONS',
                subtitle: '(Content)',
                icon: Icons.edit_note,
                color: Colors.amber,
                textColor: Colors.black,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const QuestionCreatorScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;
  final bool isLoading;

  const _MenuButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.textColor,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      height: 80,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 5,
        ),
        child: isLoading
            ? const CircularProgressIndicator()
            : Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Icon(icon, size: 40),
                  const SizedBox(width: 20),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(subtitle, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
