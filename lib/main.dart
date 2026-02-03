import 'package:flutter/material.dart';
import 'telnet_service.dart';

void main() {
  runApp(const RouterRebootApp());
}

class RouterRebootApp extends StatelessWidget {
  const RouterRebootApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Router Reboot',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const RouterRebootPage(),
    );
  }
}

class RouterRebootPage extends StatefulWidget {
  const RouterRebootPage({super.key});

  @override
  State<RouterRebootPage> createState() => _RouterRebootPageState();
}

class _RouterRebootPageState extends State<RouterRebootPage> {
  final TelnetService _telnetService = TelnetService();
  
  // Form controllers
  final TextEditingController _ipController = TextEditingController(text: '192.168.1.1');
  final TextEditingController _portController = TextEditingController(text: '23');
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _commandController = TextEditingController(text: 'reboot');
  
  // State variables
  bool _isLoading = false;
  String _statusMessage = 'Ready to reboot router';
  List<String> _statusLog = [];
  
  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _commandController.dispose();
    _telnetService.disconnect();
    super.dispose();
  }
  
  /// Add status message to log
  void _addStatus(String message) {
    setState(() {
      _statusMessage = message;
      _statusLog.add('${DateTime.now().toString().substring(11, 19)}: $message');
      // Keep only last 10 messages
      if (_statusLog.length > 10) {
        _statusLog.removeAt(0);
      }
    });
  }
  
  /// Clear all input fields
  void _clearFields() {
    setState(() {
      _usernameController.clear();
      _passwordController.clear();
    });
  }
  
  /// Handle router reboot
  Future<void> _rebootRouter() async {
    if (_ipController.text.trim().isEmpty ||
        _usernameController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      _addStatus('Please fill in all required fields');
      return;
    }
    
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 23;
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    final command = _commandController.text.trim().isEmpty ? 'reboot' : _commandController.text.trim();
    
    setState(() {
      _isLoading = true;
      _statusLog.clear();
    });
    
    try {
      _addStatus('Starting router reboot process...');
      
      final result = await _telnetService.rebootRouter(
        host: ip,
        port: port,
        username: username,
        password: password,
        rebootCommand: command,
        onStatusUpdate: (status) => _addStatus(status),
        onDebugLog: (debug) => _addStatus('DEBUG: $debug'),
      );
      
      _addStatus('✓ $result');
      _clearFields();
      
      // Show success dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Success'),
            content: Text(result),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      
    } catch (e) {
      _addStatus('✗ Failed: $e');
      
      // Show error dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Failed to reboot router:\n$e'),
                const SizedBox(height: 16),
                const Text('Troubleshooting tips:', style: TextStyle(fontWeight: FontWeight.bold)),
                const Text('• Verify router IP address'),
                const Text('• Check if Telnet is enabled on router'),
                const Text('• Ensure device is on same network'),
                const Text('• Try different port (some use 2323)'),
                const Text('• Check router username/password'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  /// Test Telnet connection only
  Future<void> _testConnection() async {
    if (_ipController.text.trim().isEmpty) {
      _addStatus('Please enter router IP address');
      return;
    }
    
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 23;
    
    setState(() {
      _isLoading = true;
      _statusLog.clear();
    });
    
    try {
      _addStatus('Testing connection to $ip:$port...');
      await _telnetService.connect(ip, port, onDebugLog: (debug) => _addStatus('DEBUG: $debug'));
      _addStatus('✓ Connection successful!');
      _addStatus('Router is responding on port $port');
      
      // Show success dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Connection Test'),
            content: Text('Successfully connected to $ip:$port\n\nThe router is responding to Telnet connections.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      
    } catch (e) {
      _addStatus('✗ Connection failed: $e');
      
      // Show error dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Connection Test Failed'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Failed to connect to $ip:$port\n\n$e'),
                const SizedBox(height: 16),
                const Text('Possible causes:', style: TextStyle(fontWeight: FontWeight.bold)),
                const Text('• Wrong IP address'),
                const Text('• Telnet not enabled on router'),
                const Text('• Wrong port number'),
                const Text('• Network connectivity issue'),
                const Text('• Router firewall blocking connection'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
      await _telnetService.disconnect();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Router Reboot'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Settings Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Connection Settings',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _ipController,
                      decoration: const InputDecoration(
                        labelText: 'Router IP Address',
                        border: OutlineInputBorder(),
                        hintText: '192.168.1.1',
                      ),
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _portController,
                      decoration: const InputDecoration(
                        labelText: 'Telnet Port',
                        border: OutlineInputBorder(),
                        hintText: '23',
                      ),
                      keyboardType: TextInputType.number,
                      enabled: !_isLoading,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Authentication Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Authentication',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        border: OutlineInputBorder(),
                      ),
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        border: OutlineInputBorder(),
                      ),
                      obscureText: true,
                      enabled: !_isLoading,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Command Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reboot Command',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _commandController,
                      decoration: const InputDecoration(
                        labelText: 'Command',
                        border: OutlineInputBorder(),
                        hintText: 'reboot',
                      ),
                      enabled: !_isLoading,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Status Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      style: TextStyle(
                        color: _isLoading ? Colors.orange : Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 150,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: _statusLog.length,
                        itemBuilder: (context, index) {
                          final message = _statusLog[index];
                          final isError = message.contains('✗') || message.contains('Error') || message.contains('Failed');
                          final isSuccess = message.contains('✓');
                          
                          return Text(
                            message,
                            style: TextStyle(
                              fontSize: 12,
                              color: isError ? Colors.red : isSuccess ? Colors.green : Colors.black87,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _testConnection,
                    icon: const Icon(Icons.network_check),
                    label: Text(_isLoading ? 'Testing...' : 'Test Connection'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _rebootRouter,
                    icon: _isLoading 
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.power_settings_new),
                    label: Text(_isLoading ? 'Rebooting...' : 'Reboot Router'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: _isLoading ? Colors.grey : Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _rebootRouter,
        icon: _isLoading 
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.power_settings_new),
        label: Text(_isLoading ? 'Rebooting...' : 'Reboot'),
        backgroundColor: _isLoading ? Colors.grey : Colors.red,
        foregroundColor: Colors.white,
      ),
    );
  }
}
