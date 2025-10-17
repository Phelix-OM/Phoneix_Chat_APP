import 'package:firebase_auth/firebase_auth.dart';
import 'package:first_app/auth.dart';
import 'package:flutter/material.dart';

class Home extends StatelessWidget {
  Home({super.key});

  final User? user = Auth().currentUser;

  Future<void> signout() async {
    await Auth().signOut();
  }

  Widget _title() {
    return const Text('Hello how are you?');
  }

  Widget _userid() {
    return Text(user?.email ?? 'user email');
  }

  Widget _signoutbutton() {
    return ElevatedButton(
      onPressed: signout,
      child: const Text('Sign out'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome Home'),    
      ),
      body:Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _title(),
            const SizedBox(height: 16),
            _userid(),
            const SizedBox(height: 16),
            _signoutbutton(),
          ],
        ),
      ),
    );
  }
}
