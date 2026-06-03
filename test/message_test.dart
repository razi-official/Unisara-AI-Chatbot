import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pakai_cuba/models/model/message.dart';

void main() {
  test('serializes and deserializes message data', () {
    final date = DateTime.utc(2026, 6, 4, 12, 30);
    final message = Message(
      isUser: true,
      message: 'Hello',
      date: date,
    );

    final map = message.toMap();

    expect(map['isUser'], isTrue);
    expect(map['message'], 'Hello');
    expect(map['date'], isA<Timestamp>());

    final parsed = Message.fromMap(map);

    expect(parsed.isUser, isTrue);
    expect(parsed.message, 'Hello');
    expect(parsed.date.isAtSameMomentAs(date), isTrue);
  });
}
