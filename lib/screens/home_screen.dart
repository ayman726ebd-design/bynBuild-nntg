import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../data/sermons_data.dart';
import '../models/sermon.dart';
import '../services/audio_controller.dart';
import '../services/audio_files.dart';
import '../services/notification_permission.dart';
import '../services/prefs_service.dart';
import '../utils/arabic_normalizer.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_player_panel.dart';
import '../widgets/sermon_card.dart';
import '../widgets/top_search_bar.dart';

enum _FilterTab { all, favorites }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.prefs,
    required this.audioController,
    required this.audioFiles,
  });

  final PrefsService prefs;
  final AudioController audioController;
  final AudioFiles audioFiles;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  final List<Sermon> _allSermons = kSermons;
  Set<int> _favorites = <int>{};
  _FilterTab _activeTab = _FilterTab.all;
  bool _isSearching = false;
  String _normalizedQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _favorites = widget.prefs.getFavorites();
    widget.audioController.errorMessage.addListener(_onAudioError);
    widget.audioController.updateQueue(_allSermons);
    NotificationHelper.requestPermissionIfNeeded();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      widget.audioController.persistPositionNow();
    }
  }

  void _onAudioError() {
    final msg = widget.audioController.errorMessage.value;
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  List<Sermon> get _filteredSermons {
    Iterable<Sermon> list = _allSermons;
    if (_activeTab == _FilterTab.favorites) {
      list = list.where((s) => _favorites.contains(s.n));
    }
    if (_normalizedQuery.isNotEmpty) {
      list = list.where(
        (s) => ArabicNormalizer.normalize(s.title).contains(_normalizedQuery),
      );
    }
    return list.toList(growable: false);
  }

  Future<void> _toggleFavorite(int sermonNumber) async {
    setState(() {
      if (_favorites.contains(sermonNumber)) {
        _favorites.remove(sermonNumber);
      } else {
        _favorites.add(sermonNumber);
      }
    });
    await widget.prefs.saveFavorites(_favorites);
  }

  Future<void> _handleSaveTap(Sermon sermon) async {
    if (widget.audioFiles.isSaving(sermon.n)) return;

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text(AppConstants.saveStartedMessage),
          ),
        );
    }

    final result = await widget.audioFiles.saveToPhone(sermon);
    if (!mounted) return;

    final String message;
    switch (result) {
      case SaveResult.saved:
        message = AppConstants.saveCompleteMessage;
        break;
      case SaveResult.permissionNeeded:
        message = AppConstants.savePermissionMessage;
        break;
      case SaveResult.failed:
        message = AppConstants.saveErrorMessage;
        break;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _normalizedQuery = '';
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.audioController.errorMessage.removeListener(_onAudioError);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mergedListenable = Listenable.merge(<Listenable>[
      widget.audioController,
      widget.audioFiles,
    ]);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppConstants.bgFallback,
      drawer: const AppDrawer(),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            AppConstants.bgAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: AppConstants.bgFallback),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: mergedListenable,
              builder: (context, _) {
                final hasPlayer = widget.audioController.currentSermon != null;
                final favChipLabel = _favorites.isEmpty
                    ? AppConstants.chipFavorites
                    : '${AppConstants.chipFavorites} (${_favorites.length})';

                return Column(
                  children: <Widget>[
                    TopSearchBar(
                      isSearching: _isSearching,
                      searchController: _searchController,
                      onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
                      onSearchToggle: _toggleSearch,
                      onSearchChanged: (value) {
                        setState(() {
                          _normalizedQuery = ArabicNormalizer.normalize(value);
                        });
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: <Widget>[
                          _FilterChipButton(
                            label: AppConstants.chipAll,
                            selected: _activeTab == _FilterTab.all,
                            onTap: () =>
                                setState(() => _activeTab = _FilterTab.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipButton(
                            label: favChipLabel,
                            selected: _activeTab == _FilterTab.favorites,
                            onTap: () => setState(
                              () => _activeTab = _FilterTab.favorites,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: _buildBody()),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) {
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.25),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                            child: FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                          );
                        },
                        child: hasPlayer
                            ? BottomPlayerPanel(
                                key: const ValueKey<String>('player'),
                                audioController: widget.audioController,
                                audioFiles: widget.audioFiles,
                                isFavorite: _favorites.contains(
                                  widget.audioController.currentSermon!.n,
                                ),
                                onToggleFavorite: () => _toggleFavorite(
                                  widget.audioController.currentSermon!.n,
                                ),
                                onSaveTap: () => _handleSaveTap(
                                  widget.audioController.currentSermon!,
                                ),
                              )
                            : const SizedBox.shrink(
                                key: ValueKey<String>('no_player'),
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final sermons = _filteredSermons;
    if (sermons.isEmpty) {
      final msg = _normalizedQuery.isNotEmpty
          ? AppConstants.noSearchResultsMessage
          : AppConstants.noFavoritesMessage;
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            msg,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
        ),
      );
    }

    final playingId = widget.audioController.currentSermon?.n;
    final isCurrentlyPlaying = widget.audioController.isPlaying;

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      itemCount: sermons.length,
      itemBuilder: (context, index) {
        final sermon = sermons[index];
        final isSelected = playingId == sermon.n;
        return SermonCard(
          sermon: sermon,
          isSelected: isSelected,
          isPlaying: isSelected && isCurrentlyPlaying,
          isFavorite: _favorites.contains(sermon.n),
          isSaving: widget.audioFiles.isSaving(sermon.n),
          wasSaved: widget.audioFiles.wasSaved(sermon.n),
          onTap: () {
            widget.audioController.updateQueue(_allSermons);
            widget.audioController.playSermon(sermon);
          },
          onFavoriteTap: () => _toggleFavorite(sermon.n),
          onSaveTap: () => _handleSaveTap(sermon),
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected
            ? AppConstants.maroon
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppConstants.maroon : AppConstants.mintBorder,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: selected
                ? const Color(0x338B1E2B)
                : const Color(0x16000000),
            blurRadius: selected ? 6 : 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
