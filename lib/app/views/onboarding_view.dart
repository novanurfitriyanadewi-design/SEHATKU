import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';

/// Halaman Onboarding 3 Langkah Pengenalan Fitur Aplikasi SehatKu.
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingItem> _items = const [
    _OnboardingItem(
      icon: Icons.water_drop_rounded,
      badgeIcon: Icons.directions_run_rounded,
      badgeText: 'Pencatatan Harian',
      title: 'Catat Kebiasaan Harianmu',
      description:
          'Pantau konsumsi air putih, aktivitas olahraga, dan pola tidur harian secara konsisten dan terstruktur.',
    ),
    _OnboardingItem(
      icon: Icons.insights_rounded,
      badgeIcon: Icons.show_chart_rounded,
      badgeText: 'Statistik Progres',
      title: 'Pantau Perkembangan Mingguan',
      description:
          'Dapatkan ringkasan grafik kesehatan dan evaluasi kebiasaan sehatmu setiap minggu secara visual.',
    ),
    _OnboardingItem(
      icon: Icons.medical_services_rounded,
      badgeIcon: Icons.verified_user_rounded,
      badgeText: 'Tenaga Ahli',
      title: 'Konsultasi dengan Ahli',
      description:
          'Dapatkan bimbingan dan rujukan saran kesehatan dari tenaga medis tepercaya kapan saja.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _items.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      Get.offNamed(AppRoutes.loginGate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SkPage(
      child: Column(
        children: [
          // Header: Tombol Lewati
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SkBackButton(),
                TextButton(
                  onPressed: () => Get.offNamed(AppRoutes.loginGate),
                  child: const Text(
                    'Lewati',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SK.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Sliding Content (3 Halaman)
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _items.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              itemBuilder: (context, index) {
                final item = _items[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Panggung Ikon Ilustrasi
                      Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: SK.cardShadow,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 130,
                              height: 130,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: SK.primaryContainer.withValues(alpha: 0.5),
                              ),
                            ),
                            Icon(
                              item.icon,
                              size: 72,
                              color: SK.primary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Badge Kategori
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: SK.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(item.badgeIcon, size: 16, color: SK.primary),
                            const SizedBox(width: 6),
                            Text(
                              item.badgeText,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: SK.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Judul
                      Text(
                        item.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: SK.navy,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Deskripsi
                      Text(
                        item.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: SK.muted,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Footer: Dot Indicators & Tombol Navigasi
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Column(
              children: [
                // Dots Indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_items.length, (index) {
                    final isActive = index == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 8,
                      width: isActive ? 28 : 8,
                      decoration: BoxDecoration(
                        color: isActive ? SK.primary : SK.outline,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),

                // Tombol Lanjut / Mulai Sekarang
                SkGradientButton(
                  label: _currentPage == _items.length - 1
                      ? 'Mulai Sekarang'
                      : 'Lanjut',
                  onPressed: _nextPage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingItem {
  final IconData icon;
  final IconData badgeIcon;
  final String badgeText;
  final String title;
  final String description;

  const _OnboardingItem({
    required this.icon,
    required this.badgeIcon,
    required this.badgeText,
    required this.title,
    required this.description,
  });
}
