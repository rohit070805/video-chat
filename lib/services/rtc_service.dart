import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'call_service.dart';
import 'auth_service.dart';

class RtcService {
  final _callService = CallService();
  final _auth = AuthService();

  RTCPeerConnection? peer;
  MediaStream? cameraStream;
  MediaStream? screenStream;

  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();

  Future<void> init() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();

    cameraStream = await navigator.mediaDevices.getUserMedia({
      "audio": true,
      "video": true,
    });

    localRenderer.srcObject = cameraStream;

    peer = await createPeerConnection({
      "iceServers": [
        {"urls": "stun:stun.l.google.com:19302"}
      ]
    });

    peer!.onTrack = (event) {
      remoteRenderer.srcObject = event.streams.first;
    };

    cameraStream!.getTracks().forEach((t) {
      peer!.addTrack(t, cameraStream!);
    });
  }

  Future<void> call(String roomId) async {
    final offer = await peer!.createOffer();
    await peer!.setLocalDescription(offer);

    await _callService.setOffer(roomId, offer.toMap());

    peer!.onIceCandidate = (candidate) async {
      await _callService.addCandidate(roomId, candidate.toMap(), true);
    };
  }

  Future<void> answer(String roomId, Map offer) async {
    await peer!.setRemoteDescription(RTCSessionDescription(
      offer["sdp"],
      offer["type"],
    ));

    final answer = await peer!.createAnswer();
    await peer!.setLocalDescription(answer);

    await _callService.setAnswer(roomId, answer.toMap());

    peer!.onIceCandidate = (candidate) async {
      await _callService.addCandidate(roomId, candidate.toMap(), false);
    };
  }

  Future<void> startScreenShare() async {
    screenStream = await navigator.mediaDevices.getDisplayMedia({
      "video": true,
      "audio": false,
    });

    final senders = await peer!.getSenders();

    final sender =
    senders.firstWhere((s) => s.track?.kind == "video");

    await sender.replaceTrack(screenStream!.getVideoTracks().first);

    localRenderer.srcObject = screenStream;
  }

  Future<void> stopScreenShare() async {
    final cameraTrack = cameraStream!.getVideoTracks().first;

    final senders = await peer!.getSenders();

    final sender =
    senders.firstWhere((s) => s.track?.kind == "video");

    await sender.replaceTrack(cameraTrack);

    localRenderer.srcObject = cameraStream;
  }


  Future<void> dispose() async {
    await localRenderer.dispose();
    await remoteRenderer.dispose();
    cameraStream?.dispose();
    screenStream?.dispose();
    peer?.close();
  }
}
