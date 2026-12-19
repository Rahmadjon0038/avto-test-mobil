import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';

/// Ijtimoiy tarmoq havolasi. Ro'yxat admin paneldan keladi (`/api/public/app-config`).
class SocialLink {
  const SocialLink(this.type, this.url);

  final String type;
  final String url;

  static const List<String> types = <String>['instagram', 'telegram', 'youtube', 'tiktok', 'facebook'];

  /// Server javob bermasa (yoki eski server bo'lsa) ko'rsatiladi.
  static const List<SocialLink> defaults = <SocialLink>[
    SocialLink('instagram', 'https://www.instagram.com/reel/DZZ3X7agYDW/'),
    SocialLink('telegram', 'https://t.me/JURABEK_AUTOTEACHER'),
    SocialLink('instagram', 'https://www.instagram.com/topshirdi_uz/'),
  ];

  /// Noma'lum turdagi yoki http(s) bo'lmagan havolalar tashlab yuboriladi.
  static List<SocialLink> listFromJson(dynamic value) {
    if (value is! List) return defaults;
    return [
      for (final item in value.whereType<Map>())
        if (types.contains(item['type']) && RegExp('^https?://').hasMatch('${item['url']}'))
          SocialLink('${item['type']}', '${item['url']}'),
    ];
  }

  Map<String, dynamic> toJson() => <String, dynamic>{'type': type, 'url': url};
}

/// Bosh sahifa pastidagi bir qator ikonka.
class SocialLinksRow extends StatelessWidget {
  const SocialLinksRow({super.key, required this.links});

  final List<SocialLink> links;

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // havolani ochadigan ilova yo'q
    }
  }

  @override
  Widget build(BuildContext context) {
    if (links.isEmpty) return const SizedBox.shrink();
    return Center(
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          for (final link in links)
            Semantics(
              button: true,
              label: link.type,
              child: Material(
                color: AppColors.surface,
                shape: CircleBorder(side: BorderSide(color: AppColors.border.withValues(alpha: 0.7))),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _open(link.url),
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: SocialIcon(type: link.type, size: 26),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tarmoqlarning o'z belgilari (qo'shimcha paket va rasm fayllarisiz chiziladi).
class SocialIcon extends StatelessWidget {
  const SocialIcon({super.key, required this.type, this.size = 24});

  final String type;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _SocialIconPainter(type, AppColors.text));
}

class _SocialIconPainter extends CustomPainter {
  const _SocialIconPainter(this.type, this.ink);

  final String type;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final fill = Paint()..isAntiAlias = true;
    final line = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const full = Rect.fromLTWH(0, 0, 24, 24);
    RRect box(Rect rect, double radius) => RRect.fromRectAndRadius(rect, Radius.circular(radius));

    switch (type) {
      case 'instagram':
        fill.shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFFFEDA75), Color(0xFFFA7E1E), Color(0xFFD62976), Color(0xFF962FBF), Color(0xFF4F5BD5)],
        ).createShader(full);
        canvas.drawRRect(box(full, 6.5), fill);
        line
          ..color = Colors.white
          ..strokeWidth = 1.8;
        canvas.drawRRect(box(const Rect.fromLTWH(4.5, 4.5, 15, 15), 4.5), line);
        canvas.drawCircle(const Offset(12, 12), 3.6, line);
        canvas.drawCircle(const Offset(16.4, 7.6), 1.15, Paint()..color = Colors.white);
      case 'telegram':
        canvas.drawCircle(const Offset(12, 12), 12, fill..color = const Color(0xFF229ED9));
        // Qog'oz samolyotcha.
        canvas.drawPath(
          Path()
            ..moveTo(4.6, 11.7)
            ..lineTo(17.2, 6.6)
            ..quadraticBezierTo(18.4, 6.3, 18.1, 7.8)
            ..lineTo(16.1, 17.0)
            ..quadraticBezierTo(15.8, 18.1, 14.8, 17.5)
            ..lineTo(11.7, 15.2)
            ..lineTo(10.0, 16.8)
            ..quadraticBezierTo(9.3, 17.3, 9.3, 16.4)
            ..lineTo(9.6, 13.9)
            ..lineTo(15.4, 8.7)
            ..lineTo(8.2, 13.2)
            ..lineTo(4.9, 12.2)
            ..quadraticBezierTo(4.2, 11.9, 4.6, 11.7)
            ..close(),
          fill..color = Colors.white,
        );
      case 'youtube':
        canvas.drawRRect(box(const Rect.fromLTWH(0, 3.5, 24, 17), 5), fill..color = const Color(0xFFFF0033));
        canvas.drawPath(
          Path()
            ..moveTo(9.6, 8.4)
            ..lineTo(16, 12)
            ..lineTo(9.6, 15.6)
            ..close(),
          fill..color = Colors.white,
        );
      case 'tiktok':
        final note = Path()
          ..moveTo(13, 3)
          ..lineTo(13, 15.5)
          ..arcToPoint(const Offset(9, 11.5), radius: const Radius.circular(4), largeArc: true)
          ..moveTo(13, 3)
          ..quadraticBezierTo(14, 8, 19, 8.4);
        line.strokeWidth = 2.8;
        canvas.drawPath(note.shift(const Offset(-0.9, 0)), line..color = const Color(0xFF25F4EE));
        canvas.drawPath(note.shift(const Offset(0.9, 0.6)), line..color = const Color(0xFFFE2C55));
        canvas.drawPath(note, line..color = ink);
      case 'facebook':
        canvas.drawCircle(const Offset(12, 12), 12, fill..color = const Color(0xFF1877F2));
        canvas.drawPath(
          Path()
            ..moveTo(10.6, 24)
            ..lineTo(10.6, 15.6)
            ..lineTo(7.8, 15.6)
            ..lineTo(7.8, 12)
            ..lineTo(10.6, 12)
            ..lineTo(10.6, 9.6)
            ..quadraticBezierTo(10.6, 5.2, 14.9, 5.2)
            ..lineTo(17, 5.4)
            ..lineTo(17, 8.4)
            ..lineTo(15.6, 8.4)
            ..quadraticBezierTo(14.2, 8.4, 14.2, 9.9)
            ..lineTo(14.2, 12)
            ..lineTo(16.8, 12)
            ..lineTo(16.3, 15.6)
            ..lineTo(14.2, 15.6)
            ..lineTo(14.2, 24)
            ..close(),
          fill..color = Colors.white,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _SocialIconPainter oldDelegate) => oldDelegate.type != type || oldDelegate.ink != ink;
}
