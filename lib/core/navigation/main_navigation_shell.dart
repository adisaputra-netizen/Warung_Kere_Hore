import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../../features/auth_profile/providers/auth_provider.dart';
import '../../features/auth_profile/screens/profile_about_screen.dart';
import '../../features/budget_tracker/providers/budget_provider.dart';
import '../../features/budget_tracker/screens/budget_calculator_screen.dart';
import '../../features/review_curator/screens/curator_moderation_screen.dart';
import '../../features/warung_catalog/data/warung_catalog_repository.dart';
import '../../features/warung_catalog/providers/warung_catalog_provider.dart';
import '../../features/warung_catalog/screens/warung_detail_screen.dart';
import '../../features/warung_catalog/screens/warung_filter_screen.dart';
import '../../features/warung_catalog/screens/warung_home_screen.dart';
import '../../features/warung_submit/screens/warung_form_screen.dart';

/// Shell navigasi utama aplikasi Warung Kere Hore berbasis [BottomNavigationBar].
///
/// Menyambungkan seluruh modul anggota tim:
/// - Tab 0: Beranda / Katalog Warung (`WarungHomeScreen`)
/// - Tab 1: Budget (`BudgetCalculatorScreen`)
/// - Tab 2: Tambah Warung (`WarungFormScreen`)
/// - Tab 3 (khusus peran `AppConstants.roleKurator` / `AuthProvider.isKurator`):
///   Kurator (`CuratorModerationScreen`)
/// - Tab terakhir: Profil & About (`ProfileAboutScreen`)
class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
  });

  /// Indeks tab awal saat shell dibuka (default: `0` / Beranda).
  final int initialIndex;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  static const int _homeTabIndex = 0;
  static const int _budgetTabIndex = 1;

  late int _currentIndex;
  String? _lastSyncedUserId;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _syncUserScopedBudget();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final activeUserId = context.read<AuthProvider>().currentUserId;
    if (_lastSyncedUserId != activeUserId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _syncUserScopedBudget();
      });
    }
  }

  void _syncUserScopedBudget() {
    final userId = context.read<AuthProvider>().currentUserId;
    if (_lastSyncedUserId == userId) {
      return;
    }
    _lastSyncedUserId = userId;
    context.read<BudgetProvider>().setActiveUserId(userId, reload: true);
  }

  void _switchTab(int index, int tabCount) {
    final boundedIndex = index.clamp(0, tabCount - 1);
    if (_currentIndex == boundedIndex) {
      return;
    }
    setState(() {
      _currentIndex = boundedIndex;
    });
  }

  void _handleOpenFilter(int? activeMaxPerMeal) {
    final catalogProvider = context.read<WarungCatalogProvider>();
    final budgetLimit = catalogProvider.budgetMaxPerMeal ?? activeMaxPerMeal;
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WarungFilterScreen(initialMaxPrice: budgetLimit),
      ),
    );
  }

  void _handleSelectWarung(WarungCatalogItem warung) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WarungDetailScreen(
          warungId: warung.id,
          initialWarung: warung,
          onOpenReviews: (String warungId, String warungName) {
            Navigator.of(context).pushNamed(
              '/warung-reviews',
              arguments: <String, dynamic>{
                'warungId': warungId,
                'warungName': warungName,
              },
            );
          },
          onWriteReview: (String warungId, String warungName) {
            Navigator.of(context).pushNamed(
              '/write-review',
              arguments: <String, dynamic>{
                'warungId': warungId,
                'warungName': warungName,
              },
            );
          },
        ),
      ),
    );
  }

  void _handleFindWarungByBudget(int maxPerMeal, int tabCount) {
    context.read<WarungCatalogProvider>().syncBudgetLimit(
      maxPerMeal,
      activateIfAvailable: true,
    );
    _switchTab(_homeTabIndex, tabCount);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final budgetProvider = context.watch<BudgetProvider>();
    final activeMaxPerMeal = budgetProvider.activeMaxPerMeal;

    final roleValue = authProvider.currentProfile?.role.trim().toLowerCase();
    final isKurator =
        authProvider.isKurator || roleValue == AppConstants.roleKurator;

    final tabCount = isKurator ? 5 : 4;
    final pages = <Widget>[
      WarungHomeScreen(
        activeMaxPerMeal: activeMaxPerMeal,
        onOpenFilter: () => _handleOpenFilter(activeMaxPerMeal),
        onOpenBudgetCalculator: () => _switchTab(_budgetTabIndex, tabCount),
        onSelectWarung: _handleSelectWarung,
      ),
      BudgetCalculatorScreen(
        onFindWarungByBudget: (int maxPrice) =>
            _handleFindWarungByBudget(maxPrice, tabCount),
      ),
      const WarungFormScreen(),
      if (isKurator) const CuratorModerationScreen(),
      const ProfileAboutScreen(),
    ];

    final navItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.restaurant_menu_outlined),
        activeIcon: Icon(Icons.restaurant_menu_rounded),
        label: 'Beranda',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.account_balance_wallet_outlined),
        activeIcon: Icon(Icons.account_balance_wallet_rounded),
        label: 'Budget',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.add_circle_outline_rounded),
        activeIcon: Icon(Icons.add_circle_rounded),
        label: 'Tambah',
      ),
      if (isKurator)
        const BottomNavigationBarItem(
          icon: Icon(Icons.verified_user_outlined),
          activeIcon: Icon(Icons.verified_user_rounded),
          label: 'Kurator',
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline_rounded),
        activeIcon: Icon(Icons.person_rounded),
        label: 'Profil',
      ),
    ];

    final safeIndex = _currentIndex >= pages.length ? pages.length - 1 : _currentIndex;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: safeIndex,
        onTap: (int index) => _switchTab(index, pages.length),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppTheme.cardColor,
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: AppTheme.textPrimaryColor.withValues(alpha: 0.6),
        selectedLabelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: Theme.of(context).textTheme.labelSmall,
        elevation: 8,
        items: navItems,
      ),
    );
  }
}
