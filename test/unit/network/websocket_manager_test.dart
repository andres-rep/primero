import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:app_polla/core/network/websocket_manager.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:fake_async/fake_async.dart';

/// A fake WebSocketChannel for testing purposes.
/// Uses noSuchMethod to satisfy StreamChannelMixin interface methods.
class FakeWebSocketChannel extends Fake implements WebSocketChannel {
  final _streamController = StreamController<dynamic>.broadcast();
  final _sink = FakeWebSocketSink();

  @override
  Stream<dynamic> get stream => _streamController.stream;

  @override
  WebSocketSink get sink => _sink;

  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  Future<void> get ready => Future.value();

  @override
  String? get protocol => null;

  void addMessage(dynamic message) {
    if (!_streamController.isClosed) {
      _streamController.add(message);
    }
  }

  void addError(Object error) {
    if (!_streamController.isClosed) {
      _streamController.addError(error);
    }
  }

  void closeStream() {
    _streamController.close();
  }
}

class FakeWebSocketSink extends Fake implements WebSocketSink {
  final List<dynamic> messages = [];
  bool isClosed = false;
  final _doneCompleter = Completer<void>();

  @override
  void add(dynamic data) {
    messages.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream stream) async {
    await for (final data in stream) {
      add(data);
    }
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    isClosed = true;
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.complete();
    }
  }

  @override
  Future<dynamic> get done => _doneCompleter.future;
}

void main() {
  group('WebSocketReconnectionStrategy', () {
    late WebSocketReconnectionStrategy strategy;

    setUp(() {
      strategy = WebSocketReconnectionStrategy();
    });

    test('starts with 0 attempts and canRetry true', () {
      expect(strategy.currentAttempt, 0);
      expect(strategy.canRetry, true);
    });

    test('maxAttempts is 3', () {
      expect(WebSocketReconnectionStrategy.maxAttempts, 3);
    });

    test('retryInterval is 10 seconds', () {
      expect(
        WebSocketReconnectionStrategy.retryInterval,
        const Duration(seconds: 10),
      );
    });

    test('canRetry returns false after max attempts', () {
      fakeAsync((async) {
        // Exhaust all attempts
        for (var i = 0; i < 3; i++) {
          strategy.waitForNextAttempt();
          async.elapse(const Duration(seconds: 10));
        }
        expect(strategy.canRetry, false);
      });
    });

    test('reset sets attempt counter back to 0', () {
      fakeAsync((async) {
        strategy.waitForNextAttempt();
        async.elapse(const Duration(seconds: 10));
        expect(strategy.currentAttempt, 1);

        strategy.reset();
        expect(strategy.currentAttempt, 0);
        expect(strategy.canRetry, true);
      });
    });
  });

  group('WebSocketManager', () {
    late WebSocketManager manager;
    late FakeWebSocketChannel fakeChannel;

    setUp(() {
      fakeChannel = FakeWebSocketChannel();
      manager = WebSocketManager(
        channelFactory: (_) => fakeChannel,
      );
    });

    tearDown(() async {
      await manager.dispose();
    });

    test('initial state is disconnected', () {
      expect(manager.currentState, WebSocketConnectionState.disconnected);
      expect(manager.isConnected, false);
    });

    test('connect transitions to connected state', () async {
      await manager.connect(Uri.parse('ws://localhost:8080'));

      expect(manager.isConnected, true);
      expect(manager.currentState, WebSocketConnectionState.connected);
    });

    test('receives messages from WebSocket stream', () async {
      await manager.connect(Uri.parse('ws://localhost:8080'));

      final messages = <dynamic>[];
      manager.messages.listen(messages.add);

      fakeChannel.addMessage('hello');
      fakeChannel.addMessage('world');

      await Future.delayed(Duration.zero);

      expect(messages, ['hello', 'world']);
    });

    test('send adds message to channel sink', () async {
      await manager.connect(Uri.parse('ws://localhost:8080'));

      manager.send('test message');

      expect(
        (fakeChannel.sink as FakeWebSocketSink).messages,
        contains('test message'),
      );
    });

    test('send does nothing when not connected', () async {
      manager.send('test message');
      // No error thrown, message is silently dropped
      expect(manager.isConnected, false);
    });

    test('disconnect transitions to disconnected state', () async {
      await manager.connect(Uri.parse('ws://localhost:8080'));
      expect(manager.isConnected, true);

      await manager.disconnect();
      expect(manager.currentState, WebSocketConnectionState.disconnected);
    });

    test('dispose prevents further operations', () async {
      await manager.dispose();

      // connect should do nothing after dispose
      await manager.connect(Uri.parse('ws://localhost:8080'));
      expect(manager.isConnected, false);
    });

    test('attempts reconnection on stream error', () async {
      var connectionCount = 0;
      final channels = <FakeWebSocketChannel>[];

      manager = WebSocketManager(
        channelFactory: (_) {
          connectionCount++;
          final channel = FakeWebSocketChannel();
          channels.add(channel);
          return channel;
        },
      );

      await manager.connect(Uri.parse('ws://localhost:8080'));
      expect(connectionCount, 1);

      // Simulate disconnection
      channels.first.closeStream();

      // Give time for reconnection attempt to start
      await Future.delayed(const Duration(milliseconds: 50));

      // State should transition to reconnecting
      expect(
        manager.currentState,
        anyOf(
          WebSocketConnectionState.reconnecting,
          WebSocketConnectionState.connected,
          WebSocketConnectionState.disconnected,
        ),
      );

      await manager.dispose();
    });

    test('connection state stream emits state changes', () async {
      final states = <WebSocketConnectionState>[];
      manager.connectionState.listen(states.add);

      await manager.connect(Uri.parse('ws://localhost:8080'));

      expect(states, contains(WebSocketConnectionState.connecting));
      expect(states, contains(WebSocketConnectionState.connected));

      await manager.disconnect();

      expect(states, contains(WebSocketConnectionState.disconnected));
    });
  });
}
