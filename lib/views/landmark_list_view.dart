import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/landmark_controller.dart';
import '../models/landmark.dart';
import '../theme/app_theme.dart';

class LandmarkListView extends StatelessWidget {
  final bool recommendedOnly;
  final bool showFilters;
  final void Function(Landmark landmark)? onOpenDetail;

  const LandmarkListView({
    super.key,
    this.recommendedOnly = false,
    this.showFilters = true,
    this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<LandmarkController>(context);
    final isEn = controller.isEnglish;
    if (!recommendedOnly && controller.apiStatus == ApiStatus.error) {
      return _ApiUnavailableState(controller: controller, isEn: isEn);
    }

    final landmarks = recommendedOnly
        ? controller.recommendedLandmarks
        : controller.discoverVisibleLandmarks;
    final userLoc = controller.userLocation;

    return Column(
      children: [
        if (showFilters)
          SizedBox(
            height: 54,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              scrollDirection: Axis.horizontal,
              children: [
                _buildCategoryChip(
                  context: context,
                  title: isEn ? 'All places' : 'Tất cả',
                  isSelected: controller.selectedCategory == null,
                  onSelected: () => controller.setCategory(null),
                ),
                ...LandmarkCategory.values.map((category) {
                  return _buildCategoryChip(
                    context: context,
                    title: isEn ? category.nameEn : category.nameVi,
                    isSelected: controller.selectedCategory == category,
                    onSelected: () => controller.setCategory(category),
                  );
                }),
              ],
            ),
          ),
        Expanded(
          child: recommendedOnly
              ? _buildLinearList(
                  context: context,
                  controller: controller,
                  landmarks: landmarks,
                  userLoc: userLoc,
                  isEn: isEn,
                )
              : _buildDiscoveryFeed(
                  context: context,
                  controller: controller,
                  landmarks: landmarks,
                  userLoc: userLoc,
                  isEn: isEn,
                ),
        ),
      ],
    );
  }

  Widget _buildLinearList({
    required BuildContext context,
    required LandmarkController controller,
    required List<Landmark> landmarks,
    required Coordinate? userLoc,
    required bool isEn,
  }) {
    return landmarks.isEmpty
        ? _buildEmptyState(context, isEn, recommendedOnly)
        : ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            itemCount: landmarks.length,
            itemBuilder: (context, index) {
              final landmark = landmarks[index];
              final isSelected = controller.selectedLandmark?.id == landmark.id;
              final distance = userLoc == null
                  ? null
                  : landmark.coordinate.distanceTo(userLoc);

              return _LandmarkCard(
                landmark: landmark,
                imageUrl: controller.imageUrlFor(landmark),
                isEn: isEn,
                isSelected: isSelected,
                distance: distance,
                onTap: () {
                  controller.selectLandmark(landmark);
                  onOpenDetail?.call(landmark);
                },
                onImageMissing: () {
                  controller.markImageUrlFailed(
                    controller.imageUrlFor(landmark),
                  );
                  controller.fetchGooglePhotoForLandmark(landmark);
                },
              );
            },
          );
  }

  Widget _buildDiscoveryFeed({
    required BuildContext context,
    required LandmarkController controller,
    required List<Landmark> landmarks,
    required Coordinate? userLoc,
    required bool isEn,
  }) {
    if (landmarks.isEmpty) {
      return recommendedOnly
          ? _buildEmptyState(context, isEn, recommendedOnly)
          : const SizedBox.expand();
    }

    final isSearching = controller.isSearching;
    final topItems = isSearching
        ? <Landmark>[]
        : (controller.featuredLandmarks.isNotEmpty
              ? controller.featuredLandmarks
              : landmarks.take(5).toList());
    final gridItems = isSearching ? landmarks : landmarks.skip(5).toList();
    final gridRows = (gridItems.length / 2).ceil();
    final leadingItems = isSearching ? 1 : 2;

    return NotificationListener<ScrollNotification>(
      onNotification: (_) => false,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
        itemCount: leadingItems + gridRows + 1,
        itemBuilder: (context, index) {
          if (!isSearching && index == 0) {
            return _DiscoveryHeader(
              topItems: topItems,
              controller: controller,
              isEn: isEn,
              onOpenDetail: onOpenDetail,
            );
          }

          if (isSearching && index == 0) {
            return _SectionTitle(
              title: isEn ? 'Search results' : 'Kết quả tìm kiếm',
              subtitle: isEn
                  ? '${landmarks.length} matching destinations'
                  : '${landmarks.length} địa danh phù hợp',
            );
          }

          if (!isSearching && index == 1) {
            return _SectionTitle(
              title: isEn ? 'All destinations' : 'Tất cả địa danh',
              subtitle: isEn
                  ? 'Browse curated places across Vietnam'
                  : 'Duyệt các điểm đến nổi bật trên Việt Nam',
            );
          }

          final rowIndex = index - leadingItems;
          if (rowIndex >= gridRows) {
            return _buildPaginationFooter(context, isEn, controller);
          }

          final leftIndex = rowIndex * 2;
          final rightIndex = leftIndex + 1;
          final left = gridItems[leftIndex];
          final right = rightIndex < gridItems.length
              ? gridItems[rightIndex]
              : null;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _DiscoveryTile(
                    landmark: left,
                    imageUrl: controller.imageUrlFor(left),
                    isEn: isEn,
                    distance: userLoc == null
                        ? null
                        : left.coordinate.distanceTo(userLoc),
                    isSelected: controller.selectedLandmark?.id == left.id,
                    onTap: () {
                      controller.selectLandmark(left);
                      onOpenDetail?.call(left);
                    },
                    onImageMissing: () {
                      controller.markImageUrlFailed(
                        controller.imageUrlFor(left),
                      );
                      controller.fetchGooglePhotoForLandmark(left);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: right == null
                      ? const SizedBox.shrink()
                      : _DiscoveryTile(
                          landmark: right,
                          imageUrl: controller.imageUrlFor(right),
                          isEn: isEn,
                          distance: userLoc == null
                              ? null
                              : right.coordinate.distanceTo(userLoc),
                          isSelected:
                              controller.selectedLandmark?.id == right.id,
                          onTap: () {
                            controller.selectLandmark(right);
                            onOpenDetail?.call(right);
                          },
                          onImageMissing: () {
                            controller.markImageUrlFailed(
                              controller.imageUrlFor(right),
                            );
                            controller.fetchGooglePhotoForLandmark(right);
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryChip({
    required BuildContext context,
    required String title,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(title),
        selected: isSelected,
        onSelected: (_) => onSelected(),
        selectedColor: colorScheme.primary,
        checkmarkColor: Colors.white,
        backgroundColor: themeColors.surfaceAlt,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : themeColors.onSurfaceMuted,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSelected ? themeColors.accent : themeColors.outline,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    bool isEn,
    bool recommendedOnly,
  ) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.beach_access,
              size: 48,
              color: themeColors.onSurfaceMuted.withOpacity(0.45),
            ),
            const SizedBox(height: 10),
            Text(
              recommendedOnly
                  ? (isEn
                        ? 'Choose or allow your location to see nearby suggestions.'
                        : 'Chọn hoặc cấp quyền vị trí để xem gợi ý gần bạn.')
                  : (isEn
                        ? 'No landmarks matched your search.'
                        : 'Không có địa điểm phù hợp với tìm kiếm.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: themeColors.onSurfaceMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationFooter(
    BuildContext context,
    bool isEn,
    LandmarkController controller,
  ) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final isLoading = controller.isLoadingMoreDiscover;
    final hasMore = controller.hasMoreDiscover;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: hasMore
            ? FilledButton.icon(
                onPressed: isLoading
                    ? null
                    : controller.loadMoreDiscoverLandmarks,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more),
                label: Text(
                  isLoading
                      ? (isEn ? 'Loading...' : 'Đang tải...')
                      : (isEn ? 'Load more destinations' : 'Tải thêm địa danh'),
                ),
              )
            : Text(
                isEn ? 'All destinations loaded' : 'Đã hiển thị tất cả',
                style: TextStyle(
                  color: themeColors.onSurfaceMuted.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
      ),
    );
  }
}

class _ApiUnavailableState extends StatelessWidget {
  const _ApiUnavailableState({required this.controller, required this.isEn});

  final LandmarkController controller;
  final bool isEn;

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 54,
              color: themeColors.onSurfaceMuted.withOpacity(0.75),
            ),
            const SizedBox(height: 14),
            Text(
              isEn
                  ? 'Cannot connect to DiaDanh API'
                  : 'Không kết nối được API địa danh',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: themeColors.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              controller.apiErrorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: themeColors.onSurfaceMuted,
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: controller.refreshDiaDanhFromApi,
              icon: const Icon(Icons.refresh),
              label: Text(isEn ? 'Try again' : 'Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscoveryHeader extends StatelessWidget {
  final List<Landmark> topItems;
  final LandmarkController controller;
  final bool isEn;
  final void Function(Landmark landmark)? onOpenDetail;

  const _DiscoveryHeader({
    required this.topItems,
    required this.controller,
    required this.isEn,
    required this.onOpenDetail,
  });

  Landmark get hero => topItems.first;
  List<Landmark> get featured => const [];

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: isEn ? 'Top 5 destinations' : 'Top 5 địa danh',
          subtitle: isEn
              ? 'Swipe through the most relevant places right now'
              : 'Vuốt qua các địa điểm nổi bật nhất hiện tại',
        ),
        _TopFiveCarousel(
          landmarks: topItems,
          controller: controller,
          isEn: isEn,
          onOpenDetail: onOpenDetail,
        ),
        if (featured.isNotEmpty) ...[
          const SizedBox(height: 18),
          _SectionTitle(
            title: isEn ? 'Featured today' : 'Nổi bật hôm nay',
            subtitle: isEn
                ? 'Hand-picked routes and places to start with'
                : 'Các điểm đến đáng chú ý để bắt đầu khám phá',
          ),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: featured.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final landmark = featured[index];
                return SizedBox(
                  width: 174,
                  child: _FeaturedDestinationCard(
                    landmark: landmark,
                    imageUrl: controller.imageUrlFor(landmark),
                    isEn: isEn,
                    onTap: () {
                      controller.selectLandmark(landmark);
                      onOpenDetail?.call(landmark);
                    },
                    onImageMissing: () =>
                        controller.fetchGooglePhotoForLandmark(landmark),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _TopFiveCarousel extends StatefulWidget {
  final List<Landmark> landmarks;
  final LandmarkController controller;
  final bool isEn;
  final void Function(Landmark landmark)? onOpenDetail;

  const _TopFiveCarousel({
    required this.landmarks,
    required this.controller,
    required this.isEn,
    required this.onOpenDetail,
  });

  @override
  State<_TopFiveCarousel> createState() => _TopFiveCarouselState();
}

class _TopFiveCarouselState extends State<_TopFiveCarousel> {
  late final PageController _pageController;
  Timer? _timer;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(covariant _TopFiveCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.landmarks.map((item) => item.id).join('|');
    final newIds = widget.landmarks.map((item) => item.id).join('|');

    if (oldIds != newIds) {
      _pageIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      _startAutoSlide();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _timer?.cancel();
    if (widget.landmarks.length < 2) return;

    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients || !mounted) return;
      final next = (_pageIndex + 1) % widget.landmarks.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.landmarks.isEmpty) return const SizedBox.shrink();
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Column(
      children: [
        SizedBox(
          height: 238,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.landmarks.length,
            onPageChanged: (index) => setState(() => _pageIndex = index),
            itemBuilder: (context, index) {
              final landmark = widget.landmarks[index];
              return _HeroDestinationCard(
                landmark: landmark,
                imageUrl: widget.controller.imageUrlFor(landmark),
                isEn: widget.isEn,
                onTap: () {
                  widget.controller.selectLandmark(landmark);
                  widget.onOpenDetail?.call(landmark);
                },
                onImageMissing: () =>
                    widget.controller.fetchGooglePhotoForLandmark(landmark),
              );
            },
          ),
        ),
        if (widget.landmarks.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.landmarks.length, (index) {
              final active = index == _pageIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: active ? 18 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: active
                      ? themeColors.accent
                      : themeColors.onSurfaceMuted.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(99),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: themeColors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(color: themeColors.onSurfaceMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _HeroDestinationCard extends StatelessWidget {
  final Landmark landmark;
  final String imageUrl;
  final bool isEn;
  final VoidCallback onTap;
  final VoidCallback onImageMissing;

  const _HeroDestinationCard({
    required this.landmark,
    required this.imageUrl,
    required this.isEn,
    required this.onTap,
    required this.onImageMissing,
  });

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 238,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _NetworkCoverImage(
                imageUrl: imageUrl,
                onImageMissing: onImageMissing,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xDD08110D)],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CategoryPill(category: landmark.category, isEn: isEn),
                    const SizedBox(height: 10),
                    Text(
                      landmark.getName(isEn),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        height: 1.04,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.place,
                          color: Colors.white70,
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            landmark.getLocation(isEn),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(Icons.star, color: themeColors.accent, size: 16),
                        const SizedBox(width: 3),
                        Text(
                          landmark.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedDestinationCard extends StatelessWidget {
  final Landmark landmark;
  final String imageUrl;
  final bool isEn;
  final VoidCallback onTap;
  final VoidCallback onImageMissing;

  const _FeaturedDestinationCard({
    required this.landmark,
    required this.imageUrl,
    required this.isEn,
    required this.onTap,
    required this.onImageMissing,
  });

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: themeColors.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: themeColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 112,
              width: double.infinity,
              child: _NetworkCoverImage(
                imageUrl: imageUrl,
                onImageMissing: onImageMissing,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    landmark.getName(isEn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: themeColors.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    landmark.getLocation(isEn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: themeColors.onSurfaceMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _CategoryPill(category: landmark.category, isEn: isEn),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscoveryTile extends StatelessWidget {
  final Landmark landmark;
  final String imageUrl;
  final bool isEn;
  final bool isSelected;
  final double? distance;
  final VoidCallback onTap;
  final VoidCallback onImageMissing;

  const _DiscoveryTile({
    required this.landmark,
    required this.imageUrl,
    required this.isEn,
    required this.isSelected,
    required this.distance,
    required this.onTap,
    required this.onImageMissing,
  });

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? themeColors.selectedSurface
              : themeColors.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? themeColors.accent : themeColors.outline,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.55,
              child: _NetworkCoverImage(
                imageUrl: imageUrl,
                onImageMissing: onImageMissing,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    landmark.getName(isEn),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: themeColors.onSurface,
                      fontSize: 12,
                      height: 1.12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.place,
                        color: themeColors.onSurfaceMuted.withOpacity(0.75),
                        size: 12,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          landmark.getLocation(isEn),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: themeColors.onSurfaceMuted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.star, color: themeColors.accent, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        landmark.rating.toStringAsFixed(1),
                        style: TextStyle(
                          color: themeColors.onSurface,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (distance != null) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.near_me,
                          color: colorScheme.secondary,
                          size: 13,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            '${distance!.toStringAsFixed(1)} km',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colorScheme.secondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetworkCoverImage extends StatelessWidget {
  final String imageUrl;
  final VoidCallback onImageMissing;

  const _NetworkCoverImage({
    required this.imageUrl,
    required this.onImageMissing,
  });

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    if (imageUrl.isEmpty) {
      return Container(
        color: themeColors.surfaceAlt,
        child: Icon(
          Icons.image_not_supported_outlined,
          color: themeColors.onSurfaceMuted.withOpacity(0.45),
        ),
      );
    }

    return Image.network(
      imageUrl,
      headers: const {
        'User-Agent': 'SacMauVietNamFlutter/1.0 (learning project)',
      },
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        onImageMissing();
        return Container(
          color: themeColors.surfaceAlt,
          child: Icon(
            Icons.image,
            color: themeColors.onSurfaceMuted.withOpacity(0.45),
          ),
        );
      },
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final LandmarkCategory category;
  final bool isEn;

  const _CategoryPill({required this.category, required this.isEn});

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _categoryColor(context, category),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: themeColors.outline),
      ),
      child: Text(
        isEn ? category.nameEn : category.nameVi,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Color _categoryColor(BuildContext context, LandmarkCategory category) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return switch (category) {
      LandmarkCategory.heritage => themeColors.accent,
      LandmarkCategory.nature => colorScheme.primary,
      LandmarkCategory.cuisine => Color.lerp(
        colorScheme.error,
        themeColors.accent,
        0.25,
      )!,
      LandmarkCategory.culture => colorScheme.secondary,
    };
  }
}

class _LandmarkCard extends StatelessWidget {
  final Landmark landmark;
  final String imageUrl;
  final bool isEn;
  final bool isSelected;
  final double? distance;
  final VoidCallback onTap;
  final VoidCallback onImageMissing;

  const _LandmarkCard({
    required this.landmark,
    required this.imageUrl,
    required this.isEn,
    required this.isSelected,
    required this.distance,
    required this.onTap,
    required this.onImageMissing,
  });

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isSelected ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? themeColors.accent : themeColors.outline,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      color: isSelected ? themeColors.selectedSurface : themeColors.surfaceAlt,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildImage(context),
              const SizedBox(width: 12),
              Expanded(child: _buildContent(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage(BuildContext context) {
    if (imageUrl.isEmpty) return _buildPlaceholderImage(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: [
          Image.network(
            imageUrl,
            headers: const {
              'User-Agent': 'SacMauVietNamFlutter/1.0 (learning project)',
            },
            width: 90,
            height: 90,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              onImageMissing();
              return _buildPlaceholderImage(context);
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              color: _getCategoryColor(context, landmark.category),
              child: Text(
                (isEn ? landmark.category.nameEn : landmark.category.nameVi)
                    .characters
                    .take(4)
                    .toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage(BuildContext context) {
    return Container(
      width: 90,
      height: 90,
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _getCategoryColor(context, landmark.category).withOpacity(0.28),
      ),
      child: Text(
        landmark.getName(isEn),
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                landmark.getName(isEn),
                style: TextStyle(
                  color: themeColors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (landmark.raterCount > 0) ...[
              Icon(Icons.star, color: themeColors.accent, size: 14),
              const SizedBox(width: 2),
              Text(
                landmark.rating.toStringAsFixed(1),
                style: TextStyle(
                  color: themeColors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ] else
              Text(
                isEn ? 'No reviews' : 'Chưa có đánh giá',
                style: TextStyle(
                  color: themeColors.onSurfaceMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${landmark.getLocation(isEn)} • ${landmark.getAddress(isEn)}',
          style: TextStyle(color: themeColors.onSurfaceMuted, fontSize: 11),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Text(
          landmark.getDescription(isEn),
          style: TextStyle(
            color: themeColors.onSurfaceMuted.withOpacity(0.82),
            fontSize: 11,
            height: 1.3,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (distance != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.directions_run,
                color: colorScheme.secondary,
                size: 12,
              ),
              const SizedBox(width: 4),
              Text(
                isEn
                    ? 'Distance: ${distance!.toStringAsFixed(1)} km'
                    : 'Cách vị trí: ${distance!.toStringAsFixed(1)} km',
                style: TextStyle(
                  color: colorScheme.secondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Color _getCategoryColor(BuildContext context, LandmarkCategory category) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return switch (category) {
      LandmarkCategory.heritage => themeColors.accent,
      LandmarkCategory.nature => colorScheme.primary,
      LandmarkCategory.cuisine => Color.lerp(
        colorScheme.error,
        themeColors.accent,
        0.25,
      )!,
      LandmarkCategory.culture => colorScheme.secondary,
    };
  }
}
