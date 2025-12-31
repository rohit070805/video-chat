import 'package:cloud_firestore/cloud_firestore.dart';

class CallService {
  final calls = FirebaseFirestore.instance.collection("calls");

  Future<void> createRoom({
    required String roomId,
    required String callerId,
    required String receiverId,
  }) async {
    await calls.doc(roomId).set({
      "roomId": roomId,
      "callerId": callerId,
      "receiverId": receiverId,
      "offer": null,
      "answer": null,
      "createdAt": FieldValue.serverTimestamp(),
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> listenRoom(String roomId) {
    return calls.doc(roomId).snapshots();
  }

  Future<void> setOffer(String roomId, Map<String, dynamic> offer) async {
    await calls.doc(roomId).update({"offer": offer});
  }

  Future<void> setAnswer(String roomId, Map<String, dynamic> answer) async {
    await calls.doc(roomId).update({"answer": answer});
  }

  Future<void> addCandidate(
      String roomId,
      Map<String, dynamic> candidate,
      bool isCaller,
      ) async {
    await calls
        .doc(roomId)
        .collection(isCaller ? "callerCandidates" : "receiverCandidates")
        .add(candidate);
  }
}
