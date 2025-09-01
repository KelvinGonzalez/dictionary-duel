import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dictionary_duel/models/dictionary_duel.dart';
import 'package:dictionary_duel/utils/dictionary.dart';
import 'package:dictionary_duel/utils/window.dart';
import 'package:fire_game_infra/fire_game_infra.dart';
import 'package:flutter/material.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const timerDuration = 15;

  final controller = TextEditingController();
  Timer? timer;
  String? _nextWord;
  String? _nextSentence;

  @override
  void initState() {
    super.initState();
    final gameManager = GameManager.instance;
    gameManager.setOnGameStart<DictionaryDuelState>((_) async {
      final wordSentence = await getRandomWordWithMatch();
      gameManager.sendGameEvent({
        "type": setWordEvent,
        "word": wordSentence.$1,
        "sentence": wordSentence.$2
      });
    });
    gameManager.setOnGameEvent<DictionaryDuelState>((event, state) async {
      switch (event["type"]) {
        case setWordEvent:
          _nextWord = null;
          _nextSentence = null;
          break;
        case guessWordEvent:
          if (state.currentGuesses.length == 1) {
            timer = Timer.periodic(const Duration(seconds: 1), (_) {
              if (state.currentGuesses.values.first.$2
                      .toDate()
                      .add(const Duration(seconds: timerDuration))
                      .compareTo(DateTime.now()) <=
                  0) {
                gameManager.sendGameEvent({"type": timerExpiredEvent});
                stopTimer();
              }
              setState(() {});
            });
          } else if (state.currentGuesses.length >= 2) {
            await getNextWord();
            stopTimer();
          }
          break;
        case timerExpiredEvent:
          await getNextWord();
          break;
      }
    });
    gameManager.setOnGameStop((log) {
      if (log != null) {
        final guesses = Map<String, String>.from(log["guesses"]);
        final yourGuess = guesses[gameManager.player.id.toString()];
        final oppGuess = (guesses..remove(gameManager.player.id.toString()))
            .entries
            .firstOrNull
            ?.value;
        showDialog(
            context: context,
            builder: (context) => AlertDialog(
                  title: Text(
                      log["winner"] == gameManager.player.id
                          ? "You Won!"
                          : "You Lost...",
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("The word was ${capitalize(log["word"]!)}",
                          style: const TextStyle(fontSize: 18)),
                      Text("You guessed: \"$yourGuess\"",
                          style: const TextStyle(fontStyle: FontStyle.italic)),
                      Text("Opp guessed: \"$oppGuess\"",
                          style: const TextStyle(fontStyle: FontStyle.italic))
                    ],
                  ),
                ));
      }
      stopTimer();
    });
  }

  Future<void> getNextWord() async {
    final wordSentence = await getRandomWordWithMatch();
    _nextWord = wordSentence.$1;
    _nextSentence = wordSentence.$2;
    setState(() {});
  }

  void stopTimer() {
    timer?.cancel();
    timer = null;
  }

  @override
  void dispose() {
    super.dispose();
    stopTimer();
  }

  Widget buildGuessState(
      BuildContext context,
      RoomDataGameState<DictionaryDuelState> roomData,
      GameManager gameManager) {
    final gameState = roomData.gameState;
    if (gameState.currentWord == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final guess = gameState.currentGuesses[gameManager.player];
    final firstGuess = gameState.currentGuesses.entries.firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (firstGuess != null && guess == null)
          Text(
            "The other player has guessed\nYou have ${max(timerDuration - (Timestamp.now().seconds - firstGuess.value.$2.seconds), 0)} seconds remaining",
            textAlign: TextAlign.center,
          ),
        if (guess != null)
          Text(
            "Your guess was ${capitalize(guess.$1)}",
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        if (firstGuess != null && guess != null)
          Text(
            "The other player has ${max(timerDuration - (Timestamp.now().seconds - firstGuess.value.$2.seconds), 0)} seconds remaining",
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 8.0),
        Text(capitalize(removeWordFromSentence(
            gameState.currentWord!, gameState.currentSentence!))),
        const SizedBox(height: 8.0),
        if (guess == null)
          TextField(
            controller: controller,
            onSubmitted: (value) async {
              final guess = value.toLowerCase().trim();
              gameManager.sendGameEvent({
                "type": guessWordEvent,
                "guess": guess,
                "timestamp": FieldValue.serverTimestamp(),
                "similarity": scaleSimilarity(await getGuessAnswerSimilarity(
                        guess, gameState.currentWord!)) *
                    100,
              });
              controller.clear();
              setState(() {});
            },
            decoration: const InputDecoration(hintText: "Submit your guess..."),
          ),
      ],
    );
  }

  Widget reviewCard(BuildContext context,
      RoomDataGameState<DictionaryDuelState> roomData, Player player) {
    final gameManager = GameManager.instance;
    final gameState = roomData.gameState;
    final guess = gameState.currentGuesses[player];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${player == gameManager.player ? "Your" : "Opp's"} Stats",
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const Divider(),
          Text(guess != null
              ? "Guessed: ${capitalize(guess.$1)}"
              : "Did not submit a guess..."),
          Text("Similarity: ${(guess?.$3 ?? 0).toStringAsFixed(1)}%"),
          Text(
              "Total Health: ${gameState.health[player]?.toStringAsFixed(1)}/${DictionaryDuel.maxHealth}"),
          Text(
              "Took ${gameState.currentResults[player]?.toStringAsFixed(1)} damage"),
        ],
      ),
    );
  }

  Widget buildReviewState(
      BuildContext context,
      RoomDataGameState<DictionaryDuelState> roomData,
      GameManager gameManager) {
    if (roomData.players.length < 2) return const SizedBox.shrink();
    final wordIsReady =
        gameManager.player == roomData.host && _nextWord != null;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text("The word was ${capitalize(roomData.gameState.currentWord ?? "")}",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          )),
      Text(
        "Damage Multiplier: x${DictionaryDuel.getMultiplier(roomData.gameState).toStringAsFixed(1)}",
        style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
      ),
      const Divider(),
      reviewCard(context, roomData, gameManager.player),
      reviewCard(context, roomData,
          DictionaryDuel.getOther(gameManager.player, roomData.players)),
      if (wordIsReady) const Divider(),
      if (wordIsReady)
        TextButton(
            onPressed: () {
              gameManager.sendGameEvent({
                "type": setWordEvent,
                "word": _nextWord!,
                "sentence": _nextSentence!
              });
            },
            child: const Text("Next Word")),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvoked: (_) => GameManager.instance.leaveRoom(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text("In-Game"),
        ),
        body: Center(
          child: SizedBox(
            width: getWindowWidth(context),
            child: GameBuilder<DictionaryDuelState>(
                notStartedBuilder: (context, roomData, gameManager) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(roomData.hasRequiredPlayers
                      ? "Player requirement met..."
                      : "Waiting for players..."),
                  Text(
                      "${roomData.players.length}/${roomData.game.requiredPlayers}"),
                  if (roomData.hasRequiredPlayers &&
                      roomData.host == gameManager.player)
                    TextButton(
                        onPressed: () async {
                          await gameManager.startGame();
                        },
                        child: const Text("Start Game")),
                  if (!roomData.hasRequiredPlayers)
                    Text("ID: ${roomData.host.id}"),
                ],
              );
            }, gameStartedBuilder: (context, roomData, gameManager) {
              switch (roomData.gameState.state) {
                case 0:
                  return buildGuessState(context, roomData, gameManager);
                case 1:
                  return buildReviewState(context, roomData, gameManager);
                default:
                  return const Placeholder();
              }
            }),
          ),
        ),
      ),
    );
  }
}
