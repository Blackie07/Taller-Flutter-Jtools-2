import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

void main() {
  runApp(const PhysicsDemoApp());
}

class PhysicsDemoApp extends StatelessWidget {
  const PhysicsDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Physics Playground',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.purple,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
      ),
      home: const PhysicsHomePage(),
    );
  }
}

class PhysicsHomePage extends StatefulWidget {
  const PhysicsHomePage({super.key});

  @override
  State<PhysicsHomePage> createState() => _PhysicsHomePageState();
}

class _PhysicsHomePageState extends State<PhysicsHomePage>
    with TickerProviderStateMixin {
  // Posición de la bola en 2D
  double _ballX = 0.0;
  double _ballY = 0.0;
  
  // Historial de posiciones para el efecto de estela
  final List<Offset> _trail = [];
  
  // Modos: 0=Resorte, 1=Gravedad, 2=Resorte+Gravedad
  int _mode = 2;

  late final AnimationController _controller;
  double _screenWidth = 0.0;
  double _screenHeight = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() {
          _ballX = _controller.value;
          _ballY = _controller.velocity * 0.1; // Convertimos velocidad a posición Y
          
          // Añadimos posición a la estela (limitada a 15 puntos)
          _trail.add(Offset(_ballX, _ballY));
          if (_trail.length > 15) _trail.removeAt(0);
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getBallColor() {
    // Cambia de color según la velocidad (azul calmado -> rojo intenso)
    final speed = _controller.velocity.abs();
    final intensity = (speed / 2000).clamp(0.0, 1.0);
    return Color.lerp(
      Colors.cyanAccent,
      Colors.redAccent,
      intensity,
    )!;
  }

  void _startPhysicsAnimation({
    required Offset velocity,
  }) {
    // Limpiamos estela al iniciar animación
    _trail.clear();
    
    // Parámetros del resorte
    const spring = SpringDescription(
      mass: 1.0,
      stiffness: 300.0,
      damping: 20.0,
    );

    // Simulación compleja combinada
    final simulations = <Simulation>[];

    if (_mode == 0 || _mode == 2) {
      // Resorte horizontal hacia el centro
      simulations.add(SpringSimulation(spring, _ballX, 0.0, velocity.dx));
    }

    if (_mode == 1 || _mode == 2) {
      // Gravedad vertical con rebotes
      simulations.add(GravitySimulation(
        800.0, // fuerza de gravedad (positiva = hacia abajo)
        _ballY,
        _screenHeight / 2.5,
        -velocity.dy, // velocidad inicial invertida para sentido natural
      ));
    }

    if (simulations.isEmpty) return;

    // Combinamos simulaciones
    _controller.animateWith(_CombinedSimulation(simulations));
  }

  double _clampX(double x) {
    final limit = (_screenWidth / 2) - 30;
    return x.clamp(-limit, limit);
  }

  double _clampY(double y) {
    final limit = (_screenHeight / 2) - 30;
    return y.clamp(-limit, limit);
  }

  @override
  Widget build(BuildContext context) {
    _screenWidth = MediaQuery.of(context).size.width;
    _screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎮 Physics Playground'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.science),
            onSelected: (value) => setState(() => _mode = value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 0, child: Text('🌀 Modo Resorte')),
              const PopupMenuItem(value: 1, child: Text('🌍 Modo Gravedad')),
              const PopupMenuItem(value: 2, child: Text('✨ Modo Híbrido')),
            ],
          ),
        ],
      ),
      body: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ejes de referencia con efecto de cuadrícula sutil
            CustomPaint(
              size: Size(_screenWidth, _screenHeight),
              painter: GridPainter(),
            ),

            // Estela de partículas
            ..._trail.asMap().entries.map((entry) {
              final index = entry.key;
              final pos = entry.value;
              final opacity = (index / _trail.length) * 0.3;
              return Positioned(
                left: _screenWidth / 2 + pos.dx - 10,
                top: _screenHeight / 2 + pos.dy - 10,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.cyanAccent.withOpacity(opacity),
                  ),
                ),
              );
            }),

            // Bola interactiva
            GestureDetector(
              onPanStart: (_) {
                if (_controller.isAnimating) _controller.stop();
                _trail.clear();
              },
              onPanUpdate: (details) {
                setState(() {
                  _ballX = _clampX(_ballX + details.delta.dx);
                  _ballY = _clampY(_ballY + details.delta.dy);
                });
              },
              onPanEnd: (details) {
                _startPhysicsAnimation(
                  velocity: details.velocity.pixelsPerSecond,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                transform: Matrix4.translationValues(_ballX, _ballY, 0)
                  ..scale(1.0 + (_controller.velocity.abs() / 5000)),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [_getBallColor(), _getBallColor().withOpacity(0.7)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _getBallColor().withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.bubble_chart,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),

            // UI informativa
            Positioned(
              bottom: 40,
              child: Column(
                children: [
                  Chip(
                    avatar: const Icon(Icons.speed, size: 18),
                    label: Text(
                      'Velocidad: ${_controller.velocity.abs().toStringAsFixed(0)} px/s',
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: Colors.black45,
                  ),
                  const SizedBox(height: 12),
                  FloatingActionButton.extended(
                    onPressed: () {
                      _startPhysicsAnimation(velocity: const Offset(1200, -800));
                    },
                    label: const Text('Lanzar al espacio'),
                    icon: const Icon(Icons.rocket_launch),
                    backgroundColor: Colors.purpleAccent,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Pintor para la cuadrícula de fondo
class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1;

    final step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

// Combina múltiples simulaciones físicas
class _CombinedSimulation extends Simulation {
  final List<Simulation> simulations;
  
  _CombinedSimulation(this.simulations);
  
  @override
  double dx(double time) {
    return simulations.first.dx(time);
  }

  @override
  bool isDone(double time) {
    return simulations.every((s) => s.isDone(time));
  }

  @override
  double x(double time) {
    return simulations.first.x(time);
  }
}