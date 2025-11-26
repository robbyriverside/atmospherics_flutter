import 'package:atmospherics_flutter/atmospherics_flutter.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Atmospherics Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  double _opacity = 0.8;
  double _rainIntensity = 0.5;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Atmospherics Demo'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Combined'),
            Tab(text: 'Rain'),
            Tab(text: 'Smoke'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildCombined(), _buildRain(), _buildSmoke()],
            ),
          ),
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildControls() {
    final isRainTab = _tabController.index == 1;
    final isSmokeTab = _tabController.index == 2;

    return Container(
      padding: const EdgeInsets.all(16.0),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 80, child: Text('Opacity:')),
              Expanded(
                child: Slider(
                  value: _opacity,
                  min: 0.0,
                  max: 1.0,
                  onChanged: isRainTab
                      ? null
                      : (value) {
                          setState(() {
                            _opacity = value;
                          });
                        },
                ),
              ),
            ],
          ),
          Row(
            children: [
              const SizedBox(width: 80, child: Text('Rain:')),
              Expanded(
                child: Slider(
                  value: _rainIntensity,
                  min: 0.0,
                  max: 1.0,
                  onChanged: isSmokeTab
                      ? null
                      : (value) {
                          setState(() {
                            _rainIntensity = value;
                          });
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCombined() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background
        Image.asset('assets/background.png', fit: BoxFit.cover),
        const Center(
          child: Text(
            'Atmospherics',
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        // Smoke layer
        SmokeWidget(
          speed: 0.5,
          smoothness: 0.8,
          chaos: 0.1,
          color: const Color(0x55FFFFFF),
          opacity: _opacity,
        ),
        // Rain layer
        RainPane(
          rainIntensity: _rainIntensity,
          volume: 0.2,
          child: const SizedBox.expand(),
        ),
      ],
    );
  }

  Widget _buildRain() {
    return RainPane(
      rainIntensity: _rainIntensity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/background.png', fit: BoxFit.cover),
          const Center(
            child: Text(
              'Rain Only',
              style: TextStyle(color: Colors.white, fontSize: 32),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmoke() {
    return SmokeWidget(
      speed: 1.2,
      color: const Color(0xAA00FF00), // Toxic green smoke
      opacity: _opacity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/background.png', fit: BoxFit.cover),
          const Center(
            child: Text(
              'Smoke Only',
              style: TextStyle(color: Colors.white, fontSize: 32),
            ),
          ),
        ],
      ),
    );
  }
}
