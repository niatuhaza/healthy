import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Model untuk chat message
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

// State untuk chat
class HealthChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final String? error;

  HealthChatState({
    this.messages = const [],
    this.isLoading = false,
    this.error,
  });

  HealthChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    String? error,
  }) {
    return HealthChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

// Provider untuk Gemini Model
final geminiModelProvider = Provider<GenerativeModel>((ref) {
  final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  return GenerativeModel(
    model: 'gemini-pro',
    apiKey: apiKey,
  );
});

// Notifier untuk mengelola chat
class HealthChatNotifier extends StateNotifier<HealthChatState> {
  final GenerativeModel model;

  HealthChatNotifier(this.model) : super(HealthChatState()) {
    _sendWelcomeMessage();
  }

  void _sendWelcomeMessage() {
    final welcomeMessage = ChatMessage(
      text: "👋 Halo! Saya RiverHealth AI, asisten kesehatan virtual Anda.\n\n"
          "Saya dapat membantu Anda dengan:\n"
          "✓ Informasi tentang gejala penyakit\n"
          "✓ Tips kesehatan umum\n"
          "✓ Saran pola hidup sehat\n"
          "✓ Informasi nutrisi\n\n"
          "⚠️ Catatan: Saya bukan pengganti dokter profesional.\n\n"
          "Ada yang bisa saya bantu?",
      isUser: false,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(messages: [welcomeMessage]);
  }

  Future<void> sendMessage(String userMessage) async {
    if (userMessage.trim().isEmpty) return;

    final userChatMessage = ChatMessage(
      text: userMessage,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userChatMessage],
      isLoading: true,
      error: null,
    );

    try {
      final prompt = """
Kamu adalah RiverHealth AI, asisten kesehatan virtual yang ramah.
Berikan jawaban dalam bahasa Indonesia yang mudah dipahami.

Pertanyaan: $userMessage

Jawaban:
""";

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      final aiMessage = ChatMessage(
        text: response.text ?? 'Maaf, saya tidak dapat memberikan respons.',
        isUser: false,
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        messages: [...state.messages, aiMessage],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Terjadi kesalahan: ${e.toString()}',
      );
    }
  }

  void clearChat() {
    state = HealthChatState();
    _sendWelcomeMessage();
  }
}

final healthChatProvider =
    StateNotifierProvider<HealthChatNotifier, HealthChatState>((ref) {
  final model = ref.watch(geminiModelProvider);
  return HealthChatNotifier(model);
});