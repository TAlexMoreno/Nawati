class LiveSessionState {
  final bool isListening;
  final String transcript;
  final String? error;

  const LiveSessionState({
    this.isListening = false,
    this.transcript = '',
    this.error,
  });

  LiveSessionState copyWith({
    bool? isListening,
    String? transcript,
    String? error,
  }) {
    return LiveSessionState(
      isListening: isListening ?? this.isListening,
      transcript: transcript ?? this.transcript,
      error: error ?? this.error,
    );
  }
}
