import 'package:flutter/material.dart';

class FirmaCanvas extends StatefulWidget {
  final List<Offset?> puntos;
  final Function(DragStartDetails) onDrawStart; 
  final Function(Offset?) onPointAdded; // <-- ESTO ES LO QUE FALTA AQUÍ

  const FirmaCanvas({
    super.key, 
    required this.puntos, 
    required this.onDrawStart,
    required this.onPointAdded, // <-- DEBE ESTAR REQUERIDO AQUÍ
  });

  @override
  State<FirmaCanvas> createState() => _FirmaCanvasState();
}

class _FirmaCanvasState extends State<FirmaCanvas> {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF114D2C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFACC15).withOpacity(0.3), 
          width: 1.5,
        ),
      ),
      child: GestureDetector(
        onPanStart: (details) => widget.onDrawStart(details),
        onPanUpdate: (details) {
          final renderBox = context.findRenderObject() as RenderBox;
          final localPosition = renderBox.globalToLocal(details.globalPosition);
          widget.onPointAdded(localPosition);
        },
        onPanEnd: (_) => widget.onPointAdded(null),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CustomPaint(
            painter: _FirmaPainter(widget.puntos),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _FirmaPainter extends CustomPainter {
  final List<Offset?> puntos;
  _FirmaPainter(this.puntos);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF22C55E)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;

    for (int i = 0; i < puntos.length - 1; i++) {
      if (puntos[i] != null && puntos[i + 1] != null) {
        canvas.drawLine(puntos[i]!, puntos[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FirmaPainter oldDelegate) => true;
}