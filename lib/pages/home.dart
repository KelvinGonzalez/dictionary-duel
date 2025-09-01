import 'package:dictionary_duel/models/dictionary_duel.dart';
import 'package:dictionary_duel/pages/game.dart';
import 'package:dictionary_duel/pages/rooms.dart';
import 'package:dictionary_duel/pages/tutorial.dart';
import 'package:dictionary_duel/utils/shared_preferences.dart';
import 'package:dictionary_duel/utils/window.dart';
import 'package:fire_game_infra/fire_game_infra.dart';
import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: getWindowWidth(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Welcome to Dictionary Duel!",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8.0),
              const Text(
                "Compete against other players to figure out what the missing word is",
                style:
                    TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
              ),
              const SizedBox(height: 16.0),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                      onPressed: () async {
                        if (await promptAgreeToTerms(context)) {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const TutorialPage()));
                        }
                      },
                      child: const Text("How to Play")),
                  TextButton(
                      onPressed: () async {
                        if (await promptAgreeToTerms(context)) {
                          if (await GameManager.instance
                              .createRoom(DictionaryDuel())) {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => GamePage(
                                        host: GameManager.instance.player)));
                          }
                        }
                      },
                      child: const Text("Start Match")),
                  TextButton(
                      onPressed: () async {
                        if (await promptAgreeToTerms(context)) {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const RoomsPage()));
                        }
                      },
                      child: const Text("Join Match")),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
