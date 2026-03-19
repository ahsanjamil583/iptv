// import 'dart:async';
// import 'dart:convert';
// import 'dart:io';
// import 'dart:typed_data';

// import 'cast_channel/cast_channel.pb.dart';

// class CastSocketMessage {
//   final String namespace;
//   final Map<String, dynamic> payload;

//   const CastSocketMessage(this.namespace, this.payload);
// }

// class CastSocket {
//   Stream<CastSocketMessage> get stream => _controller.stream;

//   final SecureSocket _socket;
//   int _requestId = 0;
//   final _controller = StreamController<CastSocketMessage>.broadcast();
//   final List<int> _readBuffer = <int>[];
//   Future<void> _pendingWrite = Future<void>.value();
//   bool _isClosed = false;

//   CastSocket._(this._socket);

//   static Future<CastSocket> connect(String host, int port, [Duration? timeout]) async {
//     timeout ??= Duration(seconds: 10);

//     final _socket = await SecureSocket.connect(
//       host,
//       port,
//       onBadCertificate: (X509Certificate certificate) => true, // chromecast use self-signed certificate
//       timeout: timeout,
//     );

//     final socket = CastSocket._(_socket);
//     socket._startListening();

//     return socket;
//   }

//   void _startListening() {
//     _socket.listen((event) {
//       if (_controller.isClosed) {
//         return;
//       }

//       _readBuffer.addAll(event);
//       _drainReadBuffer();
//     }, onError: (error) {
//       _controller.addError(error);
//     }, onDone: () {
//       _controller.close();
//     }, cancelOnError: false);
//   }

//   void _drainReadBuffer() {
//     while (_readBuffer.length >= 4) {
//       final messageLength = (_readBuffer[0] << 24) |
//           (_readBuffer[1] << 16) |
//           (_readBuffer[2] << 8) |
//           _readBuffer[3];

//       if (_readBuffer.length < 4 + messageLength) {
//         return;
//       }

//       final payloadBytes = _readBuffer.sublist(4, 4 + messageLength);
//       _readBuffer.removeRange(0, 4 + messageLength);

//       try {
//         final message = CastMessage.fromBuffer(payloadBytes);
//         final payload = jsonDecode(message.payloadUtf8) as Map<String, dynamic>;
//         _controller.add(CastSocketMessage(message.namespace, payload));
//       } catch (error) {
//         _controller.addError(error);
//       }
//     }
//   }

//   Future<dynamic> close() {
//     _isClosed = true;
//     return _pendingWrite.then((_) => _socket.close());
//   }

//   void sendMessage(String namespace, String sourceId, String destinationId, Map<String, dynamic> payload) {
//     if (_isClosed) {
//       return;
//     }

//     if (payload['requestId'] == null) {
//       payload['requestId'] = _requestId;
//       _requestId += 1;
//     }

//     CastMessage castMessage = CastMessage();
//     castMessage.protocolVersion = CastMessage_ProtocolVersion.CASTV2_1_0;
//     castMessage.sourceId = sourceId;
//     castMessage.destinationId = destinationId;
//     castMessage.namespace = namespace;
//     castMessage.payloadType = CastMessage_PayloadType.STRING;
//     castMessage.payloadUtf8 = jsonEncode(payload);

//     final bytes = castMessage.writeToBuffer();
//     final header = Uint8List.fromList(
//       _writeUInt32BE(List<int>.filled(4, 0), bytes.lengthInBytes),
//     );
//     final data = Uint8List(header.length + bytes.lengthInBytes)
//       ..setRange(0, header.length, header)
//       ..setRange(header.length, header.length + bytes.lengthInBytes, bytes);

//     _pendingWrite = _pendingWrite.then((_) async {
//       if (_isClosed) {
//         return;
//       }
//       _socket.add(data);
//       await _socket.flush();
//     }).catchError((error, stackTrace) {
//       if (!_controller.isClosed) {
//         _controller.addError(error, stackTrace);
//       }
//       throw error;
//     });
//   }

//   Future<dynamic> flush() {
//     return _pendingWrite;
//   }

//   static final Function _writeUInt32BE = (target, value) {
//     target[0] = ((value & 0xffffffff) >> 24);
//     target[1] = ((value & 0xffffffff) >> 16);
//     target[2] = ((value & 0xffffffff) >> 8);
//     target[3] = ((value & 0xffffffff) & 0xff);
//     return target;
//   };
// }


import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'cast_channel/cast_channel.pb.dart';

class CastSocketMessage {
  final String namespace;
  final Map<String, dynamic> payload;

  const CastSocketMessage(this.namespace, this.payload);
}

class CastSocketClosedException implements Exception {
  final String message;

  const CastSocketClosedException(this.message);

  @override
  String toString() => 'CastSocketClosedException: $message';
}

class CastSocketWriteException implements Exception {
  final String message;
  final Object? cause;

  const CastSocketWriteException(this.message, {this.cause});

  @override
  String toString() => 'CastSocketWriteException: $message${cause == null ? '' : ' | cause: $cause'}';
}

class CastSocket {
  Stream<CastSocketMessage> get stream => _controller.stream;

  final SecureSocket _socket;
  final _controller = StreamController<CastSocketMessage>.broadcast();
  final List<int> _readBuffer = <int>[];

  StreamSubscription<Uint8List>? _subscription;

  int _requestId = 1;

  Future<void> _pendingWrite = Future<void>.value();

  bool _isClosed = false;
  bool _isClosing = false;
  Completer<void>? _closeCompleter;

  CastSocket._(this._socket);

  static Future<CastSocket> connect(
    String host,
    int port, [
    Duration? timeout,
  ]) async {
    timeout ??= const Duration(seconds: 10);

    final socket = await SecureSocket.connect(
      host,
      port,
      onBadCertificate: (X509Certificate certificate) => true,
      timeout: timeout,
    );

    final castSocket = CastSocket._(socket);
    castSocket._startListening();
    return castSocket;
  }

  void _startListening() {
    _subscription = _socket.listen(
      (Uint8List event) {
        if (_controller.isClosed || _isClosed) {
          return;
        }

        _readBuffer.addAll(event);
        _drainReadBuffer();
      },
      onError: (Object error, StackTrace stackTrace) {
        _addErrorSafely(error, stackTrace);
        unawaited(close());
      },
      onDone: () {
        unawaited(close());
      },
      cancelOnError: true,
    );
  }

  void _drainReadBuffer() {
    while (_readBuffer.length >= 4) {
      final int messageLength = (_readBuffer[0] << 24) |
          (_readBuffer[1] << 16) |
          (_readBuffer[2] << 8) |
          _readBuffer[3];

      if (messageLength < 0) {
        _addErrorSafely(
          StateError('Invalid Cast frame length: $messageLength'),
          StackTrace.current,
        );
        unawaited(close());
        return;
      }

      if (_readBuffer.length < 4 + messageLength) {
        return;
      }

      final payloadBytes = _readBuffer.sublist(4, 4 + messageLength);
      _readBuffer.removeRange(0, 4 + messageLength);

      try {
        final CastMessage message = CastMessage.fromBuffer(payloadBytes);
        final dynamic decoded = jsonDecode(message.payloadUtf8);

        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Cast payload is not a JSON object');
        }

        if (!_controller.isClosed) {
          _controller.add(CastSocketMessage(message.namespace, decoded));
        }
      } catch (error, stackTrace) {
        _addErrorSafely(error, stackTrace);
      }
    }
  }

  Future<void> sendMessage(
    String namespace,
    String sourceId,
    String destinationId,
    Map<String, dynamic> payload,
  ) async {
    if (_isClosed || _isClosing) {
      throw const CastSocketClosedException(
        'Cannot send Cast message: socket is closed',
      );
    }

    final Map<String, dynamic> payloadToSend = Map<String, dynamic>.from(payload);

    payloadToSend.putIfAbsent('requestId', () => _nextRequestId());

    final CastMessage castMessage = CastMessage()
      ..protocolVersion = CastMessage_ProtocolVersion.CASTV2_1_0
      ..sourceId = sourceId
      ..destinationId = destinationId
      ..namespace = namespace
      ..payloadType = CastMessage_PayloadType.STRING
      ..payloadUtf8 = jsonEncode(payloadToSend);

    final Uint8List messageBytes = Uint8List.fromList(castMessage.writeToBuffer());
    final Uint8List header = Uint8List(4);
    _writeUInt32BE(header, messageBytes.lengthInBytes);

    final Uint8List packet = Uint8List(header.length + messageBytes.lengthInBytes)
      ..setRange(0, header.length, header)
      ..setRange(header.length, header.length + messageBytes.lengthInBytes, messageBytes);

    final Future<void> writeOperation = _pendingWrite.then((_) async {
      if (_isClosed || _isClosing) {
        throw const CastSocketClosedException(
          'Cannot send Cast message: socket is closing',
        );
      }

      try {
        _socket.add(packet);
        await _socket.flush();
      } catch (error, stackTrace) {
        _addErrorSafely(
          CastSocketWriteException(
            'Failed to write Cast message to socket',
            cause: error,
          ),
          stackTrace,
        );
        unawaited(close());
        throw CastSocketWriteException(
          'Failed to write Cast message to socket',
          cause: error,
        );
      }
    });

    _pendingWrite = writeOperation.catchError((_) {
      // Important:
      // do not keep _pendingWrite permanently failed, or later writes will never run.
    });

    return writeOperation;
  }

  Future<void> flush() async {
    await _pendingWrite;
  }

  Future<void> close() async {
    if (_isClosed) {
      return;
    }

    if (_isClosing) {
      return _closeCompleter?.future ?? Future<void>.value();
    }

    _isClosing = true;
    _closeCompleter = Completer<void>();

    try {
      try {
        await _pendingWrite.catchError((_) {});
      } catch (_) {}

      try {
        await _subscription?.cancel();
      } catch (_) {}

      try {
        await _socket.flush().catchError((_) {});
      } catch (_) {}

      try {
        await _socket.close();
      } catch (_) {}

      try {
        _socket.destroy();
      } catch (_) {}

      _readBuffer.clear();
    } finally {
      _subscription = null;
      _isClosed = true;
      _isClosing = false;

      if (!_controller.isClosed) {
        await _controller.close();
      }

      if (!(_closeCompleter?.isCompleted ?? true)) {
        _closeCompleter?.complete();
      }
    }

    return _closeCompleter!.future;
  }

  int _nextRequestId() {
    final int id = _requestId;
    if (_requestId >= 0x7fffffff) {
      _requestId = 1;
    } else {
      _requestId += 1;
    }
    return id;
  }

  void _addErrorSafely(Object error, StackTrace stackTrace) {
    if (!_controller.isClosed) {
      _controller.addError(error, stackTrace);
    }
  }

  static void _writeUInt32BE(Uint8List target, int value) {
    target[0] = (value >> 24) & 0xff;
    target[1] = (value >> 16) & 0xff;
    target[2] = (value >> 8) & 0xff;
    target[3] = value & 0xff;
  }
}
