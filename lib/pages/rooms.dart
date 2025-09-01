import 'package:dictionary_duel/models/dictionary_duel.dart';
import 'package:dictionary_duel/pages/game.dart';
import 'package:dictionary_duel/utils/window.dart';
import 'package:fire_game_infra/fire_game_infra.dart';
import 'package:flutter/material.dart';

class RoomsPage extends StatelessWidget {
  const RoomsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final game = DictionaryDuel();
    final gameManager = GameManager.instance;
    const shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8.0)));
    return Scaffold(
      appBar: AppBar(title: const Text("Available Rooms")),
      body: Center(
        child: SizedBox(
          width: getWindowWidth(context),
          child: RoomsBuilder(
              game: game,
              loadingBuilder: (context) =>
                  const Center(child: CircularProgressIndicator()),
              builder: (context, rooms) {
                rooms.forEach((e) {
                  if (e.lastUpdateTimestamp
                          .toDate()
                          .add(const Duration(hours: 1))
                          .compareTo(DateTime.now()) <
                      0) {
                    e.document.reference.delete();
                  }
                });
                final filteredRooms = rooms
                    .where((e) =>
                        !e.gameStarted &&
                        e.playerCount < game.playerLimit &&
                        e.lastUpdateTimestamp
                                .toDate()
                                .add(const Duration(minutes: 15))
                                .compareTo(DateTime.now()) >
                            0)
                    .toList();
                if (filteredRooms.isEmpty) {
                  return const Center(
                      child: Text("No rooms currently available"));
                }
                return ListView.builder(
                    itemCount: filteredRooms.length,
                    itemBuilder: (_, i) {
                      final room = filteredRooms[i];
                      return Card(
                        shape: shape,
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8.0, vertical: 4.0),
                        child: ListTile(
                          shape: shape,
                          title: Center(
                            child: Text(
                              "Player #${room.host.id}'s Room (${room.playerCount}/${game.playerLimit})",
                            ),
                          ),
                          onTap: () async {
                            if (await gameManager.joinRoom(room)) {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) => const GamePage()));
                            }
                          },
                        ),
                      );
                    });
              }),
        ),
      ),
    );
  }
}
