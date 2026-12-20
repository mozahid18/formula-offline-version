import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BannerStrip extends StatelessWidget {
  final double screenWidth;
  const BannerStrip({super.key, required this.screenWidth});

  @override
  Widget build(BuildContext context) {
    const banners = [
      (
        titleSmall: 'সম্পূর্ণ প্রশ্নব্যাংক',
        titleBig: 'এখনই\nপড়া শুরু করো',
        buttonText: 'যাও →',
        route: '/books',
      ),
      (
        titleSmall: 'প্রতিদিন প্র্যাকটিস',
        titleBig: 'স্ট্রিক\nবজায় রাখো',
        buttonText: 'দেখো →',
        route: '/weekly-streak',
      ),
    ];

    return SizedBox(
      height: 129,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: banners.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final b = banners[index];
          return GestureDetector(
            onTap: () => context.push(b.route),
            child: SizedBox(
              width: screenWidth * 0.88,
              child: BannerCard(
                titleSmall: b.titleSmall,
                titleBig: b.titleBig,
                buttonText: b.buttonText,
              ),
            ),
          );
        },
      ),
    );
  }
}

class BannerCard extends StatelessWidget {
  final String titleSmall;
  final String titleBig;
  final String buttonText;
  const BannerCard({
    super.key,
    required this.titleSmall,
    required this.titleBig,
    required this.buttonText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF5CA8), Color(0xFFFF7F50), Color(0xFFFFB347)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 25,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleSmall,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    titleBig,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        color: Color(0xFF8A1F68),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const _BannerArt(),
          ],
        ),
      ),
    );
  }
}

class _BannerArt extends StatelessWidget {
  const _BannerArt();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -10,
            top: -10,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 10,
            bottom: 8,
            child: Transform.rotate(
              angle: 0.2,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}