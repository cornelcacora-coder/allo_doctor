import 'dart:convert';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Résultat d'une signature : image PNG (data URI) et, si demandé, nom du réceptionnaire.
class SignatureResult {
  const SignatureResult(this.pngDataUri, this.receivedBy);
  final String pngDataUri;
  final String? receivedBy;
}

/// Ouvre un pavé de signature. Retourne null si l'utilisateur annule.
Future<SignatureResult?> showSignaturePad(
  BuildContext context, {
  required String title,
  String? subtitle,
  bool askReceiverName = false,
}) {
  return showDialog3D<SignatureResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SignatureDialog(title: title, subtitle: subtitle, askReceiverName: askReceiverName),
  );
}

class _SignatureDialog extends StatefulWidget {
  const _SignatureDialog({required this.title, this.subtitle, required this.askReceiverName});
  final String title;
  final String? subtitle;
  final bool askReceiverName;

  @override
  State<_SignatureDialog> createState() => _SignatureDialogState();
}

class _SignatureDialogState extends State<_SignatureDialog> {
  static const _size = Size(320, 180);
  final List<List<Offset>> _strokes = [];
  final _nameCtrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_strokes.where((s) => s.length > 1).isEmpty) {
      setState(() => _error = 'Veuillez signer dans le cadre.');
      return;
    }
    if (widget.askReceiverName && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Indiquez le nom de la personne qui reçoit la commande.');
      return;
    }
    setState(() => _saving = true);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Offset.zero & _size, Paint()..color = Colors.white);
    _SignaturePainter(_strokes).paint(canvas, _size);
    final img = await recorder.endRecording().toImage(_size.width.toInt(), _size.height.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    if (!mounted || bytes == null) return;
    Navigator.pop(
      context,
      SignatureResult('data:image/png;base64,${base64Encode(bytes.buffer.asUint8List())}',
          widget.askReceiverName ? _nameCtrl.text.trim() : null),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text3D(child: Text(widget.title, style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 17))),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.subtitle != null) ...[
            Text(widget.subtitle!, style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700)),
            const SizedBox(height: 12),
          ],
          if (widget.askReceiverName) ...[
            Field3D(child: TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Reçu par (nom)', isDense: true),
            )),
            const SizedBox(height: 12),
          ],
          Container(
            width: _size.width,
            height: _size.height,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: GestureDetector(
                onPanStart: (d) => setState(() => _strokes.add([d.localPosition])),
                onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
                child: CustomPaint(painter: _SignaturePainter(_strokes), size: _size),
              ),
            ),
          ),
          Row(
            children: [
              Text('Signez dans le cadre', style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade600)),
              const Spacer(),
              TextButton3D(onPressed: () => setState(_strokes.clear), child: const Text('Effacer')),
            ],
          ),
          if (_error != null)
            Text(_error!, style: GoogleFonts.outfit(fontSize: 12, color: Colors.red.shade700)),
        ],
      ),
      actions: [
        TextButton3D(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton3D(
          onPressed: _saving ? null : _submit,
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF007560), foregroundColor: Colors.white),
          child: const Text('Signer et valider'),
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.strokes);
  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF111827)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length < 2) continue;
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter old) => true;
}
