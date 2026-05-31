import 'package:hive/hive.dart';

import '../../domain/entities/chat_message.dart';

/// Hive model for persisting [ChatMessage] entities.
///
/// Uses a MANUAL type adapter with typeId: 5.
/// Stored in the 'chat_messages' encrypted box with a circular buffer
/// of max 500 messages per polla.
class ChatMessageModel extends HiveObject {
  String id;
  String pollaId;
  String senderId;
  String senderName;
  String content;
  DateTime sentAt;

  ChatMessageModel({
    required this.id,
    required this.pollaId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.sentAt,
  });

  /// Converts this model to a domain [ChatMessage] entity.
  ChatMessage toEntity() => ChatMessage(
        id: id,
        pollaId: pollaId,
        senderId: senderId,
        senderName: senderName,
        content: content,
        sentAt: sentAt,
      );

  /// Creates a [ChatMessageModel] from a domain [ChatMessage] entity.
  factory ChatMessageModel.fromEntity(ChatMessage message) => ChatMessageModel(
        id: message.id,
        pollaId: message.pollaId,
        senderId: message.senderId,
        senderName: message.senderName,
        content: message.content,
        sentAt: message.sentAt,
      );
}

/// Manual Hive TypeAdapter for [ChatMessageModel].
///
/// TypeId: 5 (as defined in the design document).
class ChatMessageModelAdapter extends TypeAdapter<ChatMessageModel> {
  @override
  final int typeId = 5;

  @override
  ChatMessageModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return ChatMessageModel(
      id: fields[0] as String,
      pollaId: fields[1] as String,
      senderId: fields[2] as String,
      senderName: fields[3] as String,
      content: fields[4] as String,
      sentAt: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ChatMessageModel obj) {
    writer
      ..writeByte(6) // number of fields
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.pollaId)
      ..writeByte(2)
      ..write(obj.senderId)
      ..writeByte(3)
      ..write(obj.senderName)
      ..writeByte(4)
      ..write(obj.content)
      ..writeByte(5)
      ..write(obj.sentAt);
  }
}
