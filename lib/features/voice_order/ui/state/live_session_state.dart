class LiveSessionState {
  final bool isListening;
  final String transcript;
  final String accumulatedTranscript;
  final String? error;

  const LiveSessionState({
    this.isListening = false,
    this.transcript = '',
    this.accumulatedTranscript = '',
    this.error,
  });

  LiveSessionState copyWith({
    bool? isListening,
    String? transcript,
    String? accumulatedTranscript,
    String? error,
  }) {
    return LiveSessionState(
      isListening: isListening ?? this.isListening,
      transcript: transcript ?? this.transcript,
      accumulatedTranscript:
          accumulatedTranscript ?? this.accumulatedTranscript,
      error: error ?? this.error,
    );
  }
}
