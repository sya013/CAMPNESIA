import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../auth/components/auth_style.dart';
import '../../cart/cart_screen.dart';
import 'search_field.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, this.onSearch});
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final name = context.watch<GlobalState>().userName.trim().split(' ').first;
    final cart = IconButton.outlined(
      tooltip: 'Keranjang sewa',
      onPressed: () => Navigator.pushNamed(context, CartScreen.routeName),
      icon: const Icon(Icons.shopping_bag_outlined),
      style: IconButton.styleFrom(
          foregroundColor: CampnesiaColors.primary,
          side: const BorderSide(color: CampnesiaColors.border),
          minimumSize: const Size(48, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    );
    final greeting =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Selamat datang, $name.',
          style: const TextStyle(
              fontSize: 26,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: CampnesiaColors.text)),
      const SizedBox(height: 6),
      const Text('Siapkan perlengkapan untuk perjalanan berikutnya.',
          style: TextStyle(color: CampnesiaColors.muted, height: 1.5)),
    ]);
    return LayoutBuilder(builder: (context, bounds) {
      if (bounds.maxWidth >= 850) {
        return Row(children: [
          Expanded(child: greeting),
          const SizedBox(width: 24),
          SizedBox(
              width: 320,
              child: SearchField(onSubmitted: (_) => onSearch?.call())),
          const SizedBox(width: 12),
          cart,
        ]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Expanded(child: CampnesiaWordmark()), cart]),
        const SizedBox(height: 20),
        if (bounds.maxWidth < 600)
          Text('Hai, $name.',
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: CampnesiaColors.text))
        else
          greeting,
        const SizedBox(height: 16),
        SearchField(onSubmitted: (_) => onSearch?.call()),
      ]);
    });
  }
}
