import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/chat_message.dart';

/// Abstract interface for chat repository operations.
///
/// Defines the contract for watching, sending, and retrieving chat messages
/// within a polla's messaging channel. Messages are distributed via WebSocket
/// and persisted locally with a circular buffer of max 500 messages per polla.
abstract class ChatRepository {
  /// Watches messages for a specific polla in real-time.
  ///
  /// Returns a stream that emits the current list of messages whenever
  /// a new message is received or the local store changes.
  /// Messages are ordered chronologically (oldest first).
  Stream<List<ChatMessage>> watchMessages(String pollaId);

  /// Sends a text message to the specified polla's chat channel.
  ///
  /// The [content] must be between 1 and 500 characters.
  /// Returns a [ValidationFailure] if content is empty or exceeds 500 chars.
  /// Returns a [NetworkFailure] if the WebSocket is not connected.
  Future<Either<Failure, void>> sendMessage(String pollaId, String content);

  /// Retrieves stored messages for a specific polla.
  ///
  /// Returns up to [limit] messages (default 500, which is the max buffer size).
  /// Messages are ordered chronologically (oldest first).
  Future<Either<Failure, List<ChatMessage>>> getMessages(
    String pollaId, {
    int limit = 500,
  });
}
