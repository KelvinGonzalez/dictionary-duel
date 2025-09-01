import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:collection/collection.dart';
import 'package:lemmatizerx/lemmatizerx.dart';
import 'package:text_analysis/text_analysis.dart';

Future<List<String>> getSentencesFromWord(String word) async {
  final url =
      Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word');

  try {
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List<dynamic> jsonResponse = jsonDecode(response.body);

      final List<String> examples = [];
      for (final entry in jsonResponse) {
        final List<dynamic>? meanings = entry['meanings'];
        if (meanings != null) {
          for (final meaning in meanings) {
            final List<dynamic>? definitions = meaning['definitions'];
            if (definitions != null) {
              for (final definition in definitions) {
                final String? example = definition['example'];
                if (example != null && example.isNotEmpty) {
                  examples.add(example);
                }
              }
            }
          }
        }
      }
      return examples;
    } else {
      return [];
    }
  } catch (e) {
    print('An error occurred: $e');
    return [];
  }
}

Future<List<String>> getSynonymsFromWord(String word) async {
  final url =
      Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word');

  try {
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List<dynamic> jsonResponse = jsonDecode(response.body);

      final Set<String> examples = {word};
      for (final entry in jsonResponse) {
        final List<dynamic>? meanings = entry['meanings'];
        if (meanings != null) {
          for (final meaning in meanings) {
            final synonyms = List<String>.from(meaning['synonyms'] ?? []);
            examples.addAll(synonyms);
          }
        }
      }
      return examples.toList();
    } else {
      return [];
    }
  } catch (e) {
    print('An error occurred: $e');
    return [];
  }
}

Future<String?> getSentenceFromWord(String word) async {
  final sentences = await getSentencesFromWord(word);
  return sentences.firstOrNull;
}

double getWordEditSimilarity(String a, String b) =>
    TermSimilarity.editSimilarities(a, [b]).first.similarity;

String getMostSimilarWordInSentence(String word, String sentence) {
  final wordsInSentence = sentence
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll(RegExp(r'[.,?!:;"()]'), '').toLowerCase());
  final similarities = wordsInSentence.map((w) {
    return (w, getWordEditSimilarity(word, w));
  }).toList();
  final maxSimilarity = maxBy(similarities, (e) => e.$2)?.$1 ?? "";
  return maxSimilarity;
}

String removeWordFromSentence(String word, String sentence) {
  final emptyWord = List.filled(word.length, "_").join("");
  return sentence
      .replaceAll(word, emptyWord)
      .replaceAll(capitalize(word), emptyWord);
}

Future<String> getRandomWord([Random? random]) async {
  random ??= Random();
  final words = (await rootBundle.loadString("assets/common_words.txt"))
      .split("\n")
      .where((e) => e.trim().length >= 4)
      .toList();
  return words[random.nextInt(words.length)].trim();
}

Future<String> getRandomWordOnline() async {
  final url = Uri.parse('https://random-word-api.herokuapp.com/word');
  final response = await http.get(url);

  if (response.statusCode == 200) {
    final List<dynamic> jsonResponse = jsonDecode(response.body);
    return jsonResponse[0];
  } else {
    throw Exception(response.body);
  }
}

Future<(String, String)> getRandomWordWithMatch([Random? random]) async {
  String word;
  String? sentence;
  do {
    word = await getRandomWord(random);
    sentence = await getSentenceFromWord(word);
  } while (sentence == null);
  return (getMostSimilarWordInSentence(word, sentence), sentence);
}

String capitalize(String word) {
  if (word.length <= 1) return word.toUpperCase();
  return "${word[0].toUpperCase()}${word.substring(1, word.length)}";
}

Set<String> getLemmasForWord(String word) {
  final lemmatizer = Lemmatizer();
  return lemmatizer.lemmas(word).expand((e) => e.lemmas).toSet()..add(word);
}

Future<double> getGuessAnswerSimilarity(String guess, String answer) async {
  final synonyms = await getSynonymsFromWord(answer);
  final lemmas = synonyms.expand((e) => getLemmasForWord(e));
  return lemmas.map((e) => getWordEditSimilarity(guess, e)).max;
}

double scaleSimilarity(double cosineSimilarity) {
  const minVal = 0.50;
  const maxVal = 0.90;
  return pow(min(max((cosineSimilarity - minVal) / (maxVal - minVal), 0), 1), 2)
      .toDouble();
}
