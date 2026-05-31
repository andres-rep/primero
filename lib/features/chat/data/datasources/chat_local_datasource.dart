import 'dart:async';

import 'package:hive/hive.dart';

import '../../../../core/error/exceptions.dart';
import '../models/chat_message_model.dart';

/// Abstract interface for the chat local datasource.
///
/// Defines operations for persisting and retrieving chat messages
/// from the encrypted Hive box with a circular buffer of max 500
/// messages per polla.
abstract class ChatLocalDataSource {
  /// Maximum number of messages stored per polla.
  static const int maxMessagesPerPolla = 500;

  /// Saves a message to the local store, enforcing the circular buffer.
  ///
  /// If the polla already has [maxMessagesPerPolla] messages, the oldest
  /// message is deleted before the new one is stored.
  ///
  /// Throws [StorageException] if the operation fails.
  Future<ChatMessageModel> saveMessage(ChatMessageModel message);

  /// Retrieves messages for a given polla, ordered chronologically.
  ///
  /// Returns up to [limit] messages (default 500).
  /// Throws [StorageException] if the operation fails.
  Future<List<ChatMessageModel>> getMessages(String pollaId, {int limit = 500});

  /// Returns a stream that emits the current list of messages for a polla
  /// whenever the local store changes.
  Stream<List<ChatMessageModel>> watchMessages(String pollaId);
}

/// Implementation of [ChatLocalDataSource] using an encrypted Hive box.
///
/// Implements a circular buffer that keeps at most 500 messages per polla.
/// When the limit is reached, the oldest message is deleted before adding
/// a new one.
class ChatLocalDataSourceImpl implements ChatLocalDataSource {
  final Box<ChatMessageModel> chatBox;

  final _messageController =
      StreamController<List<ChatMessageModel>>.broadcast();

  ChatLocalDataSourceImpl({required this.chatBox});

  @override
  Future<ChatMessageModel> saveMessage(ChatMessageModel message) async {
    try {
      // Get current messages for this polla sorted by sentAt
      final pollaMessages = _getPollaMessages(message.pollaId);

      // Enforce circular buffer: delete oldest if at capacity
      if (pollaMessages.length >= ChatLocalDataSource.maxMessagesPerPolla) {
        // Sort by sentAt to find the oldest
        pollaMessages.sort((a, b) => a.sentAt.compareTo(b.sentAt));
        final oldest = pollaMessages.first;
        await chatBox.delete(oldest.key);
      }

      // Save the new message
      await chatBox.put(message.id, message);

      // Notify listeners
      _emitMessages(message.pollaId);

      return message;
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al guardar el mensaje de chat: ${e.toString()}',
      );
    }
  }

  @override
  Future<List<ChatMessageModel>> getMessages(
    String pollaId, {
    int limit = 500,
  }) async {
    try {
      final messages = _getPollaMessages(pollaId);
      // Sort chronologically (oldest first)
      messages.sort((a, b) => a.sentAt.compareTo(b.sentAt));

      if (messages.length <= limit) {
        return messages;
      }
      // Return the most recent `limit` messages
      return messages.sublist(messages.length - limit);
    } catch (e) {
      if (e is StorageException) rethrow;
      throw StorageException(
        'Error al obtener los mensajes de chat: ${e.toString()}',
      );
    }
  }

  @override
  Stream<List<ChatMessageModel>> watchMessages(String pollaId) {
    // Emit current state immediately, then listen for changes
    Future.microtask(() => _emitMessages(pollaId));
    return _messageController.stream;
  }

  /// Retrieves all messages for a polla from the box.
  List<ChatMessageModel> _getPollaMessages(String pollaId) {
    return chatBox.values.where((m) => m.pollaId == pollaId).toList();
  }

  /// Emits the current list of messages for a polla to the stream.
  void _emitMessages(String pollaId) {
    if (_messageController.isClosed) return;
    final messages = _getPollaMessages(pollaId);
    messages.sort((a, b) => a.sentAt.compareTo(b.sentAt));
    _messageController.add(messages);
  }

  /// Disposes the stream controller. Call when the datasource is no longer needed.
  void dispose() {
    _messageController.close();
  }
}
