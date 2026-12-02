import 'package:flutter/material.dart';

void main() => runApp(const PulseRoomApp());

class PulseRoomApp extends StatelessWidget {
  const PulseRoomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseRoom',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B10),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF8B5CF6),
          secondary: Color(0xFF1DB954),
        ),
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('PulseRoom', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.graphic_eq_rounded, size: 72, color: Color(0xFF8B5CF6)),
              SizedBox(height: 16),
              Text(
                'PulseRoom v0.1',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Etapa 1 lista: Compilado desde la nube',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
