import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final String text;
  final bool isMe;
  final String senderId;
  final DateTime? createdAt; // null khi vừa gửi, chưa có server timestamp

  Message({
    required this.text,
    required this.isMe,
    required this.senderId,
    this.createdAt,
  });

  factory Message.fromFirestore(
      Map<String, dynamic> data,
      String currentUid,
      ) {
    final senderId = data["senderId"] as String? ?? "";
    final timestamp = data["createdAt"] as Timestamp?;

    return Message(
      text: data["text"] as String? ?? "",
      isMe: senderId == currentUid,
      senderId: senderId,
      createdAt: timestamp?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      "text": text,
      "senderId": senderId,
      "createdAt": FieldValue.serverTimestamp(),
    };
  }
}