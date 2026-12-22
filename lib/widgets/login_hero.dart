import 'package:flutter/material.dart';

import '../screens/theory/theory_common.dart' show signAsset;
import 'brand_wordmark.dart';

/// Kirish sahifasidagi rasm: o'rtada logotip, atrofida ilovadagi yo'l belgilari.
/// Berilgan balandlikka butunligicha kichrayib yoki kattalashib sig'adi.
class LoginHero extends StatelessWidget {
  const LoginHero({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: FittedBox(
          child: SizedBox(
            width: 320,
            height: 250,
            child: Stack(
              children: [
                const Positioned(
                  left: 50,
                  top: 15,
                  width: 220,
                  height: 220,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Color(0xFFE3EBFF), shape: BoxShape.circle),
                  ),
                ),
                Positioned(
                  left: 70,
                  top: 92,
                  child: Container(
                    width: 180,
                    height: 62,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Color(0x1F1D3A8A), blurRadius: 16, offset: Offset(0, 8)),
                      ],
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BrandWordmark(fontSize: 26, color: Color(0xFF0B1530)),
                    ),
                  ),
                ),
                // Traffic light ahead
                _sign(left: 30, top: 14, angle: -0.12, name: '1797614840919-4nk3lm8r'),
                // STOP
                _sign(left: 226, top: 8, angle: 0.12, name: '1797614887663-25z1oc8w'),
                // Roundabout
                _sign(left: 14, top: 156, angle: 0.1, name: '1797614952710-920000ex'),
                // Parking
                _sign(left: 236, top: 150, angle: -0.1, name: '1797614988964-vl7qeqhq'),
                // Main road
                _sign(left: 131, top: 188, angle: 0, name: '1797614881534-4a6lix8j', size: 58),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _sign({
    required double left,
    required double top,
    required double angle,
    required String name,
    double size = 66,
  }) {
    return Positioned(
      left: left,
      top: top,
      child: Transform.rotate(
        angle: angle,
        child: _tile(size: size, radius: 18, padding: 8, child: Image.asset(signAsset(name))),
      ),
    );
  }

  /// Belgi rasmlarining foni oq, shuning uchun ular oq kartochka ustida turadi.
  static Widget _tile({
    required double size,
    required double radius,
    required double padding,
    required Widget child,
  }) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(color: Color(0x1F1D3A8A), blurRadius: 16, offset: Offset(0, 8)),
        ],
      ),
      child: child,
    );
  }
}
