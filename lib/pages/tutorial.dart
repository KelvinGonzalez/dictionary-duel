import 'package:dictionary_duel/utils/dictionary.dart';
import 'package:dictionary_duel/utils/window.dart';
import 'package:flutter/material.dart';

class TutorialPage extends StatefulWidget {
  const TutorialPage({super.key});

  @override
  State<TutorialPage> createState() => _TutorialPageState();
}

class _TutorialPageState extends State<TutorialPage> {
  late Future<(String, String)> wordAndSentence;
  final controller = TextEditingController();
  Future<double?> similarity = Future.value();

  @override
  void initState() {
    super.initState();
    wordAndSentence = getRandomWordWithMatch();
  }

  Future<double> getEmbeddingsAndSimilarity(
      String word, String correctWord) async {
    return scaleSimilarity(await getGuessAnswerSimilarity(word, correctWord)) *
        100;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("How to Play"),
      ),
      body: Center(
        child: FutureBuilder(
            future: wordAndSentence,
            builder: (context, snapshot) {
              if (snapshot.data == null) {
                return const CircularProgressIndicator();
              }
              final word = snapshot.data!.$1;
              final sentence = snapshot.data!.$2;
              return SizedBox(
                width: getWindowWidth(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FutureBuilder(
                        future: similarity,
                        builder: (context, snapshot) {
                          if (snapshot.data == null) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            "The word was ${capitalize(word)}",
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold),
                          );
                        }),
                    const SizedBox(height: 8.0),
                    Text(capitalize(removeWordFromSentence(word, sentence))),
                    const SizedBox(height: 8.0),
                    FutureBuilder(
                        future: similarity,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const SizedBox(
                                height: 16.0,
                                width: 16.0,
                                child: CircularProgressIndicator());
                          }
                          if (snapshot.data == null) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            "Similarity: ${snapshot.data!.toStringAsFixed(1)}%",
                            style: const TextStyle(
                                fontStyle: FontStyle.italic,
                                color: Colors.grey),
                          );
                        }),
                    const SizedBox(height: 8.0),
                    TextField(
                      controller: controller,
                      onSubmitted: (value) {
                        similarity =
                            getEmbeddingsAndSimilarity(value.trim(), word);
                        controller.clear();
                        setState(() {});
                      },
                      decoration: const InputDecoration(
                          hintText: "Submit your guess..."),
                    ),
                  ],
                ),
              );
            }),
      ),
    );
  }
}
