import 'dart:async';
import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/websocket_manager.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_local_datasource.dart';
import '../models/chat_message_model.dart';

/// Implementation of [ChatRepository] using WebSocket for distribution
/// and Hive for local persistence.
///
/// Messages are sent via WebSocket to the relay server for distribution
/// to other participants, and simultaneously persisted locally in the
/// encrypted Hive box with a circular buffer of max 500 messages per polla.
class ChatRepositoryImpl implements ChatRepository {
  final ChatLocalDataSource localDataSource;
  final WebSocketManager webSocketManager;
  final Uuid uuid;

  /// The current user's ID, used to identify outgoing messages.
  final String currentUserId;

  /// The current user's display name.
  final String currentUserName;

  StreamSubscription<dynamic>? _wsSubscription;

  ChatRepositoryImpl({
    required this.localDataSource,
    required this.webSocketManager,
    required this.uuid,
    required this.currentUserId,
    required this.currentUserName,
  }) {
    _listenToWebSocket();
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String pollaId) {
    return localDataSource.watchMessages(pollaId).map(
          (models) => models.map((m) => m.toEntity()).toList(),
        );
  }

  @override
  Future<Either<Failure, void>> sendMessage(
    String pollaId,
    String content,
  ) async {
    // Validate message content
    if (content.isEmpty || content.length > 500) {
      return const Left(ValidationFailure(
        'El mensaje debe tener entre 1 y 500 caracteres',
      ));
    }

    try {
      final message = ChatMessageModel(
        id: uuid.v4(),
        pollaId: pollaId,
        senderId: currentUserId,
        senderName: currentUserName,
        content: content,
        sentAt: DateTime.now(),
      );

      // Persist locally first
      await localDataSource.saveMessage(message);

      // Distribute via WebSocket if connected
      if (webSocketManager.isConnected) {
        final payload = jsonEncode({
          'type': 'chat_message',
          'data': {
            'id': message.id,
            'pollaId': message.pollaId,
            'senderId': message.senderId,
            'senderName': message.senderName,
            'content': message.content,
            'sentAt': message.sentAt.toIso8601String(),
          },
        });
        webSocketManager.send(payload);
      }

      return const Right(null);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(StorageFailure('Error al enviar el mensaje: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, List<ChatMessage>>> getMessages(
    String pollaId, {
    int limit = 500,
  }) async {
    try {
      final models = await localDataSource.getMessages(pollaId, limit: limit);
      final messages = models.map((m) => m.toEntity()).toList();
      return Right(messages);
    } on StorageException catch (e) {
      return Left(StorageFailure(e.message));
    } catch (e) {
      return Left(
        StorageFailure('Error al obtener los mensajes: ${e.toString()}'),
      );
    }
  }

  /// Listens to incoming WebSocket messages and persists chat messages locally.
  void _listenToWebSocket() {
    _wsSubscription = webSocketManager.messages.listen((rawMessage) {
      _handleIncomingMessage(rawMessage);
    });
  }

  /// Handles an incoming WebSocket message by parsing and persisting it.
  Future<void> _handleIncomingMessage(dynamic rawMessage) async {
    try {
      final decoded = jsonDecode(rawMessage as String) as Map<String, dynamic>;
      if (decoded['type'] != 'chat_message') return;

      final data = decoded['data'] as Map<String, dynamic>;
      final senderId = data['senderId'] as String;

      // Skip messages from self (already persisted locally)
      if (senderId == currentUserId) return;

      final message = ChatMessageModel(
        id: data['id'] as String,
        pollaId: data['pollaId'] as String,
        senderId: senderId,
        senderName: data['senderName'] as String,
        content: data['content'] as String,
        sentAt: DateTime.parse(data['sentAt'] as String),
      );

      await localDataSource.saveMessage(message);
    } catch (_) {
      // Silently ignore malformed messages
    }
  }

  /// Disposes resources. Call when the repository is no longer needed.
  void dispose() {
    _wsSubscription?.cancel();
  }
}
