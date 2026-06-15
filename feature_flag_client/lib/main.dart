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
        colorSchemeSeed: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          foregroundColor: Colors.white,
          backgroundColor: Colors.indigo,
        ),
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
  final TextEditingController _searchController =
      TextEditingController();

  WebSocketChannel? _channel;
  StreamSubscription? _wsSubscription;
  Timer? _reconnectTimer;

  bool _loading = true;
  bool _connected = false;
  String? _error;
  DateTime? _lastUpdated;
  String _searchText = '';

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
    _searchController.dispose();
    _wsSubscription?.cancel();
    _channel?.sink.close();
    super.dispose();
  }

  String _formatTime(DateTime time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final ss = time.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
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
        _lastUpdated = DateTime.now();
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

  Widget _metricCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 30, color: Colors.indigo),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.indigo),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _statusCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (_connected ? Colors.green : Colors.red)
                    .withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _connected ? Icons.cloud_done : Icons.cloud_off,
                color: _connected ? Colors.green : Colors.red,
                size: 34,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Backend Status',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _connected ? 'Connected' : 'Disconnected',
                    style: TextStyle(
                      color: _connected ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _lastUpdated == null
                        ? 'Never updated'
                        : 'Updated: ${_formatTime(_lastUpdated!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            Chip(
              label: Text(_connected ? 'LIVE' : 'OFFLINE'),
              backgroundColor:
                  _connected ? Colors.green.shade50 : Colors.red.shade50,
              labelStyle: TextStyle(
                color: _connected ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _userCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _userIdController,
                decoration: const InputDecoration(
                  labelText: 'User ID',
                  hintText: 'u1',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: _manualRefresh,
              icon: const Icon(Icons.visibility),
              label: const Text('Load'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(String message) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildResolvedRows() {
    if (_resolved.isEmpty) {
      return [
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.inbox_outlined),
                SizedBox(width: 12),
                Text('No resolved features found.'),
              ],
            ),
          ),
        ),
      ];
    }

    return _resolved.entries.map((entry) {
      final enabled = entry.value == true;
      return Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (enabled ? Colors.green : Colors.red)
                      .withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  enabled ? Icons.check_circle : Icons.cancel,
                  color: enabled ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.key,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Chip(
                label: Text(enabled ? 'ENABLED' : 'DISABLED'),
                backgroundColor:
                    enabled ? Colors.green.shade50 : Colors.red.shade50,
                labelStyle: TextStyle(
                  color: enabled ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildFlagRows() {
    final filteredFlags = _flags.where((flag) {
      final key = flag['key']?.toString().toLowerCase() ?? '';
      return key.contains(_searchText.toLowerCase());
    }).toList();

    if (filteredFlags.isEmpty) {
      return [
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.flag_outlined),
                SizedBox(width: 12),
                Text('No flags found.'),
              ],
            ),
          ),
        ),
      ];
    }

    return filteredFlags.map((flag) {
      final int flagId = (flag['id'] as num).toInt();
      final String key = flag['key']?.toString() ?? 'unknown';
      final String description =
          flag['description']?.toString() ?? 'No description available';
      final bool enabled = flag['enabled'] == true;

      return Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.flag,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            key,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(enabled ? 'ON' : 'OFF'),
                          backgroundColor: enabled
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          labelStyle: TextStyle(
                            color: enabled ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          enabled ? 'Enabled' : 'Disabled',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: enabled ? Colors.green : Colors.red,
                          ),
                        ),
                        const Spacer(),
                        Switch(
                          value: enabled,
                          onChanged: (value) => _toggleFlag(flagId, value),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildConfigRows() {
    if (_configs.isEmpty) {
      return [
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.settings_outlined),
                SizedBox(width: 12),
                Text('No configs found.'),
              ],
            ),
          ),
        ),
      ];
    }

    return _configs.map((config) {
      final String key = config['key']?.toString() ?? 'unknown';
      final String value = config['value']?.toString() ?? '';
      final String valueType = config['value_type']?.toString() ?? 'string';
      final String description =
          config['description']?.toString() ?? 'Remote config value';

      return Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.tune,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            key,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(valueType.toUpperCase()),
                          backgroundColor: Colors.indigo.shade50,
                          labelStyle: const TextStyle(
                            color: Colors.indigo,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final enabledFlags =
        _flags.where((flag) => flag['enabled'] == true).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feature Flag Client'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _manualRefresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.indigo, Colors.deepPurple],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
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
                  Row(
                    children: [
                      Expanded(
                        child: _metricCard(
                          'Flags',
                          _flags.length.toString(),
                          Icons.flag,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metricCard(
                          'Enabled',
                          enabledFlags.toString(),
                          Icons.toggle_on,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _metricCard(
                          'Configs',
                          _configs.length.toString(),
                          Icons.settings,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metricCard(
                          'Resolved',
                          _resolved.length.toString(),
                          Icons.verified,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _userCard(),
                  const SizedBox(height: 20),
                  _sectionTitle('Resolved Features', Icons.verified),
                  const SizedBox(height: 10),
                  ..._buildResolvedRows(),
                  const SizedBox(height: 20),
                  _sectionTitle('Feature Flags', Icons.flag),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search flags...',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _searchText = value;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._buildFlagRows(),
                  const SizedBox(height: 20),
                  _sectionTitle('Remote Configs', Icons.settings),
                  const SizedBox(height: 10),
                  ..._buildConfigRows(),
                  const SizedBox(height: 24),
                  if (_error != null) _errorBox(_error!),
                ],
              ),
            ),
    );
  }
}