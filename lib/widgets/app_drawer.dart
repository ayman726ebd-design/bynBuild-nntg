import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _openExternalLink(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    try {
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        messenger.showSnackBar(
          const SnackBar(content: Text(AppConstants.linkErrorMessage)),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text(AppConstants.linkErrorMessage)),
      );
    }
  }

  void _showAboutDialog(BuildContext context) {
    Navigator.of(context).pop();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppConstants.closeLabel,
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, _, __) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          AppConstants.aboutTitle,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppConstants.maroon,
          ),
        ),
        content: const Text(
          AppConstants.aboutBody,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, height: 1.7, fontWeight: FontWeight.w700),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(AppConstants.closeLabel),
          ),
        ],
      ),
      transitionBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Widget _staggered(int index, Widget child) {
    final start = (index * 0.07).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final animation = CurvedAnimation(
      parent: _animController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.12, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppConstants.mintDrawerBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(28)),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          children: <Widget>[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: Image.asset(
                    AppConstants.logoAsset,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF3E6476),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.mosque_rounded,
                        size: 56,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _staggered(
              0,
              _DrawerPillButton(
                label: AppConstants.aboutTitle,
                icon: const Icon(Icons.info_outline_rounded,
                    color: AppConstants.darkBrown, size: 24),
                onTap: () => _showAboutDialog(context),
              ),
            ),
            _staggered(
              2,
              _DrawerPillButton(
                label: 'قناة الواتساب',
                icon: const _BrandIcon('assets/icons/whatsapp.png'),
                onTap: () => _openExternalLink(
                  context,
                  AppConstants.whatsappChannelUrl,
                ),
              ),
            ),
            _staggered(
              3,
              _DrawerPillButton(
                label: 'تيك توك',
                icon: const _BrandIcon('assets/icons/tiktok.png'),
                onTap: () => _openExternalLink(context, AppConstants.tiktokUrl),
              ),
            ),
            _staggered(
              4,
              _DrawerPillButton(
                label: 'قناة التليجرام',
                icon: const _BrandIcon('assets/icons/telegram.png'),
                onTap: () =>
                    _openExternalLink(context, AppConstants.telegramUrl),
              ),
            ),
            _staggered(
              5,
              _DrawerPillButton(
                label: 'تواصل معنا (واتساب)',
                icon: const _BrandIcon('assets/icons/whatsapp.png'),
                onTap: () => _openExternalLink(
                  context,
                  AppConstants.contactWhatsappUrl,
                ),
              ),
            ),
            if (AppConstants.developerCredit.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F6F4),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  AppConstants.developerCredit,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            _staggered(
              6,
              Center(
                child: Material(
                  color: const Color(0xFFF2F6F4),
                  borderRadius: BorderRadius.circular(24),
                  elevation: 2.5,
                  shadowColor: const Color(0x26000000),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 26, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            AppConstants.cancelLabel,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppConstants.maroon,
                            ),
                          ),
                          SizedBox(width: 14),
                          Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: Colors.black87,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerPillButton extends StatelessWidget {
  const _DrawerPillButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFFF4F8F6),
        borderRadius: BorderRadius.circular(20),
        elevation: 2,
        shadowColor: const Color(0x22000000),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                icon,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandIcon extends StatelessWidget {
  const _BrandIcon(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) {
    return Image.asset(asset, width: 26, height: 26, filterQuality: FilterQuality.high);
  }
}
