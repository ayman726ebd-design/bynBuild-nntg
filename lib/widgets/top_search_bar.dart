import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

class TopSearchBar extends StatelessWidget {
  const TopSearchBar({
    super.key,
    required this.isSearching,
    required this.searchController,
    required this.onMenuTap,
    required this.onSearchToggle,
    required this.onSearchChanged,
  });

  final bool isSearching;
  final TextEditingController searchController;
  final VoidCallback onMenuTap;
  final VoidCallback onSearchToggle;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppConstants.mintBar.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1.5,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          _CircleBarButton(
            icon: Icons.menu_rounded,
            tooltip: 'القائمة',
            onTap: onMenuTap,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -0.15),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: isSearching
                  ? TextField(
                      key: const ValueKey<String>('search_field'),
                      controller: searchController,
                      autofocus: true,
                      textAlign: TextAlign.right,
                      onChanged: onSearchChanged,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                      decoration: const InputDecoration(
                        hintText: AppConstants.searchHint,
                        hintStyle:
                            TextStyle(color: Colors.black45, fontSize: 15),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      ),
                    )
                  : const Text(
                      AppConstants.appTitle,
                      key: ValueKey<String>('app_title'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.black,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          _CircleBarButton(
            icon: isSearching ? Icons.close_rounded : Icons.search_rounded,
            tooltip: isSearching ? AppConstants.closeLabel : 'بحث',
            onTap: onSearchToggle,
          ),
        ],
      ),
    );
  }
}

class _CircleBarButton extends StatelessWidget {
  const _CircleBarButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF6FAF4),
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: const Color(0x33000000),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 40,
            height: 40,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                icon,
                key: ValueKey<IconData>(icon),
                color: AppConstants.darkBrown,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
