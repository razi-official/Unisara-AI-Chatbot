import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final bool isUser;
  final String message;
  final DateTime date;

  Message({
    required this.isUser,
    required this.message,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'isUser': isUser,
      'message': message,
      'date': Timestamp.fromDate(date),
    };
  }

  factory Message.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];
    DateTime parsedDate;

    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return Message(
      isUser: map['isUser'] == true,
      message: map['message']?.toString() ?? '',
      date: parsedDate,
    );
  }
}

class ChatMessage {
  final String sender;
  final String recipient;
  final DateTime timestamp;
  final String messageContent;

  ChatMessage({
    required this.sender,
    required this.recipient,
    required this.timestamp,
    required this.messageContent,
  });
}
