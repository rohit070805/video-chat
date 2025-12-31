import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../services/call_service.dart';
import '../services/rtc_service.dart';

class CallScreen extends StatefulWidget {
  final String roomId;
  final bool isCaller;

  const CallScreen({
    super.key,
    required this.roomId,
    required this.isCaller,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final rtc = RtcService();
  final callService = CallService();

  StreamSubscription? _roomSub;
  StreamSubscription? _callerCandSub;
  StreamSubscription? _receiverCandSub;

  @override
  void initState() {
    super.initState();
    setup();
  }

  Future<void> setup() async {
    await rtc.init();

    /// 🔁 Listen for offer/answer changes
    _roomSub = FirebaseFirestore.instance
        .collection("calls")
        .doc(widget.roomId)
        .snapshots()
        .listen((doc) async {
      final data = doc.data();
      if (data == null) return;

      final remote = await rtc.peer!.getRemoteDescription();

      // Receiver → receives OFFER
      if (!widget.isCaller && data["offer"] != null && remote == null) {
        await rtc.answer(widget.roomId, data["offer"]);
      }

      // Caller → receives ANSWER
      if (widget.isCaller && data["answer"] != null && remote == null) {
        await rtc.peer!.setRemoteDescription(
          RTCSessionDescription(
            data["answer"]["sdp"],
            data["answer"]["type"],
          ),
        );
      }
    });

    /// 🔁 Listen for ICE candidates

    // Caller listens to receiver candidates
    _receiverCandSub = FirebaseFirestore.instance
        .collection("calls")
        .doc(widget.roomId)
        .collection("receiverCandidates")
        .snapshots()
        .listen((snapshot) async {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;

          final candidate = RTCIceCandidate(
            data["candidate"],
            data["sdpMid"],
            data["sdpMLineIndex"],
          );

          await rtc.peer!.addCandidate(candidate);
        }
      }
    });

    // Receiver listens to caller candidates
    _callerCandSub = FirebaseFirestore.instance
        .collection("calls")
        .doc(widget.roomId)
        .collection("callerCandidates")
        .snapshots()
        .listen((snapshot) async {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;

          final candidate = RTCIceCandidate(
            data["candidate"],
            data["sdpMid"],
            data["sdpMLineIndex"],
          );

          await rtc.peer!.addCandidate(candidate);
        }
      }
    });

    /// Caller creates OFFER
    if (widget.isCaller) {
      await rtc.call(widget.roomId);
    }
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _callerCandSub?.cancel();
    _receiverCandSub?.cancel();

    rtc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Video Call")),

      body: Stack(
        children: [
          /// Remote full screen
          RTCVideoView(
            rtc.remoteRenderer,
            objectFit:
            RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
          ),

          /// Local popup
          Positioned(
            right: 12,
            top: 12,
            width: 130,
            height: 170,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: RTCVideoView(
                rtc.localRenderer,
                mirror: true,
              ),
            ),
          ),
        ],
      ),

      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "share",
            onPressed: () async {
              await rtc.startScreenShare();
              setState(() {});
            },
            child: const Icon(Icons.screen_share),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: "end",
            backgroundColor: Colors.red,
            onPressed: () async {
              Navigator.pop(context);
            },
            child: const Icon(Icons.call_end),
          ),
        ],
      ),
    );
  }
}
