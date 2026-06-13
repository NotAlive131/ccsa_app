import 'dart:convert';

import 'package:http/http.dart' as http;

class GeminiServiceException implements Exception {
  final String message;

  const GeminiServiceException(this.message);

  @override
  String toString() => message;
}

class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = 'gemini-2.5-flash';

  final http.Client _client;

  Future<Map<String, dynamic>> generateTestQuestions({
    required String subjectName,
    required String semesterId,
    required String topic,
    required String testType,
    required int questionCount,
    required int marksPerQuestion,
    required String instructions,
  }) async {
    if (_apiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is missing. Start the app with --dart-define=GEMINI_API_KEY=...',
      );
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    final systemPrompt = [
      'You create well-structured university multiple-choice tests.',
      'Return valid JSON only.',
      'Every question must be MCQ with exactly 4 options.',
      'Use zero-based indexing for correctOption, where 0 is option A and 3 is option D.',
      'Output schema:',
      '{',
      '"title": "string",',
      '"instructions": "string",',
      '"questions": [{"question": "string", "options": ["string", "string", "string", "string"], "correctOption": number, "explanation": "string", "marks": number}]',
      '}',
    ].join(' ');

    final userPrompt = [
      'Create a $testType MCQ test for $subjectName.',
      'Semester: $semesterId.',
      topic.isNotEmpty
          ? 'Topic focus: $topic.'
          : 'Use balanced syllabus coverage.',
      instructions.isNotEmpty ? 'Teacher instructions: $instructions.' : '',
      'Generate exactly $questionCount MCQ questions.',
      'Each question should be worth $marksPerQuestion marks.',
      'Each question must have exactly 4 answer options.',
      'Include the correct option index and a short explanation for the answer.',
      'Avoid subjective or descriptive questions.',
    ].join(' ');

    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userPrompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.7,
          'responseMimeType': 'application/json',
          'responseSchema': {
            'type': 'OBJECT',
            'properties': {
              'title': {'type': 'STRING'},
              'instructions': {'type': 'STRING'},
              'questions': {
                'type': 'ARRAY',
                'items': {
                  'type': 'OBJECT',
                  'properties': {
                    'question': {'type': 'STRING'},
                    'options': {
                      'type': 'ARRAY',
                      'items': {'type': 'STRING'},
                    },
                    'correctOption': {'type': 'INTEGER'},
                    'explanation': {'type': 'STRING'},
                    'marks': {'type': 'INTEGER'},
                  },
                  'required': [
                    'question',
                    'options',
                    'correctOption',
                    'explanation',
                    'marks',
                  ],
                },
              },
            },
            'required': ['title', 'instructions', 'questions'],
          },
        },
      }),
    );

    if (response.statusCode != 200) {
      throw GeminiServiceException(
        'Gemini request failed (${response.statusCode}): ${response.body}',
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = payload['candidates'] as List<dynamic>? ?? <dynamic>[];
    final firstCandidate = candidates.isNotEmpty
        ? candidates.first as Map<String, dynamic>
        : <String, dynamic>{};
    final content = firstCandidate['content'] as Map<String, dynamic>? ?? {};
    final parts = content['parts'] as List<dynamic>? ?? <dynamic>[];
    final firstPart = parts.isNotEmpty
        ? parts.first as Map<String, dynamic>
        : <String, dynamic>{};
    final text = firstPart['text']?.toString() ?? '';

    if (text.trim().isEmpty) {
      throw const GeminiServiceException('Gemini returned an empty response.');
    }

    final parsed = jsonDecode(text) as Map<String, dynamic>;
    final questions = (parsed['questions'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where((item) {
          final options = (item['options'] as List<dynamic>? ?? <dynamic>[])
              .map((option) => option.toString().trim())
              .where((option) => option.isNotEmpty)
              .toList();
          final correctOption = (item['correctOption'] as num?)?.toInt() ?? -1;
          return options.length == 4 && correctOption >= 0 && correctOption < 4;
        })
        .toList();

    if (questions.isEmpty) {
      throw const GeminiServiceException('Gemini did not return valid MCQ questions.');
    }

    return {
      'title': parsed['title']?.toString() ?? '$subjectName $testType test',
      'instructions': parsed['instructions']?.toString() ?? instructions,
      'questions': questions.take(questionCount).map((question) {
        final options = (question['options'] as List<dynamic>)
            .map((option) => option.toString().trim())
            .toList();

        return {
          'question': question['question']?.toString() ?? '',
          'options': options,
          'correctOption': (question['correctOption'] as num?)?.toInt() ?? 0,
          'explanation': question['explanation']?.toString() ?? '',
          'marks': (question['marks'] as num?)?.toInt() ?? marksPerQuestion,
        };
      }).toList(),
    };
  }
}
