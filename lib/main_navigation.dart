import 'package:flutter/material.dart';
import 'package:petcare_mobile_app/shared/app_colors.dart';
import 'package:petcare_mobile_app/customer/customer_home.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';
import 'package:petcare_mobile_app/customer/monitoring/monitoring_page.dart';
import 'package:petcare_mobile_app/customer/konsultasi/konsultasi_online_screen.dart';
import 'package:petcare_mobile_app/customer/profil/profil_screen.dart';

class MainNavigation extends StatefulWidget {
  final int initialIndex;
  const MainNavigation({super.key, this.initialIndex = 0});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  final List<Widget?> _pages = List.filled(5, null);

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex.clamp(0, 4);
    _pages[_selectedIndex] = _buildPage(_selectedIndex);
  }

  static const List<_NavItem> _navItems = [
    _NavItem(Icons.home_rounded, Icons.home_outlined, 'Beranda'),
    _NavItem(Icons.assignment_rounded, Icons.assignment_outlined, 'Riwayat'),
    _NavItem(Icons.videocam_rounded, Icons.videocam_outlined, 'Monitoring'),
    _NavItem(Icons.chat_rounded, Icons.chat_outlined, 'Konsultasi'),
    _NavItem(Icons.person_rounded, Icons.person_outlined, 'Profil'),
  ];

  void _onItemTapped(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _pages[index] ??= _buildPage(index);
      _selectedIndex = index;
    });
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return CustomerHome(
          onNavigate: (tabIndex, {int categoryIndex = 0}) {
            _onItemTapped(tabIndex);
          },
        );
      case 1:
        return const RiwayatScreen();
      case 2:
        return const MonitoringPage();
      case 3:
        return const KonsultasiOnlineScreen();
      case 4:
        return const ProfilScreen();
      default:
        return CustomerHome(
          onNavigate: (tabIndex, {int categoryIndex = 0}) {
            _onItemTapped(tabIndex);
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: List.generate(
          _pages.length,
          (index) => TickerMode(
            enabled: index == _selectedIndex,
            child: RepaintBoundary(
              child: _pages[index] ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(top: false, child: _buildBottomBar()),
      extendBody: true,
    );
  }

  Widget _buildBottomBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -4),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_navItems.length, (i) {
            final item = _navItems[i];
            final isActive = _selectedIndex == i;
            return Expanded(child: _buildNavItem(item, isActive, i));
          }),
        ),
      ),
    );
  }

  Widget _buildNavItem(_NavItem item, bool isActive, int index) {
    return Semantics(
      selected: isActive,
      button: true,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _onItemTapped(index),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryPurple.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isActive ? item.activeIcon : item.inactiveIcon,
                    color: isActive
                        ? AppColors.primaryPurple
                        : AppColors.textMuted,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isActive
                          ? AppColors.primaryPurple
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  const _NavItem(this.activeIcon, this.inactiveIcon, this.label);
}
