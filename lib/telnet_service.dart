import 'dart:io';
import 'dart:async';

/// Telnet service for connecting to routers and executing reboot commands
class TelnetService {
  Socket? _socket;
  late final StreamController<String> _responseController;
  late final Stream<String> _responseStream;
  final StringBuffer _buffer = StringBuffer();
  
  /// Connection timeout duration
  static const Duration _connectionTimeout = Duration(seconds: 10);
  static const Duration _operationTimeout = Duration(seconds: 30);
  
  TelnetService() {
    _responseController = StreamController<String>.broadcast();
    _responseStream = _responseController.stream;
  }
  
  /// Connect to router via Telnet
  Future<void> connect(String host, int port, {Function(String)? onDebugLog}) async {
    try {
      onDebugLog?.call('Attempting to connect to $host:$port');
      _socket = await Socket.connect(host, port, timeout: _connectionTimeout);
      onDebugLog?.call('Connected successfully to $host:$port');
      
      // Listen for incoming data
      _socket!.listen(
        (data) {
          final response = String.fromCharCodes(data);
          onDebugLog?.call('Server response: ${response.trim()}');
          _handleIncomingData(data);
        },
        onError: (error) {
          onDebugLog?.call('Connection error: $error');
          _responseController.addError('Connection error: $error');
        },
        onDone: () {
          onDebugLog?.call('Connection closed by server');
          _responseController.close();
        },
      );
      
    } on SocketException catch (e) {
      onDebugLog?.call('Socket exception: ${e.message}');
      throw Exception('Failed to connect to $host:$port - ${e.message}');
    } on TimeoutException {
      onDebugLog?.call('Connection timeout to $host:$port');
      throw Exception('Connection timeout to $host:$port');
    }
  }
  
  /// Handle incoming data from Telnet socket
  void _handleIncomingData(List<int> data) {
    final response = String.fromCharCodes(data);
    _buffer.write(response);
    
    // Add complete lines to response stream
    final lines = response.split('\n');
    for (int i = 0; i < lines.length - 1; i++) {
      if (lines[i].isNotEmpty) {
        _responseController.add(lines[i]);
      }
    }
    
    // Also add partial response for debugging
    if (response.isNotEmpty) {
      _responseController.add(response);
    }
  }
  
  /// Send command to Telnet server
  Future<void> sendCommand(String command, {Function(String)? onDebugLog}) async {
    if (_socket == null) {
      throw Exception('Not connected to server');
    }
    
    try {
      onDebugLog?.call('Sending command: $command');
      _socket!.write('$command\r\n');
      await _socket!.flush();
      onDebugLog?.call('Command sent successfully');
    } catch (e) {
      onDebugLog?.call('Failed to send command: $e');
      throw Exception('Failed to send command: $e');
    }
  }
  
  /// Wait for specific prompt in the response stream
  Future<String> waitForPrompt(List<String> expectedPrompts, {Duration? timeout}) async {
    final effectiveTimeout = timeout ?? _operationTimeout;
    final completer = Completer<String>();
    String lastResponse = '';
    
    StreamSubscription? subscription;
    Timer? timeoutTimer;
    
    subscription = _responseController.stream.listen(
      (response) {
        lastResponse = response;
        
        // Check if any expected prompt is in the response (case-insensitive)
        for (final prompt in expectedPrompts) {
          if (response.toLowerCase().contains(prompt.toLowerCase())) {
            timeoutTimer?.cancel();
            subscription?.cancel();
            completer.complete(response);
            return;
          }
        }
      },
      onError: (error) {
        timeoutTimer?.cancel();
        subscription?.cancel();
        completer.completeError(error);
      },
    );
    
    timeoutTimer = Timer(effectiveTimeout, () {
      subscription?.cancel();
      completer.completeError(TimeoutException('Timeout waiting for prompt: $expectedPrompts', effectiveTimeout));
    });
    
    return completer.future;
  }
  
  /// Complete router reboot process
  Future<String> rebootRouter({
    required String host,
    required int port,
    required String username,
    required String password,
    required String rebootCommand,
    Function(String)? onStatusUpdate,
    Function(String)? onDebugLog,
  }) async {
    try {
      onStatusUpdate?.call('Connecting to $host:$port...');
      await connect(host, port, onDebugLog: onDebugLog);
      
      // Give the connection a moment to establish
      await Future.delayed(Duration(milliseconds: 1000));
      
      // Wait for login/username prompt - be more flexible
      onStatusUpdate?.call('Waiting for login prompt...');
      try {
        await waitForPrompt(['login:', 'username:', 'Login:', 'User:', '>', '#', r'$'], timeout: Duration(seconds: 15));
      } catch (e) {
        // If no prompt, try sending username anyway
        onStatusUpdate?.call('No login prompt detected, trying username...');
      }
      
      // Send username
      onStatusUpdate?.call('Sending username...');
      await sendCommand(username, onDebugLog: onDebugLog);
      
      // Wait for password prompt
      onStatusUpdate?.call('Waiting for password prompt...');
      try {
        await waitForPrompt(['password:', 'Password:'], timeout: Duration(seconds: 10));
      } catch (e) {
        onStatusUpdate?.call('No password prompt detected, continuing...');
      }
      
      // Send password
      onStatusUpdate?.call('Sending password...');
      await sendCommand(password, onDebugLog: onDebugLog);
      
      // Wait for command prompt or successful login
      onStatusUpdate?.call('Checking authentication...');
      try {
        await waitForPrompt(['#', r'$', '>', 'welcome', 'successful', 'login'], timeout: Duration(seconds: 15));
      } catch (e) {
        onStatusUpdate?.call('No command prompt detected, sending reboot command...');
      }
      
      // Send reboot command
      onStatusUpdate?.call('Sending reboot command: $rebootCommand');
      await sendCommand(rebootCommand, onDebugLog: onDebugLog);
      
      // Wait for confirmation or connection close
      onStatusUpdate?.call('Waiting for reboot confirmation...');
      try {
        await waitForPrompt(['reboot', 'restart', 'shutdown', 'confirm', 'ok'], timeout: Duration(seconds: 10));
      } on TimeoutException {
        // Timeout is OK - router might have closed connection during reboot
        onStatusUpdate?.call('Connection closed (expected during reboot)');
      }
      
      onStatusUpdate?.call('Reboot command sent successfully');
      return 'Router reboot initiated successfully';
      
    } catch (e) {
      onStatusUpdate?.call('Error: $e');
      rethrow;
    } finally {
      await disconnect();
    }
  }
  
  /// Close Telnet connection
  Future<void> disconnect() async {
    try {
      _socket?.close();
      _socket = null;
    } catch (e) {
      // Ignore disconnect errors
    }
    
    try {
      await _responseController.close();
    } catch (e) {
      // Ignore stream close errors
    }
  }
  
  /// Check if currently connected
  bool get isConnected => _socket != null;
}
