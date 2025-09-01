import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fire_game_infra/fire_game_infra.dart';

const setWordEvent = "setWord";
const guessWordEvent = "guessWord";
const timerExpiredEvent = "timerExpired";

class DictionaryDuelState extends GameState {
  int state = 0; // 0: guessing, 1: reviewing
  int roundCount = -1;
  String? currentWord;
  String? currentSentence;
  Map<Player, (String, Timestamp, double)> currentGuesses = {};
  Map<Player, double> health;
  Map<Player, double> currentResults = {};

  DictionaryDuelState({required this.health});
}

class DictionaryDuel extends Game {
  @override
  String get name => "Dictionary Duel";

  @override
  int get requiredPlayers => 2;

  @override
  int get playerLimit => 2;

  static const maxHealth = 1000.0;

  @override
  GameState getInitialGameState(
      {required List<Player> players,
      required Player host,
      required Random random}) {
    return DictionaryDuelState(health: {for (final p in players) p: maxHealth});
  }

  @override
  CheckResult checkPerformEvent(
      {required Map<String, dynamic> event,
      required Player player,
      required covariant DictionaryDuelState gameState,
      required List<Player> players,
      required Player host}) {
    switch (event["type"]) {
      case setWordEvent:
        if (player == host) return const CheckResultSuccess();
        break;
      case guessWordEvent:
        if (gameState.state == 0 &&
            gameState.currentGuesses[player] == null &&
            event["guess"] != "") {
          return const CheckResultSuccess();
        }
        break;
      case timerExpiredEvent:
        if (gameState.state == 0 &&
            gameState.currentGuesses.length == 1 &&
            gameState.currentGuesses.keys.first == player) {
          return const CheckResultSuccess();
        }
    }
    return const CheckResultFailure();
  }

  static Player getOther(Player player, List<Player> players) {
    return (List.from(players)..remove(player)).first;
  }

  static double getMultiplier(DictionaryDuelState gameState) {
    return 1 + gameState.roundCount / 10;
  }

  void calculateResults(DictionaryDuelState gameState, List<Player> players) {
    final guesses = gameState.currentGuesses.entries.toList();
    final multiplier = getMultiplier(gameState);
    if (guesses.isEmpty) {
      gameState.currentResults = {for (final p in players) p: 0};
    } else if (guesses.length == 1) {
      final guess = guesses.first;
      final other = getOther(guess.key, players);
      gameState.currentResults = {
        guess.key: 0,
        other: guess.value.$3 * multiplier
      };
    } else {
      final guess1 = guesses.first;
      final guess2 = guesses[1];
      final damage = (guess1.value.$3 - guess2.value.$3).abs() * multiplier;
      if (guess1.value.$3 > guess2.value.$3) {
        gameState.currentResults = {guess1.key: 0, guess2.key: damage};
      } else {
        gameState.currentResults = {guess2.key: 0, guess1.key: damage};
      }
    }
    gameState.currentResults
        .forEach((k, v) => gameState.health[k] = gameState.health[k]! - v);
    gameState.state = 1;
  }

  @override
  void processEvent(
      {required GameEvent event,
      required covariant DictionaryDuelState gameState,
      required List<Player> players,
      required Player host,
      required Random random}) {
    switch (event["type"]) {
      case setWordEvent:
        gameState.state = 0;
        gameState.roundCount++;
        gameState.currentWord = event["word"];
        gameState.currentSentence = event["sentence"];
        gameState.currentGuesses = {};
        break;
      case guessWordEvent:
        gameState.currentGuesses[event.author] =
            (event["guess"], event["timestamp"], event["similarity"]);
        if (gameState.currentGuesses.length >= 2) {
          calculateResults(gameState, players);
        }
        break;
      case timerExpiredEvent:
        calculateResults(gameState, players);
        break;
    }
  }

  @override
  Map<String, dynamic>? checkGameEnd(
      {required covariant DictionaryDuelState gameState,
      required List<Player> players,
      required Player host,
      required Random random}) {
    final extras = {
      "word": gameState.currentWord,
      "guesses": gameState.currentGuesses
          .map((k, v) => MapEntry(k.id.toString(), v.$1))
    };
    final health1 = gameState.health[players[0]]!;
    final health2 = gameState.health[players[1]]!;
    if (health1 <= 0) return {"winner": players[1].id}..addAll(extras);
    if (health2 <= 0) return {"winner": players[0].id}..addAll(extras);
    return null;
  }

  @override
  void onPlayerLeave(
      {required Player player,
      required covariant DictionaryDuelState gameState,
      required List<Player> players,
      required List<Player> oldPlayers,
      required Player host,
      required Random random}) {}
}
