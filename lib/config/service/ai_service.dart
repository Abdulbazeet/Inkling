import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AiService {
  static const _model = 'gemini-3.5-flash-lite'; // check the exact ID in the AI Logic supported-models list

  // ChatSession startChat({required String title, required String author}) {
  //   final model = FirebaseAI.googleAI().generativeModel(
  //     model: _model,
  //     systemInstruction: Content.system(
  //       'You discuss books and authors. The user is reading "$title" by $author. '
  //       'If you are not sure of a fact, say so instead of guessing.',
  //     ),
  //   );
  //   return model.startChat();
  // }

  Future<String> quizJson(String chapterText) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: _model,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.array(
          items: Schema.object(
            properties: {
              'question': Schema.string(),
              'options': Schema.array(items: Schema.string()),
              'correctIndex': Schema.integer(),
              'explanation': Schema.string(),
            },
          ),
        ),
      ),
    );
    final res = await model.generateContent([
      Content.text(
        'Write 8 multiple-choice questions with 4 options each, using ONLY '
        'the text below.\n\n$chapterText',
      ),
    ]);
    return res.text ?? '[]';
  }

  Future<String> ask({
    required String title,
    required String author,
    required String question,
    required String excerpt,
    required bool spoilerSafe,
    required String part,
    List<({bool user, String text})> history = const [],
  }) async {
    final rule = spoilerSafe
        ? 'The user has only read up to $part. The excerpt contains only what '
              'they have read. Never reveal or hint at anything that happens '
              'later, even if you know the book. If a question needs later '
              'events, say it is beyond where they have read. '
        : 'You may discuss the whole book. ';

    final model = FirebaseAI.googleAI().generativeModel(
      model: _model,
      systemInstruction: Content.system(
        'You are a reading companion for "$title" by $author. Answer from the '
        'book excerpt you are given. $rule'
        'You may add general knowledge (word meanings, history, the author), '
        'but start those parts with "Outside the book:". '
        'If you are not sure, say so.',
      ),
    );

    final res = await model.generateContent([
      for (final m in history)
        m.user ? Content.text(m.text) : Content.model([TextPart(m.text)]),
      Content.text('Book excerpt:\n$excerpt\n\nQuestion: $question'),
    ]);
    return res.text ?? 'Sorry, I could not answer that.';
  }
}

final aiServiceProvider = Provider((ref) => AiService());
