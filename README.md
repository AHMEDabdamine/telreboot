# Router Reboot Flutter App

A complete Flutter mobile app for rebooting routers over Telnet on local networks. This app provides a simple interface to connect to routers via Telnet and execute reboot commands.

## Features

- **Simple UI**: Clean Material Design interface with organized sections
- **Telnet Connection**: Direct connection to routers using `dart:io` Socket
- **Authentication**: Support for username/password login
- **Command Execution**: Configurable reboot command (default: "reboot")
- **Real-time Status**: Live status updates during connection and reboot process
- **Error Handling**: Comprehensive error handling with user-friendly messages
- **Security**: Credentials stored only in memory, cleared after use
- **Timeout Protection**: Connection and operation timeouts to prevent hanging

## Requirements

- Flutter SDK (>=3.10.0)
- Dart SDK (>=3.0.0)
- Android device or emulator
- Router with Telnet access enabled

## Installation

1. **Clone or download the project**

   ```bash
   git clone <repository-url>
   cd router_reboot
   ```

2. **Install dependencies**

   ```bash
   flutter pub get
   ```

3. **Connect Android device or start emulator**

   ```bash
   flutter devices
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

## Usage

### Basic Usage

1. **Router IP Address**: Enter the IP address of your router (default: 192.168.1.1)
2. **Telnet Port**: Enter the Telnet port (default: 23)
3. **Username**: Enter your router's admin username
4. **Password**: Enter your router's admin password
5. **Reboot Command**: Enter the reboot command (default: "reboot")
6. **Tap "Reboot Router"** to initiate the reboot process

### Connection Process

The app follows this sequence:

1. **Connect**: Establishes Telnet connection to the specified IP and port
2. **Login Detection**: Waits for login prompts (login:, username:, Login:, User:)
3. **Authentication**: Sends username and password when prompted
4. **Command Execution**: Sends the reboot command after successful login
5. **Confirmation**: Waits for reboot confirmation or connection close

### Status Indicators

- **Orange text**: Operation in progress
- **Green text**: Successful operation
- **Red text**: Error or failure
- **Status Log**: Timestamped log of all operations

## Telnet Flow Explanation

### Connection Establishment

```dart
Socket.connect(host, port, timeout: Duration(seconds: 10))
```

- Uses `dart:io` Socket for direct TCP connection
- 10-second connection timeout
- Handles `SocketException` for connection failures

### Prompt Detection

The app uses flexible, case-insensitive prompt matching:

- **Login prompts**: `login:`, `username:`, `Login:`, `User:`
- **Password prompts**: `password:`, `Password:`
- **Command prompts**: `#`, `$`, `>`, `welcome`, `successful`
- **Reboot confirmation**: `reboot`, `restart`, `shutdown`, `confirm`

### Command Sending

```dart
socket.write('$command\r\n');
await socket.flush();
```

- Sends commands with carriage return and line feed (`\r\n`)
- Ensures data is flushed to the network immediately

### Error Handling

- Connection timeouts
- Authentication failures
- Network errors
- Invalid IP addresses or ports
- Router-specific prompt variations

## Security Considerations

- ✅ Credentials stored only in memory
- ✅ No password logging
- ✅ Input fields cleared after successful reboot
- ✅ No persistent storage of sensitive data
- ✅ Network-only access (no internet permissions beyond local network)

## Router Compatibility

The app is designed to work with various router types:

- **Cisco routers**: Typically use "enable" and "reload" commands
- **TP-Link routers**: Usually accept "reboot" command
- **Netgear routers**: Often use "reboot" command
- **Custom firmware**: May require different commands

### Custom Commands

You can customize the reboot command in the app:

- `reboot` (default)
- `reload` (Cisco)
- `system reboot` (some enterprise routers)
- Any router-specific reboot command

## Troubleshooting

### Common Issues

1. **Connection Failed**
   - Verify router IP address
   - Check if Telnet is enabled on router
   - Ensure device is on the same network
   - Try different port (some routers use 2323)

2. **Authentication Failed**
   - Verify username and password
   - Check if Telnet access is enabled
   - Some routers require SSH instead of Telnet

3. **Command Not Found**
   - Try different reboot commands
   - Check router documentation for correct command
   - Some routers require privileged mode first

### Network Requirements

- Device and router must be on the same local network
- Telnet service must be enabled on the router
- No firewall blocking Telnet connections (port 23 or custom port)

## Development

### Project Structure

```
lib/
├── main.dart           # Main UI application
└── telnet_service.dart # Telnet connection service

android/app/src/main/
└── AndroidManifest.xml # Android permissions (INTERNET)
```

### Key Components

1. **TelnetService**: Handles all Telnet communication
   - Socket connection management
   - Prompt detection and response
   - Command execution
   - Error handling

2. **RouterRebootPage**: Main UI
   - Form inputs for connection details
   - Real-time status display
   - Operation control
   - User feedback

### Adding New Features

The app is structured for easy extension:

- Add new router types by extending prompt detection
- Support additional commands by modifying the command field
- Add connection profiles by implementing a settings page

## Permissions

The app requires only one Android permission:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

This allows the app to establish network connections to routers on the local network.

## License

This project is provided as-is for personal network utility use. Use responsibly and ensure you have proper authorization to access and reboot network equipment.
