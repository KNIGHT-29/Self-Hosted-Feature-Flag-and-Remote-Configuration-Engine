import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  runApp(const FeatureFlagClientApp());
}

class FeatureFlagClientApp extends StatelessWidget {
  const FeatureFlagClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Feature Flag Client',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String baseUrl = 'http://localhost:8000';
  static const String wsUrl = 'ws://localhost:8000/ws';

  final TextEditingController _userIdController =
      TextEditingController(text: 'u1');

  WebSocketChannel? _channel;
  StreamSubscription? _wsSubscription;
  Timer? _reconnectTimer;

  bool _loading = true;
  bool _connected = false;
  String? _error;

  List<dynamic> _flags = [];
  List<dynamic> _configs = [];
  Map<String, dynamic> _resolved = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
    _connectWebSocket();
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _userIdController.dispose();
    _wsSubscription?.cancel();
    _channel?.sink.close();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final userId = _userIdController.text.trim().isEmpty
          ? 'u1'
          : _userIdController.text.trim();

      final results = await Future.wait([
        http
            .get(Uri.parse('$baseUrl/flags/'))
            .timeout(const Duration(seconds: 5)),
        http
            .get(Uri.parse('$baseUrl/configs/'))
            .timeout(const Duration(seconds: 5)),
        http
            .get(Uri.parse('$baseUrl/resolve/?user_id=$userId'))
            .timeout(const Duration(seconds: 5)),
      ]);

      final flagsResponse = results[0];
      final configsResponse = results[1];
      final resolvedResponse = results[2];

      if (flagsResponse.statusCode != 200) {
        throw Exception('Flags API failed: ${flagsResponse.statusCode}');
      }
      if (configsResponse.statusCode != 200) {
        throw Exception('Configs API failed: ${configsResponse.statusCode}');
      }
      if (resolvedResponse.statusCode != 200) {
        throw Exception('Resolve API failed: ${resolvedResponse.statusCode}');
      }

      final flagsJson = jsonDecode(flagsResponse.body);
      final configsJson = jsonDecode(configsResponse.body);
      final resolvedJson = jsonDecode(resolvedResponse.body);

      setState(() {
        _flags = flagsJson as List<dynamic>;
        _configs = configsJson as List<dynamic>;
        _resolved = (resolvedJson['features'] as Map<String, dynamic>?) ?? {};
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _toggleFlag(int flagId, bool enabled) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/flags/$flagId'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'enabled': enabled,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Toggle failed: ${response.statusCode} ${response.body}',
        );
      }

      await _loadAll();
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    }
  }

  void _connectWebSocket() {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      _wsSubscription = _channel!.stream.listen(
        (message) {
          if (!mounted) return;

          setState(() {
            _connected = true;
          });

          _loadAll();
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _connected = false;
          });
          _scheduleReconnect();
        },
        onDone: () {
          if (!mounted) return;
          setState(() {
            _connected = false;
          });
          _scheduleReconnect();
        },
      );

      setState(() {
        _connected = true;
      });
    } catch (e) {
      setState(() {
        _connected = false;
        _error = 'WebSocket connection failed: $e';
      });
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      if (!_connected) {
        _connectWebSocket();
      }
    });
  }

  Future<void> _manualRefresh() async {
    await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feature Flag Client'),
        actions: [
          IconButton(
            onPressed: _manualRefresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _manualRefresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _statusCard(),
                  const SizedBox(height: 16),
                  _userCard(),
                  const SizedBox(height: 16),
                  _sectionTitle('Resolved Features'),
                  const SizedBox(height: 8),
                  ..._buildResolvedRows(),
                  const SizedBox(height: 16),
                  _sectionTitle('Feature Flags'),
                  const SizedBox(height: 8),
                  ..._buildFlagRows(),
                  const SizedBox(height: 16),
                  _sectionTitle('Remote Configs'),
                  const SizedBox(height: 8),
                  ..._buildConfigRows(),
                  const SizedBox(height: 24),
                  if (_error != null) _errorBox(_error!),
                ],
              ),
            ),
    );
  }

  Widget _statusCard() {
    return Card(
      child: ListTile(
        leading: Icon(
          _connected ? Icons.wifi : Icons.wifi_off,
        ),
        title: const Text('Backend connection'),
        subtitle: Text(
          _connected ? 'WebSocket connected' : 'WebSocket disconnected',
        ),
      ),
    );
  }

  Widget _userCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _userIdController,
                decoration: const InputDecoration(
                  labelText: 'User ID',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: _manualRefresh,
              child: const Text('Load'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  List<Widget> _buildResolvedRows() {
    if (_resolved.isEmpty) {
      return [
        const ListTile(
          title: Text('No resolved features found.'),
        ),
      ];
    }

    return _resolved.entries.map((entry) {
      final enabled = entry.value == true;
      return Card(
        child: ListTile(
          title: Text(entry.key),
          trailing: Icon(
            enabled ? Icons.check_circle : Icons.cancel,
            color: enabled ? Colors.green : Colors.red,
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildFlagRows() {
    if (_flags.isEmpty) {
      return [
        const ListTile(
          title: Text('No flags found.'),
        ),
      ];
    }

    return _flags.map((flag) {
      final int flagId = (flag['id'] as num).toInt();
      final String key = flag['key']?.toString() ?? 'unknown';
      final bool enabled = flag['enabled'] == true;

      return Card(
        child: ListTile(
          title: Text(key),
          subtitle: Text('ID: $flagId'),
          trailing: Switch(
            value: enabled,
            onChanged: (value) => _toggleFlag(flagId, value),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildConfigRows() {
    if (_configs.isEmpty) {
      return [
        const ListTile(
          title: Text('No configs found.'),
        ),
      ];
    }

    return _configs.map((config) {
      final key = config['key']?.toString() ?? 'unknown';
      final value = config['value']?.toString() ?? '';
      final valueType = config['value_type']?.toString() ?? '';
      return Card(
        child: ListTile(
          title: Text(key),
          subtitle: Text('$valueType • $value'),
        ),
      );
    }).toList();
  }

  Widget _errorBox(String message) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          message,
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }
}