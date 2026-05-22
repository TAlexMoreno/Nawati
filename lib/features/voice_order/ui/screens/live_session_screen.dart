import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/features/voice_order/ui/state/live_session_controller.dart';

class LiveSessionScreen extends ConsumerWidget {
  const LiveSessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(liveSessionProvider);
    final controller = ref.watch(liveSessionProvider.notifier);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Nawati Live Session")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sessionState.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  "Error: ${sessionState.error}",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),

            Text("Live Session Active", style: theme.textTheme.headlineMedium),
            SizedBox(height: 16),

            Expanded(
              child: Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.onPrimary,
                    width: 2,
                  ),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    sessionState.accumulatedTranscript.isEmpty
                        ? "No transcript available"
                        : sessionState.accumulatedTranscript,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (sessionState.isListening) {
            controller.stopSession();
          } else {
            controller.startSession();
          }
        },
        child: Icon(sessionState.isListening ? Icons.stop : Icons.mic),
      ),
    );
  }
}
