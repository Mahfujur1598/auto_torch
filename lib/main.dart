import 'package:flutter/material.dart';
import 'services/torch_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AutoTorchApp());
}

class AutoTorchApp extends StatelessWidget {
  const AutoTorchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auto Torch',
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
  final TorchService _torchService = TorchService();

  bool _isMonitoring = false;
  double _lux = 0.0;
  String _status = 'Stopped';
  String _message = 'Press Start to begin';

  @override
  void initState() {
    super.initState();
    _listenSensorStream();
  }

  void _listenSensorStream() {
    _torchService.sensorStream.listen(
          (data) {
        setState(() {
          _lux = data.lux;
          _status = data.status;
          _message = data.message;
        });
      },
      onError: (error) {
        setState(() {
          _message = 'Error: $error';
        });
      },
    );
  }

  Future<void> _startMonitoring() async {
    final result = await _torchService.startMonitoring();

    if (!mounted) return;

    setState(() {
      _isMonitoring = result;
      _message = result ? 'Monitoring started' : 'Failed to start';
    });
  }

  Future<void> _stopMonitoring() async {
    final result = await _torchService.stopMonitoring();

    if (!mounted) return;

    setState(() {
      if(result) {_isMonitoring = false;}
      _status = 'Stopped';
      _message = result ? 'Monitoring stopped' : 'Failed to stop';
    });
  }

  @override
  void dispose() {
    _torchService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkDetected = _status.toLowerCase().contains('dark');
    final bool isTorchOn = _status.toLowerCase().contains('on');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Auto Torch'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _InfoCard(
              title: 'Monitoring',
              value: _isMonitoring ? 'Running' : 'Stopped',
              icon: _isMonitoring ? Icons.play_circle : Icons.stop_circle,
            ),
            const SizedBox(height: 12),
            _InfoCard(
              title: 'Lux Value',
              value: _lux.toStringAsFixed(2),
              icon: Icons.light_mode,
            ),
            const SizedBox(height: 12),
            _InfoCard(
              title: 'Sensor Status',
              value: _status,
              icon: isDarkDetected ? Icons.dark_mode : Icons.wb_sunny,
            ),
            const SizedBox(height: 12),
            _InfoCard(
              title: 'Torch',
              value: isTorchOn ? 'ON' : 'OFF',
              icon: isTorchOn ? Icons.flashlight_on : Icons.flashlight_off,
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _message,
                style: const TextStyle(fontSize: 15),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isMonitoring ? null : _startMonitoring,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isMonitoring ? _stopMonitoring : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _InfoCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0.6,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}