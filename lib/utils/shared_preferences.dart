import 'package:dictionary_duel/utils/window.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<bool> promptAgreeToTerms(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool("agreedTerms") ?? false) return true;
  final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
            title: const Text(
              'Public Database Notice',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: getWindowWidth(context),
              child: const SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Text(
                      'This application uses a public, shared database. By continuing, you acknowledge and agree that any data you create, submit, or interact with is visible to all other users.',
                      style: TextStyle(fontSize: 16),
                    ),
                    SizedBox(height: 16),
                    Text(
                      '⚠️ Do not enter any private, personal, or sensitive information.',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Your use of this application constitutes your acceptance of these terms and your understanding that all data is public and accessible.',
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: const Text('I Decline'),
                onPressed: () {
                  Navigator.of(context).pop(false);
                },
              ),
              TextButton(
                child: const Text('I Accept'),
                onPressed: () {
                  Navigator.of(context).pop(true);
                },
              ),
            ],
          ));
  if (answer == null) return false;
  await prefs.setBool("agreedTerms", answer);
  return answer;
}
