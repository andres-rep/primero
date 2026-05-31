import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Strategy for WebSocket reconnection attempts.
///
/// Implements max 3 attempts with 10-second intervals between retries.
class WebSocketReconnectionStrategy {
  static const int maxAttempts = 3;
  static const Duration retryInterval = Duration(seconds: 10);

  int _currentAttempt = 0;

  /// Whether more reconnection attempts are available.
  bool get canRetry => _currentAttempt < maxAttempts;

  /// Current attempt number (0-based).
  int get currentAttempt => _currentAttempt;

  /// Increments the attempt counter and waits the retry interval.
  ///
  /// Returns `true` if the attempt was within limits, `false` if exhausted.
  Future<bool> waitForNextAttempt() async {
    if (!canRetry) return false;
    _currentAttempt++;
    await Future.delayed(retryInterval);
    return true;
  }

  /// Resets the attempt counter (e.g., after a successful connection).
  void reset() {
    _currentAttempt = 0;
  }
}

/// Connection state for the WebSocket.
enum WebSocketConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Manages a WebSocket connection with automatic reconnection and message
/// distribution via streams.
///
/// Used for chat message relay and live score updates within a polla.
/// The WebSocket server acts as a pure relay (no server-side persistence).
class WebSocketManager {
  WebSocketManager({
    WebSocketReconnectionStrategy? reconnectionStrategy,
    WebSocketChannel Function(Uri uri)? channelFactory,
  })  : _reconnectionStrategy =
            reconnectionStrategy ?? WebSocketReconnectionStrategy(),
        _channelFactory = channelFactory ?? _defaultChannelFactory;

  final WebSocketReconnectionStrategy _reconnectionStrategy;
  final WebSocketChannel Function(Uri uri) _channelFactory;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;

  final _messageController = StreamController<dynamic>.broadcast();
  final _connectionStateController =
      StreamController<WebSocketConnectionState>.broadcast(sync: true);

  Uri? _currentUri;
  bool _isDisposed = false;
  WebSocketConnectionState _state = WebSocketConnectionState.disconnected;

  /// Stream of incoming messages from the WebSocket.
  Stream<dynamic> get messages => _messageController.stream;

  /// Stream of connection state changes.
  Stream<WebSocketConnectionState> get connectionState =>
      _connectionStateController.stream;

  /// Current connection state.
  WebSocketConnectionState get currentState => _state;

  /// Whether the WebSocket is currently connected.
  bool get isConnected => _state == WebSocketConnectionState.connected;

  /// Connects to the WebSocket server at the given [uri].
  ///
  /// The URI should include polla_id and token as query parameters
  /// for authentication with the relay server.
  Future<void> connect(Uri uri) async {
    if (_isDisposed) return;

    _currentUri = uri;
    _updateState(WebSocketConnectionState.connecting);

    try {
      _channel = _channelFactory(uri);
      _listenToChannel();
      _reconnectionStrategy.reset();
      _updateState(WebSocketConnectionState.connected);
    } catch (e) {
      _updateState(WebSocketConnectionState.disconnected);
      await _attemptReconnection();
    }
  }

  /// Sends a message through the WebSocket connection.
  ///
  /// Does nothing if not connected.
  void send(dynamic message) {
    if (_state != WebSocketConnectionState.connected || _channel == null) {
      return;
    }
    _channel!.sink.add(message);
  }

  /// Disconnects from the WebSocket server and cleans up resources.
  Future<void> disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
    _updateState(WebSocketConnectionState.disconnected);
  }

  /// Disposes all resources. The manager cannot be reused after disposal.
  Future<void> dispose() async {
    _isDisposed = true;
    await disconnect();
    await _messageController.close();
    await _connectionStateController.close();
  }

  void _listenToChannel() {
    _subscription?.cancel();
    _subscription = _channel!.stream.listen(
      (message) {
        if (!_messageController.isClosed) {
          _messageController.add(message);
        }
      },
      onError: (error) {
        _handleDisconnection();
      },
      onDone: () {
        _handleDisconnection();
      },
    );
  }

  void _handleDisconnection() {
    if (_isDisposed) return;
    _updateState(WebSocketConnectionState.disconnected);
    _attemptReconnection();
  }

  Future<void> _attemptReconnection() async {
    if (_isDisposed || _currentUri == null) return;
    if (!_reconnectionStrategy.canRetry) {
      _updateState(WebSocketConnectionState.disconnected);
      return;
    }

    _updateState(WebSocketConnectionState.reconnecting);

    while (_reconnectionStrategy.canRetry && !_isDisposed) {
      final shouldContinue = await _reconnectionStrategy.waitForNextAttempt();
      if (!shouldContinue || _isDisposed) break;

      try {
        await _subscription?.cancel();
        _channel = _channelFactory(_currentUri!);
        _listenToChannel();
        _reconnectionStrategy.reset();
        _updateState(WebSocketConnectionState.connected);
        return;
      } catch (_) {
        // Continue to next attempt
      }
    }

    if (!_isDisposed) {
      _updateState(WebSocketConnectionState.disconnected);
    }
  }

  void _updateState(WebSocketConnectionState newState) {
    if (_state == newState) return;
    _state = newState;
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(newState);
    }
  }

  static WebSocketChannel _defaultChannelFactory(Uri uri) {
    return WebSocketChannel.connect(uri);
  }
}
