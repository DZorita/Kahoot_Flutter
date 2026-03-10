import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class QuestionCreatorScreen extends StatefulWidget {
  const QuestionCreatorScreen({super.key});

  @override
  State<QuestionCreatorScreen> createState() => _QuestionCreatorScreenState();
}

class _QuestionCreatorScreenState extends State<QuestionCreatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _answerAController = TextEditingController();
  final _answerBController = TextEditingController();
  final _answerCController = TextEditingController();
  final _answerDController = TextEditingController();
  String _correctAnswer = 'A';
  bool _isLoading = false;

  Future<void> _saveQuestion() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('questions').add({
        'question': _questionController.text,
        'answers': [
          _answerAController.text,
          _answerBController.text,
          _answerCController.text,
          _answerDController.text,
        ],
        'correctAnswer': _correctAnswer,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Question Saved!')));
      _questionController.clear();
      _answerAController.clear();
      _answerBController.clear();
      _answerCController.clear();
      _answerDController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Question')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _questionController,
                decoration: const InputDecoration(
                  labelText: 'Question Text',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
                validator: (v) => v!.isEmpty ? 'Enter a question' : null,
              ),
              const SizedBox(height: 20),
              _buildAnswerField(
                'Answer A (Red)',
                _answerAController,
                Colors.red,
              ),
              _buildAnswerField(
                'Answer B (Blue)',
                _answerBController,
                Colors.blue,
              ),
              _buildAnswerField(
                'Answer C (Yellow)',
                _answerCController,
                Colors.amber,
              ),
              _buildAnswerField(
                'Answer D (Green)',
                _answerDController,
                Colors.green,
              ),
              const SizedBox(height: 20),
              const Text(
                'Correct Answer:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['A', 'B', 'C', 'D'].map((option) {
                  return Row(
                    children: [
                      Radio<String>(
                        value: option,
                        groupValue: _correctAnswer,
                        onChanged: (v) => setState(() => _correctAnswer = v!),
                      ),
                      Text(option),
                    ],
                  );
                }).toList(),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveQuestion,
                  icon: const Icon(Icons.save),
                  label: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Save Question'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: const Color(0xFF46178F),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerField(
    String label,
    TextEditingController controller,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(Icons.circle, color: color),
          border: const OutlineInputBorder(),
        ),
        validator: (v) => v!.isEmpty ? 'Enter an answer' : null,
      ),
    );
  }
}
