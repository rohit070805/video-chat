import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/auth_service.dart';
import '../services/call_service.dart';
import 'call_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final roomController = TextEditingController();
  final callService = CallService();
  final auth = AuthService();
  final uuid = const Uuid();

  @override
  Widget build(BuildContext context) {
    final userId = auth.currentUser()!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Video Call App")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text("Your UID:\n$userId"),
            const SizedBox(height: 25),

            TextField(
              controller: roomController,
              decoration: const InputDecoration(labelText: "Enter Room ID"),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () async {
                final roomId = uuid.v4();
                await callService.createRoom(
                  roomId: roomId,
                  callerId: userId,
                  receiverId: "",
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CallScreen(roomId: roomId, isCaller: true),
                  ),
                );
              },
              child: const Text("Create Call"),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CallScreen(
                      roomId: roomController.text.trim(),
                      isCaller: false,
                    ),
                  ),
                );
              },
              child: const Text("Join Call"),
            )
          ],
        ),
      ),
    );
  }
}
