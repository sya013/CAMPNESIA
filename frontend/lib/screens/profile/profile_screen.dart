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
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          fontFamily: CampnesiaTypography.heading,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            textStyle: const TextStyle(
              fontFamily: CampnesiaTypography.heading,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      child: Builder(builder: _buildContent),
    );
  }

  Future<void> _editProfile(BuildContext context, AuthUser user) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Theme(
        data: Theme.of(context),
        child: EditProfileDialog(user: user),
      ),
    );
    if (context.mounted && saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    }
  }

  Widget _buildContent(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final identity = Container(
      padding: EdgeInsets.all(context.layout.space(7)),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(6),
                child: ProfilePic(
                  name: user?.name ?? 'Penyewa',
                  size: 96,
                  avatarUrl: user?.avatarUrl,
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton.filled(
                  tooltip: 'Ganti foto profil',
                  onPressed: user == null
                      ? null
                      : () => _editProfile(context, user),
                  icon: const Icon(Icons.photo_camera_outlined, size: 19),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            user?.name ?? 'Penyewa',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Pelanggan Campnesia',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: user == null ? null : () => _editProfile(context, user),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit profil'),
          ),
        ],
      ),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(context.layout.space(6)),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: context.layout.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Informasi akun',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              Text('Email', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(
                user?.email ?? 'Belum diisi',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              Text(
                'Nomor telepon',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text(
                user?.phone.trim().isNotEmpty == true
                    ? user!.phone
                    : 'Belum diisi',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: context.layout.cardRadius,
          ),
          child: Column(
            children: [
              ProfileMenu(
                text: 'Ubah profil',
                subtitle: 'Foto, nama, dan nomor telepon.',
                icon: Icons.edit_outlined,
                press: user == null ? () {} : () => _editProfile(context, user),
              ),
              const SizedBox(height: 1),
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
                },
              ),
              const SizedBox(height: 1),
              ProfileMenu(
                text: 'Panduan dan ketentuan',
                subtitle: 'Pengambilan, uang muka, dan pengembalian.',
                icon: Icons.help_outline,
                press: () => showRentalGuide(context),
              ),
              const SizedBox(height: 1),
              ProfileMenu(
                text: 'Keluar akun',
                icon: Icons.logout,
                textColor: Theme.of(context).colorScheme.error,
                press: () => _showLogoutDialog(context),
              ),
            ],
          ),
        ),
      ],
    );
    return ShopPage(
      embedded: embedded,
      title: 'Profil saya',
      maxWidth: 1040,
      description: '',
      child: Theme(
        data: Theme.of(context),
        child: LayoutBuilder(
          builder: (context, bounds) {
            if (bounds.maxWidth < 760) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [identity, const SizedBox(height: 20), content],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 300, child: identity),
                const SizedBox(width: 24),
                Expanded(child: content),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final auth = context.read<AuthController>();
    final navigator = Navigator.of(context);
    var busy = false;
    String? error;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              scrollable: true,
              title: const Text("Keluar akun"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Apakah Anda yakin ingin keluar?'),
                  if (busy) const Text('Tunggu hingga proses keluar selesai.'),
                  if (error != null)
                    Semantics(liveRegion: true, child: Text(error!)),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(dialogContext),
                  child: const Text("Batal"),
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
                  child: Text(busy ? 'Keluar…' : 'Keluar'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
