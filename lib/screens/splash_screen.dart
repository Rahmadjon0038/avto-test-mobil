import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Ochilish ekrani: "yashil chiroq" animatsiyasi.
///
/// "T" sakraydi, yo'l chiziqlari birin-ketin yonadi, yashil nuqta chaqnaydi va
/// "opshirdi.uz" yozuvi "T" ortidan sirg'alib chiqib, logotipni yig'adi.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.animate = true, this.onFinished});

  /// false bo'lsa tayyor logotip qimirlamay turadi.
  final bool animate;

  /// Animatsiya tugagach (yoki ekranga bosilgach) bir marta chaqiriladi.
  final VoidCallback? onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2100);
  static const _dashCount = 6;

  late final AnimationController _controller = AnimationController(vsync: this, duration: _duration);
  bool _started = false;
  bool _finished = false;

  static const _assets = [
    'assets/splash_base.png',
    'assets/splash_dash1.png',
    'assets/splash_dash2.png',
    'assets/splash_dash3.png',
    'assets/splash_dash4.png',
    'assets/splash_dash5.png',
    'assets/splash_dash6.png',
    'assets/splash_dot.png',
    'assets/splash_text.png',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.animate || MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    _play();
  }

  Future<void> _play() async {
    // Qatlamlar oldindan yuklanadi: animatsiya o'rtasida rasm "sakrab" paydo bo'lmaydi.
    await Future.wait([for (final asset in _assets) precacheImage(AssetImage(asset), context)]);
    if (!mounted || _finished) return;
    try {
      await _controller.forward().orCancel;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    } on TickerCanceled {
      return;
    }
    _finish();
  }

  void _finish() {
    if (!mounted || _finished) return;
    _finished = true;
    widget.onFinished?.call();
  }

  /// Ekranga bosgan odam kutmaydi.
  void _skip() {
    _controller.value = 1;
    _finish();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Umumiy vaqtning [from]–[to] oralig'i 0..1 ga o'giriladi.
  double _part(int from, int to) {
    final ms = _controller.value * _duration.inMilliseconds;
    return ((ms - from) / (to - from)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              // Fon har doim och: tizimning ochilish ekrani bilan bir xil.
              colors: [Color(0xFFFEFEFF), Color(0xFFE8EEF8)],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, box) => AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _frame(box.biggest),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(Size screen) {
    // Tayyor logotip 1734x377 birlikda chizilgan; "T" uning chap 413 birligini egallaydi.
    final logoWidth = math.min(screen.width * 0.82, 360.0);
    final unit = logoWidth / 1734;
    final logo = Rect.fromCenter(center: screen.center(Offset.zero), width: logoWidth, height: 377 * unit);

    // Boshida "T" tizim ochilish ekranidagi o'lchamda, markazda turadi.
    final startWidth = Platform.isIOS ? 124.0 : 118.0;
    // Sakrash paytida "T" kattalashadi, keyin yozuv yonidagi o'z o'rniga kichrayib boradi.
    final grow = Curves.easeOutBack.transform(_part(0, 460));
    final bigWidth = math.min(screen.width * 0.5, 230.0);
    final width = startWidth + (bigWidth - startWidth) * grow;
    final start = Rect.fromCenter(center: screen.center(Offset.zero), width: width, height: width * 839 / 905);
    final end = Rect.fromLTWH(logo.left, logo.top, 413 * unit, 377 * unit);

    final move = Curves.easeInOutCubic.transform(_part(1250, 1850));
    final rect = Rect.lerp(start, end, move)!;

    // Sakrash: ko'tariladi, qo'nganda ozgina yassilanadi.
    final hop = _part(0, 420);
    final lift = -60 * math.sin(math.pi * hop);
    final squash = math.sin(math.pi * _part(380, 620)) * 0.09;
    final tilt = math.sin(math.pi * 2 * hop) * 0.07;

    final text = Curves.easeOutCubic.transform(_part(1350, 2050));

    return Stack(
      children: [
        // Yozuv "T" ortida: chapdan sirg'alib chiqadi.
        Positioned.fromRect(
          rect: logo,
          child: ClipRect(
            clipper: _RightOf(rect.right - logo.left - rect.width * 0.3),
            child: Transform.translate(
              offset: Offset(-logoWidth * 0.3 * (1 - text), 0),
              child: Opacity(
                opacity: text,
                child: Image.asset('assets/splash_text.png', color: const Color(0xFF0B1530), fit: BoxFit.fill),
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: rect,
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..translateByDouble(0, lift, 0, 1)
              ..rotateZ(tilt)
              ..scaleByDouble(1 + squash, 1 - squash, 1, 1),
            // iPhone'ning tizim ekranida logotip yo'q: "T" birdan emas, yumshoq paydo bo'ladi.
            child: Opacity(opacity: Platform.isIOS && widget.animate ? _part(0, 180) : 1, child: _letter(rect.size)),
          ),
        ),
      ],
    );
  }

  /// "T": asos, ustida navbati bilan yonadigan chiziqlar va yashil chiroq.
  Widget _letter(Size size) {
    Widget layer(String name, {Color? color}) => Positioned.fill(
      child: Image.asset('assets/$name.png', fit: BoxFit.contain, color: color, filterQuality: FilterQuality.medium),
    );

    final dot = _part(1000, 1250);
    final ring = _part(1050, 1600);
    // Qatlam 905x839; yashil nuqta markazi shu ulushlarda.
    final dotCenter = Offset(size.width * 0.398, size.height * 0.870);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        layer('splash_base'),
        for (var i = 0; i < _dashCount; i++) ...[
          if (_part(450 + i * 100, 580 + i * 100) > 0)
            Positioned.fill(
              child: Opacity(
                opacity: _part(450 + i * 100, 580 + i * 100),
                child: Stack(children: [layer('splash_dash${i + 1}')]),
              ),
            ),
          // Yonayotgan paytdagi oq shu'la.
          if (_part(450 + i * 100, 780 + i * 100) case final glow when glow > 0 && glow < 1)
            Positioned.fill(
              child: Opacity(
                opacity: math.sin(math.pi * glow),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: TileMode.decal),
                  child: Stack(children: [layer('splash_dash${i + 1}', color: Colors.white)]),
                ),
              ),
            ),
        ],
        if (ring > 0 && ring < 1) Positioned.fill(child: CustomPaint(painter: _RingPainter(dotCenter, size.width, ring))),
        if (dot > 0)
          Positioned.fill(
            child: Opacity(
              opacity: math.min(1, dot * 2),
              child: Transform.scale(
                scale: Curves.easeOutBack.transform(dot),
                origin: dotCenter - size.center(Offset.zero),
                child: Stack(children: [layer('splash_dot')]),
              ),
            ),
          ),
      ],
    );
  }
}

/// Faqat [left] dan o'ngdagi qismni ko'rsatadi.
class _RightOf extends CustomClipper<Rect> {
  const _RightOf(this.left);

  final double left;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(left, -size.height, size.width, size.height * 2);

  @override
  bool shouldReclip(_RightOf old) => old.left != left;
}

/// Yashil chiroqdan tarqaladigan halqalar.
class _RingPainter extends CustomPainter {
  const _RingPainter(this.center, this.width, this.progress);

  final Offset center;
  final double width;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final delay in const [0.0, 0.3]) {
      final t = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * (1 - t) + 1
        ..color = const Color(0xFF6FD60F).withValues(alpha: 1 - t);
      canvas.drawCircle(center, width * (0.05 + 0.45 * Curves.easeOut.transform(t)), paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
