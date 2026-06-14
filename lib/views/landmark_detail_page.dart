import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/landmark_controller.dart';
import '../models/landmark.dart';
import '../theme/app_theme.dart';
import 'landmark_social_section.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class LandmarkDetailPage extends StatefulWidget {
  final Landmark landmark;
  final VoidCallback? onShowOnMap;

  const LandmarkDetailPage({
    super.key,
    required this.landmark,
    this.onShowOnMap,
  });

  @override
  State<LandmarkDetailPage> createState() => _LandmarkDetailPageState();
}

class _LandmarkDetailPageState extends State<LandmarkDetailPage> {
  late final PageController _imagePageController;
  int _currentImageIndex = 0;
  bool _hasScheduledPhotoLoad = false;

  Landmark get landmark => widget.landmark;
  VoidCallback? get onShowOnMap => widget.onShowOnMap;

  @override
  void initState() {
    super.initState();
    _imagePageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasScheduledPhotoLoad) return;
      _hasScheduledPhotoLoad = true;
      _loadGooglePhotos();
    });
  }

  void _loadGooglePhotos() {
    final controller = Provider.of<LandmarkController>(context, listen: false);
    controller.fetchGooglePhotoForLandmark(landmark);
  }

  @override
  void dispose() {
    _imagePageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<LandmarkController>(context);
    final isEn = controller.isEnglish;
    final userLocation = controller.userLocation;
    final distance = userLocation == null
        ? null
        : landmark.coordinate.distanceTo(userLocation);
    final imageUrls = controller.imageUrlsFor(landmark);
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: themeColors.surface,
            foregroundColor: themeColors.onSurface,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: _imagePageController,
                    itemCount: imageUrls.isEmpty ? 1 : imageUrls.length,
                    onPageChanged: (index) {
                      setState(() => _currentImageIndex = index);
                    },
                    itemBuilder: (context, index) {
                      if (imageUrls.isEmpty) {
                        return _buildImagePlaceholder(context, isEn);
                      }
                      return GestureDetector(
                        onTap: () => _openFullscreenGallery(
                          context,
                          imageUrls,
                          index,
                          isEn,
                        ),
                        child: Image.network(
                          imageUrls[index],
                          headers: const {
                            'User-Agent':
                                'SacMauVietNamFlutter/1.0 (learning project)',
                          },
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            controller.markImageUrlFailed(imageUrls[index]);
                            controller.fetchGooglePhotoForLandmark(landmark);
                            return _buildImagePlaceholder(context, isEn);
                          },
                        ),
                      );
                    },
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.68, 1.0],
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x33000000),
                        ],
                      ),
                    ),
                  ),
                  if (imageUrls.length > 1)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: _buildImageDots(context, imageUrls.length),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailHeader(context, isEn),
                  const SizedBox(height: 12),
                  _buildExternalActions(context),
                  const SizedBox(height: 14),
                  _buildPhotoStrip(context, imageUrls, isEn),
                  const SizedBox(height: 18),
                  _buildMetaRow(context, isEn, distance),
                  const SizedBox(height: 18),
                  Text(
                    landmark.getDescription(isEn),
                    style: TextStyle(
                      color: themeColors.onSurfaceMuted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildInfoTile(
                    context: context,
                    icon: Icons.place,
                    title: isEn ? 'Address' : 'Địa chỉ',
                    value: landmark.getAddress(isEn),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoTile(
                    context: context,
                    icon: Icons.category,
                    title: isEn ? 'Category' : 'Loại địa danh',
                    value: isEn
                        ? landmark.category.nameEn
                        : landmark.category.nameVi,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    isEn ? 'Highlights' : 'Điểm nổi bật',
                    style: TextStyle(
                      color: themeColors.onSurface,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...landmark
                      .getHighlights(isEn)
                      .map((text) => _buildHighlight(context, text)),
                  if (int.tryParse(landmark.id) != null) ...[
                    const SizedBox(height: 22),
                    LandmarkSocialSection(landmarkId: int.parse(landmark.id)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      controller.selectLandmark(landmark);
                      Navigator.of(context).pop();
                      onShowOnMap?.call();
                    },
                    icon: const Icon(Icons.map),
                    label: Text(isEn ? 'Show on map' : 'Xem bản đồ'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExternalActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _share,
            icon: const Icon(Icons.share_outlined),
            label: const Text('Chia sẻ'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _openExternalMap,
            icon: const Icon(Icons.open_in_new),
            label: const Text('Mở bản đồ'),
          ),
        ),
      ],
    );
  }

  Future<void> _share() async {
    final lat = landmark.coordinate.latitude;
    final lng = landmark.coordinate.longitude;
    final text =
        '${landmark.nameVi}\n${landmark.addressVi}\nhttps://www.google.com/maps/search/?api=1&query=$lat,$lng';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _openExternalMap() async {
    final lat = landmark.coordinate.latitude;
    final lng = landmark.coordinate.longitude;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được ứng dụng bản đồ.')),
      );
    }
  }

  Widget _buildImagePlaceholder(BuildContext context, bool isEn) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Container(
      color: themeColors.surfaceAlt,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Text(
        landmark.getName(isEn),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: themeColors.onSurface,
          fontSize: 28,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildImageDots(BuildContext context, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final active = index == _currentImageIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: active ? 20 : 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.white.withOpacity(0.45),
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }

  Widget _buildPhotoStrip(
    BuildContext context,
    List<String> imageUrls,
    bool isEn,
  ) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    if (imageUrls.length < 2) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.photo_library, color: themeColors.accent, size: 18),
            const SizedBox(width: 6),
            Text(
              isEn ? 'Photo gallery' : 'Thư viện ảnh',
              style: TextStyle(
                color: themeColors.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              '${_currentImageIndex + 1}/${imageUrls.length}',
              style: TextStyle(
                color: themeColors.onSurfaceMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imageUrls.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final selected = index == _currentImageIndex;
              return InkWell(
                onTap: () {
                  _imagePageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                  );
                },
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: selected ? 104 : 92,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? themeColors.accent
                          : themeColors.outline,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    imageUrls[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: themeColors.surfaceAlt,
                      child: Icon(
                        Icons.image,
                        color: themeColors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openFullscreenGallery(
    BuildContext context,
    List<String> imageUrls,
    int initialIndex,
    bool isEn,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => _FullscreenGallery(
          title: landmark.getName(isEn),
          imageUrls: imageUrls,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  Widget _buildDetailHeader(BuildContext context, bool isEn) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.primary.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.12,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: themeColors.outline),
          ),
          child: Text(
            isEn ? landmark.category.nameEn : landmark.category.nameVi,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colorScheme.primary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          landmark.getName(isEn),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: themeColors.onSurface,
            fontSize: 30,
            height: 1.05,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.place, color: themeColors.accent, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                landmark.getLocation(isEn),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: themeColors.onSurfaceMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetaRow(BuildContext context, bool isEn, double? distance) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        _buildMetric(
          context: context,
          icon: Icons.star,
          value: landmark.raterCount > 0
              ? landmark.rating.toStringAsFixed(1)
              : (isEn ? 'None' : 'Chưa có'),
          label: isEn
              ? '${landmark.raterCount} ratings'
              : '${landmark.raterCount} đánh giá',
          color: themeColors.accent,
        ),
        if (distance != null) ...[
          const SizedBox(width: 10),
          _buildMetric(
            context: context,
            icon: Icons.route,
            value: '${distance.toStringAsFixed(1)} km',
            label: isEn ? 'from you' : 'từ bạn',
            color: colorScheme.secondary,
          ),
        ],
      ],
    );
  }

  Widget _buildMetric({
    required BuildContext context,
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: themeColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: themeColors.outline),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      color: themeColors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: themeColors.onSurfaceMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
  }) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: themeColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: themeColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: themeColors.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: themeColors.onSurfaceMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(color: themeColors.onSurface, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlight(BuildContext context, String text) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, color: colorScheme.secondary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: themeColors.onSurfaceMuted, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullscreenGallery extends StatefulWidget {
  final String title;
  final List<String> imageUrls;
  final int initialIndex;

  const _FullscreenGallery({
    required this.title,
    required this.imageUrls,
    required this.initialIndex,
  });

  @override
  State<_FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<_FullscreenGallery> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_index + 1}/${widget.imageUrls.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.imageUrls.length,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: Image.network(
                widget.imageUrls[index],
                headers: const {
                  'User-Agent': 'SacMauVietNamFlutter/1.0 (learning project)',
                },
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.image_not_supported,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
