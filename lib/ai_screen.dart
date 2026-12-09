import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:hotel_reservation_app/ai_service.dart';

import 'with_backoff.dart';

enum AiStatus { empty, loading, success, error }

class AiScreen extends StatefulWidget {
  const AiScreen({super.key, required this.service});

  final AiService service;

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _questionController = TextEditingController();

  AiStatus _status = AiStatus.empty;

  String _answer = '';
  String _error = '';
  String _lastPrompt = '';

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  // Ask Gemini or retry the previous question
  Future<void> _ask({bool retry = false}) async {
    final prompt = retry ? _lastPrompt : _questionController.text.trim();

    if (prompt.isEmpty) return;

    _lastPrompt = prompt;

    setState(() {
      _status = AiStatus.loading;
      _answer = '';
      _error = '';
    });

    try {
      final result = await withBackoff(() => widget.service.ask(prompt));

      if (!mounted) return;

      setState(() {
        _answer = result;
        _status = AiStatus.success;
      });
    } on AiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong. Please try again.');
    }
  }

  // Handle errors
  void _fail(String message) {
    if (!mounted) return;

    setState(() {
      _error = message;
      _status = AiStatus.error;
    });
  }

  // Gemini icon and label
  Widget _geminiIcon() {
    return Column(
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: const Color(0xFFE5EFE6),
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Icon(
            Icons.auto_awesome,
            size: 48,
            color: Color(0xFF527A5B),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Gemini AI',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF365B3E),
          ),
        ),
      ],
    );
  }

  // Display different UI based on the current state
  Widget _body() {
    switch (_status) {
      case AiStatus.empty:
        return const Text(
          'Your answer will appear here.',
          style: TextStyle(color: Colors.grey),
        );

      case AiStatus.loading:
        return const Column(
          children: [
            CircularProgressIndicator(color: Color(0xFF7C9A83)),
            SizedBox(height: 12),
            Text('Gemini is thinking...'),
          ],
        );

      case AiStatus.success:
        return MarkdownBody(
          data: _answer,
          styleSheet: MarkdownStyleSheet(
            p: const TextStyle(fontSize: 14, height: 1.5),
            listBullet: const TextStyle(fontSize: 14),
          ),
        );

      case AiStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Something went wrong',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_error),
          ],
        );
    }
  }

  // Answer card
  Widget _resultCard() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey(_status),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE1EAE2)),
        ),
        child: _body(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ask AI'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Question input
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE1EAE2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Your Question',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),

                  TextField(
                    controller: _questionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Ask Gemini something...',
                      alignLabelWithHint: true,
                    ),
                    onChanged: (_) {
                      if (_status != AiStatus.empty) {
                        setState(() {
                          _status = AiStatus.empty;
                          _answer = '';
                          _error = '';
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _status == AiStatus.loading
                          ? null
                          : () => _ask(),
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Ask'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Gemini visual
            Center(child: _geminiIcon()),

            const SizedBox(height: 24),

            // Response heading
            Text(
              'Gemini Response',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // Response card
            _resultCard(),

            // It matches the height of the Ask button.
            if (_status == AiStatus.error) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.center,
                child: SizedBox(
                  height: 48,
                  width: 220,
                  child: OutlinedButton.icon(
                    onPressed: () => _ask(retry: true),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
