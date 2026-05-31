import 'package:equatable/equatable.dart';

/// Represents a chat message within a polla's messaging channel.
///
/// Messages are limited to 1-500 characters and are stored locally
/// with a circular buffer of max 500 messages per polla.
class ChatMessage extends Equatable {
  final String id;
  final String pollaId;
  final String senderId;
  final String senderName;

  /// Message content, must be between 1 and 500 characters.
  final String content;
  final DateTime sentAt;

  const ChatMessage({
    required this.id,
    required this.pollaId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.sentAt,
  });

  @override
  List<Object?> get props => [
        id,
        pollaId,
        senderId,
        senderName,
        content,
        sentAt,
      ];
}
