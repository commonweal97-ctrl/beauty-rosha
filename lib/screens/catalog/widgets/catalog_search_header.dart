import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/search_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Catalog top header: search bar + sort/filters (visible on results).
///
/// Pure UI: state (hadResultsBeforeFocus, isSearchActive) stays in
/// CatalogScreen, passed via callbacks.
class CatalogSearchHeader extends StatelessWidget {
  /// Creates a [CatalogSearchHeader].
  const CatalogSearchHeader({
    required this.topPadding,
    required this.headerHeight,
    required this.isResults,
    required this.onBack,
    required this.onSort,
    required this.onFilters,
    required this.onFocus,
    required this.onCancel,
    super.key,
  });

  /// Top safe-area padding (MediaQuery.padding.top).
  final double topPadding;

  /// Header height (depends on whether results are shown).
  final double headerHeight;

  /// Whether search results are currently shown.
  final bool isResults;

  /// Called when back arrow tapped (from results -> hints).
  final VoidCallback onBack;

  /// Called when sort button tapped.
  final VoidCallback onSort;

  /// Called when filters button tapped.
  final VoidCallback onFilters;

  /// Called when search bar gains focus.
  final VoidCallback onFocus;

  /// Called when cancel tapped.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      height: topPadding + headerHeight,
      decoration: BoxDecoration(color: context.colors.brand),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: isResults
                  ? Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: onBack,
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(
                            Icons.swap_vert,
                            color: Colors.white,
                          ),
                          onPressed: onSort,
                        ),
                        IconButton(
                          icon: const Icon(Icons.tune, color: Colors.white),
                          onPressed: onFilters,
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: AppSearchBar(
                showCancel: !isResults,
                onFocus: onFocus,
                onCancel: onCancel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
