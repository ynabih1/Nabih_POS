import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/pos_provider.dart';
import '../sheets/checkout_sheet.dart';
import '../widgets/chrome_widgets.dart';
import 'customers_screen.dart';
import 'items_screen.dart';
import 'orders_screen.dart';
import 'pos_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final showCartBar = pos.activeTab == 0 && pos.cart.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.surface,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: <Widget>[
          IndexedStack(
            index: pos.activeTab,
            children: const <Widget>[
              PosScreen(),
              ItemsScreen(),
              CustomersScreen(),
              OrdersScreen(),
              SettingsScreen(),
            ],
          ),
          FloatingCartBar(
            visible: showCartBar,
            itemCount: pos.cart.length,
            subtotal: pos.cartSubtotal,
            onTap: () => showCheckoutSheet(context),
          ),
          FloatingGlassNavBar(
            activeIndex: pos.activeTab,
            onSelect: pos.setTab,
          ),
        ],
      ),
    );
  }
}
