import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_controller.dart';
import '../../auth/auth_repository.dart';
import '../../components/rental_guide.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../orders/order_history_screen.dart';
import '../sign_in/sign_in_screen.dart';
import 'components/profile_menu.dart';
import 'components/profile_pic.dart';
import 'components/edit_profile_dialog.dart';

class ProfileScreen extends StatelessWidget {
  static String routeName = '/profile';
  const ProfileScreen({super.key, this.embedded = false, this.onOpenOrders});
  final bool embedded;
  final VoidCallback? onOpenOrders;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final identity = Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
          color: CampnesiaColors.surface,
          border: Border.all(color: CampnesiaColors.border),
          borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProfilePic(name: user?.name ?? 'Penyewa'),
        const SizedBox(height: 20),
        Text(user?.name ?? 'Penyewa',
            style: const TextStyle(
                fontSize: 23, height: 1.3, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('Akun penyewa',
            style: TextStyle(color: CampnesiaColors.muted, height: 1.5)),
        const Divider(height: 36),
        const Text('Siap untuk perjalanan berikutnya?',
            style: TextStyle(fontWeight: FontWeight.w700, height: 1.5)),
        const SizedBox(height: 8),
        const Text(
            'Data akunmu digunakan untuk proses penyewaan dan pengambilan peralatan.',
            style: TextStyle(
                color: CampnesiaColors.muted, fontSize: 13, height: 1.6)),
      ]),
    );
    final content =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: CampnesiaColors.surface,
            border: Border.all(color: CampnesiaColors.border),
            borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Informasi akun',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 24),
          const Text('Email',
              style: TextStyle(color: CampnesiaColors.muted, fontSize: 12)),
          const SizedBox(height: 6),
          Text(user?.email ?? '—', style: const TextStyle(height: 1.5)),
          const Divider(height: 32),
          const Text('Nomor telepon',
              style: TextStyle(color: CampnesiaColors.muted, fontSize: 12)),
          const SizedBox(height: 6),
          Text(user?.phone ?? '—', style: const TextStyle(height: 1.5)),
        ]),
      ),
      const SizedBox(height: 20),
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: CampnesiaColors.surface,
            border: Border.all(color: CampnesiaColors.border),
            borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          ProfileMenu(
              text: 'Ubah Profil',
              subtitle: 'Perbarui nama dan nomor telepon.',
              icon: Icons.edit_outlined,
              press: user == null
                  ? () {}
                  : () async {
                      final saved = await showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => EditProfileDialog(user: user));
                      if (context.mounted && saved == true) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Profil berhasil diperbarui.')));
                      }
                    }),
          const Divider(height: 1, indent: 20, endIndent: 20),
          ProfileMenu(
              text: 'Pesanan saya',
              subtitle: 'Pantau status dan riwayat penyewaan.',
              icon: Icons.receipt_long_outlined,
              press: () {
                if (onOpenOrders != null) {
                  onOpenOrders!();
                } else {
                  Navigator.pushNamed(context, OrderHistoryScreen.routeName);
                }
              }),
          const Divider(height: 1, indent: 20, endIndent: 20),
          ProfileMenu(
              text: 'Panduan dan ketentuan',
              subtitle: 'Pengambilan, uang muka, dan pengembalian.',
              icon: Icons.help_outline,
              press: () => showRentalGuide(context)),
          const Divider(height: 1, indent: 20, endIndent: 20),
          ProfileMenu(
              text: 'Keluar Akun',
              icon: Icons.logout,
              textColor: CampnesiaColors.error,
              press: () => _showLogoutDialog(context)),
        ]),
      ),
    ]);
    return ShopPage(
      embedded: embedded,
      title: 'Profil saya',
      maxWidth: 1040,
      description: 'Informasi akun dan pengaturan untuk penyewaanmu.',
      child: LayoutBuilder(builder: (context, bounds) {
        if (bounds.maxWidth < 760) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [identity, const SizedBox(height: 20), content]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 300, child: identity),
          const SizedBox(width: 24),
          Expanded(child: content)
        ]);
      }),
    );
  }

  // Fungsi Dialog Konfirmasi Logout yang Bersih
  void _showLogoutDialog(BuildContext context) {
    final auth = context.read<AuthController>();
    final navigator = Navigator.of(context);
    var busy = false;
    String? error;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Keluar Akun"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Apakah Anda yakin ingin keluar?'),
                if (error != null)
                  Semantics(liveRegion: true, child: Text(error!)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialogContext),
                child:
                    const Text("Batal", style: TextStyle(color: Colors.grey)),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        setDialogState(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          await auth.signOut();
                          if (!navigator.mounted) return;
                          navigator.pushNamedAndRemoveUntil(
                            SignInScreen.routeName,
                            (route) => false,
                          );
                        } on AuthFailure catch (failure) {
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              busy = false;
                              error = failure.message;
                            });
                          }
                        }
                      },
                child: Text(busy ? 'Keluar…' : 'Keluar',
                    style: const TextStyle(color: Colors.red)),
              ),
            ],
          );
        });
      },
    );
  }
}
