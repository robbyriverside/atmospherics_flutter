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

class DemoPage extends StatelessWidget {
  const DemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Atmospherics Demo'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Combined'),
              Tab(text: 'Rain'),
              Tab(text: 'Smoke'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildCombined(), _buildRain(), _buildSmoke()],
        ),
      ),
    );
  }

  Widget _buildCombined() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Background
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1a2a6c), Color(0xFFb21f1f), Color(0xFFfdbb2d)],
            ),
          ),
        ),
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
        const SmokeWidget(
          speed: 0.5,
          smoothness: 0.4,
          chaos: 0.1,
          color: Color(0x55FFFFFF),
        ),
        // Rain layer
        const RainPane(
          rainIntensity: 0.7,
          volume: 0.2,
          child: SizedBox.expand(),
        ),
      ],
    );
  }

  Widget _buildRain() {
    return RainPane(
      rainIntensity: 0.8,
      child: Container(
        color: Colors.blueGrey.shade900,
        child: const Center(
          child: Text(
            'Rain Only',
            style: TextStyle(color: Colors.white, fontSize: 32),
          ),
        ),
      ),
    );
  }

  Widget _buildSmoke() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: Colors.black),
        const SmokeWidget(
          speed: 1.2,
          color: Color(0xAA00FF00), // Toxic green smoke
        ),
        const Center(
          child: Text(
            'Smoke Only',
            style: TextStyle(color: Colors.white, fontSize: 32),
          ),
        ),
      ],
    );
  }
}
