import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Satu menu pada navbar.
class NavItem {
  final IconData icon;
  final String label;

  const NavItem(this.icon, this.label);
}

/// Navbar melayang berbentuk pil, dipakai di semua halaman home
/// (dokter, user, admin). Lebarnya dibatasi agar tidak melebar di layar besar.
///
/// Pakai di Scaffold:
/// ```dart
/// bottomNavigationBar: FloatingNavBar(
///   currentIndex: _selectedIndex,
///   onTap: (i) => setState(() => _selectedIndex = i),
///   items: const [
///     NavItem(Icons.home_rounded, 'Beranda'),
///     NavItem(Icons.person_rounded, 'Profil'),
///   ],
/// ),
/// ```
class FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItem> items;
  final Color activeColor;
  final double maxWidth;

  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.activeColor = const Color(0xFF1765C0),
    this.maxWidth = 560,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(items.length, (i) {
                  final selected = i == currentIndex;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? activeColor
                                  : Colors.transparent,
                            ),
                            child: Icon(
                              items[i].icon,
                              size: 20,
                              color: selected
                                  ? Colors.white
                                  : Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            items[i].label,
                            style: GoogleFonts.poppins(
                              fontSize: 9,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? activeColor
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
