import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/api_models.dart';
import '../models/landmark.dart';
import '../services/api_client.dart';
import '../services/dia_danh_api_service.dart';
import '../services/google_places_cache_db.dart';
import '../services/tim_kiem_api_service.dart';
import '../theme/app_theme.dart';
import '../utils/search_matcher.dart';

enum ApiStatus { idle, loading, success, error }

class LandmarkController extends ChangeNotifier {
  static const bool imagesEnabled = true;

  LandmarkController({ApiClient? apiClient})
    : _diaDanhApi = DiaDanhApiService(apiClient ?? ApiClient()),
      _timKiemApi = TimKiemApiService(apiClient ?? ApiClient()) {
    Future.microtask(() async {
      await _loadPalette();
      await _loadFilterOptions();
      await refreshDiaDanhFromApi();
    });
  }

  static const String _paletteKey = 'app_palette_id';

  final DiaDanhApiService _diaDanhApi;
  final TimKiemApiService _timKiemApi;
  List<ProvinceDto> _provinces = [];
  List<CategoryDto> _categories = [];
  List<ProvinceDto> get provinces => _provinces;
  List<CategoryDto> get categories => _categories;
  int? _provinceFilter;
  int? _categoryFilter;
  String _sortFilter = 'moi-nhat';
  int? get provinceFilter => _provinceFilter;
  int? get categoryFilter => _categoryFilter;
  String get sortFilter => _sortFilter;
  int get activeFilterCount =>
      (_provinceFilter == null ? 0 : 1) +
      (_categoryFilter == null ? 0 : 1) +
      (_sortFilter == 'moi-nhat' ? 0 : 1);

  static const String _webServicesApiKey = String.fromEnvironment(
    'GOOGLE_WEB_SERVICES_API_KEY',
  );
  bool get _hasWebServicesApiKey => _webServicesApiKey.isNotEmpty;

  bool _isEnglish = false;
  bool get isEnglish => _isEnglish;

  AppPalette _palette = AppPalettes.forestDark;
  AppPalette get palette => _palette;
  Color get seedColor => _palette.seed;

  Future<void> _loadPalette() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_paletteKey);
      if (id == null) return;
      _palette = AppPalettes.byId(id);
      notifyListeners();
    } catch (_) {
      // Keep the default palette if the native channel is unavailable.
    }
  }

  void updatePalette(AppPalette palette) {
    _palette = palette;
    _logAction('Updated app theme color.', 'Theme');
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(_paletteKey, palette.id))
        .catchError((_) => false);
  }

  LandmarkCategory? _selectedCategory;
  LandmarkCategory? get selectedCategory => _selectedCategory;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;
  String get normalizedSearchQuery => normalizeSearchText(_searchQuery);
  bool get isSearching => normalizedSearchQuery.isNotEmpty;

  List<Landmark> _searchResults = [];
  bool _isSearchLoading = false;
  bool get isSearchLoading => _isSearchLoading;
  Timer? _searchDebounce;

  Landmark? _selectedLandmark;
  Landmark? get selectedLandmark => _selectedLandmark;

  int _discoverVisibleCount = 10;
  int get discoverVisibleCount => _discoverVisibleCount;
  static const int _diaDanhPageSize = 10;
  int _diaDanhPage = 0;
  int _diaDanhTotal = 0;
  bool _isLoadingMoreDiaDanh = false;

  final Map<String, Coordinate> simulatedLocations = {
    'Hồ Gươm, Hà Nội': Coordinate(latitude: 21.0285, longitude: 105.8542),
    'Cầu Rồng, Đà Nẵng': Coordinate(latitude: 16.0544, longitude: 108.2022),
    'Bến Bạch Đằng, TP. HCM': Coordinate(
      latitude: 10.7760,
      longitude: 106.6990,
    ),
  };

  String _userLocationName = '';
  String get userLocationName => _userLocationName;

  Coordinate? _userLocation;
  Coordinate? get userLocation => _userLocation;
  bool get hasUserLocation => _userLocation != null;

  final List<Landmark> _localLandmarks = _getPresetLandmarks();
  List<Landmark> _apiLandmarks = [];
  List<Landmark> _featuredLandmarks = [];
  List<Landmark> get featuredLandmarks => _featuredLandmarks;
  List<Landmark> _mapLandmarks = [];
  List<Landmark> get mapLandmarks => _mapLandmarks;
  List<Landmark> _nearbyLandmarks = [];
  bool _isLoadingMapLandmarks = false;
  bool get isLoadingMapLandmarks => _isLoadingMapLandmarks;
  String _mapErrorMessage = '';
  String get mapErrorMessage => _mapErrorMessage;
  final GooglePlacesCacheDb _placesCacheDb = GooglePlacesCacheDb();
  int _cachedGooglePlaceCount = 0;
  int get cachedGooglePlaceCount => _cachedGooglePlaceCount;

  final Map<String, List<String>> _googlePhotoUrls = {};
  final Map<String, List<String>> _backendPhotoUrls = {};
  final Map<String, String> _resolvedPlaceIds = {};
  final Set<String> _photoRequestsInFlight = {};
  final Set<String> _failedImageUrls = {};

  final List<String> _apiLogs = ['LOG CONSOLE TRACER INITIALIZED'];
  List<String> get apiLogs => _apiLogs;

  ApiStatus _apiStatus = ApiStatus.idle;
  ApiStatus get apiStatus => _apiStatus;

  String _apiErrorMessage = '';
  String get apiErrorMessage => _apiErrorMessage;
  String _apiStatusMessage = '';
  String get apiStatusMessage => _apiStatusMessage;

  bool _isDownloadingVietnamPlaces = false;
  bool get isDownloadingVietnamPlaces => _isDownloadingVietnamPlaces;

  bool _isLocating = false;
  bool get isLocating => _isLocating;

  bool _hasLocationPermission = false;
  bool get hasLocationPermission => _hasLocationPermission;

  String imageUrlFor(Landmark landmark) {
    if (!imagesEnabled) return '';
    final urls = imageUrlsFor(landmark);
    if (urls.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        fetchBackendImagesForLandmark(landmark);
      });
    }
    return urls.isEmpty ? '' : urls.first;
  }

  List<String> imageUrlsFor(Landmark landmark) {
    if (!imagesEnabled) return const [];
    final backendImages = _backendPhotoUrls[landmark.id] ?? const [];

    final urls = [landmark.imageUrl, ...backendImages]
        .where((url) => url.isNotEmpty && !_failedImageUrls.contains(url))
        .toSet()
        .toList();

    return urls;
  }

  void markImageUrlFailed(String url) {
    if (url.isEmpty || !_failedImageUrls.add(url)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  List<Landmark> get _matchingLandmarks {
    if (isSearching) {
      return _searchResults.where((landmark) {
        return _selectedCategory == null ||
            landmark.category == _selectedCategory;
      }).toList();
    }

    return _apiLandmarks.where((landmark) {
      return _selectedCategory == null ||
          landmark.category == _selectedCategory;
    }).toList();
  }

  Future<void> refreshDiaDanhFromApi() async {
    if (_isDownloadingVietnamPlaces) return;

    _isDownloadingVietnamPlaces = true;
    _diaDanhPage = 0;
    _diaDanhTotal = 0;
    _apiStatus = ApiStatus.loading;
    _apiErrorMessage = '';
    _apiStatusMessage = _isEnglish
        ? 'Loading destinations from API...'
        : 'Đang tải địa danh từ API...';
    notifyListeners();

    try {
      final page = await _diaDanhApi.getDiaDanhs(
        maTinh: _provinceFilter,
        maDanhMuc: _categoryFilter,
        sapXep: _sortFilter,
        page: 1,
        pageSize: _diaDanhPageSize,
      );
      final landmarks = page.data
          .map((item) => item.toLandmark(_diaDanhApi.fileBaseUrl))
          .toList();
      await _refreshFeaturedLandmarks();

      _apiLandmarks = landmarks;
      _diaDanhPage = page.page;
      _diaDanhTotal = page.total;
      _apiStatus = ApiStatus.success;
      _apiStatusMessage = _isEnglish
          ? 'Loaded ${landmarks.length} API destinations'
          : 'Đã tải ${landmarks.length} địa danh từ API';
      _discoverVisibleCount = 10;
      if (landmarks.isNotEmpty) _selectedLandmark = landmarks.first;
      _logAction(
        'Loaded ${landmarks.length} destinations from backend.',
        'DiaDanhAPI',
      );
    } catch (e) {
      _apiLandmarks = [];
      _featuredLandmarks = [];
      _selectedLandmark = null;
      _diaDanhPage = 0;
      _diaDanhTotal = 0;
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = _isEnglish
          ? 'Could not connect to DiaDanh API (${_diaDanhApi.baseUrl}): $e'
          : 'Không kết nối được API địa danh (${_diaDanhApi.baseUrl}): $e';
      _logAction(_apiErrorMessage, 'DiaDanhAPI');
    } finally {
      _isDownloadingVietnamPlaces = false;
      notifyListeners();
    }
  }

  Future<void> _refreshFeaturedLandmarks() async {
    try {
      final featured = await _timKiemApi.noiBat(take: 5);
      _featuredLandmarks = featured
          .map((item) => item.toLandmark(_diaDanhApi.fileBaseUrl))
          .toList();
    } catch (e) {
      _featuredLandmarks = [];
      _logAction('Could not load featured destinations: $e', 'TimKiemAPI');
    }
  }

  Future<void> _refreshNearbyLandmarks() async {
    final location = _userLocation;
    if (location == null) {
      _nearbyLandmarks = [];
      notifyListeners();
      return;
    }

    try {
      final nearby = await _timKiemApi.ganDay(
        viDo: location.latitude,
        kinhDo: location.longitude,
        take: 10,
      );
      _nearbyLandmarks = nearby
          .map((item) => item.toLandmark(_diaDanhApi.fileBaseUrl))
          .toList();
      _logAction(
        'Loaded ${_nearbyLandmarks.length} nearby destinations.',
        'TimKiemAPI',
      );
    } catch (e) {
      _nearbyLandmarks = [];
      _logAction('Could not load nearby destinations: $e', 'TimKiemAPI');
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadMoreDiaDanhFromApi() async {
    if (_isLoadingMoreDiaDanh || _apiLandmarks.length >= _diaDanhTotal) return;

    _isLoadingMoreDiaDanh = true;
    notifyListeners();

    try {
      final page = await _diaDanhApi.getDiaDanhs(
        maTinh: _provinceFilter,
        maDanhMuc: _categoryFilter,
        sapXep: _sortFilter,
        page: _diaDanhPage + 1,
        pageSize: _diaDanhPageSize,
      );
      final existingIds = _apiLandmarks.map((item) => item.id).toSet();
      final newLandmarks = page.data
          .map((item) => item.toLandmark(_diaDanhApi.fileBaseUrl))
          .where((item) => !existingIds.contains(item.id))
          .toList();

      _apiLandmarks = [..._apiLandmarks, ...newLandmarks];
      _diaDanhPage = page.page;
      _diaDanhTotal = page.total;
      _apiStatus = ApiStatus.success;
      _apiStatusMessage = _isEnglish
          ? 'Loaded ${_apiLandmarks.length}/$_diaDanhTotal destinations'
          : 'Đã tải ${_apiLandmarks.length}/$_diaDanhTotal địa danh';
      _logAction(
        'Loaded backend page $_diaDanhPage. Total loaded: ${_apiLandmarks.length}/$_diaDanhTotal.',
        'DiaDanhAPI',
      );
    } catch (e) {
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = _isEnglish
          ? 'Could not load more destinations: $e'
          : 'Không tải thêm được địa danh: $e';
      _logAction(_apiErrorMessage, 'DiaDanhAPI');
    } finally {
      _isLoadingMoreDiaDanh = false;
      notifyListeners();
    }
  }

  Future<void> _loadFilterOptions() async {
    try {
      final result = await Future.wait([
        _diaDanhApi.getProvinces(),
        _diaDanhApi.getCategories(),
      ]);
      _provinces = result[0] as List<ProvinceDto>;
      _categories = result[1] as List<CategoryDto>;
      notifyListeners();
    } catch (_) {
      // The destination list can still work if lookup endpoints are unavailable.
    }
  }

  Future<void> applyDiscoveryFilters({
    int? provinceId,
    int? categoryId,
    required String sort,
  }) async {
    _provinceFilter = provinceId;
    _categoryFilter = categoryId;
    _sortFilter = sort;
    await refreshDiaDanhFromApi();
  }

  Future<void> clearDiscoveryFilters() async {
    _provinceFilter = null;
    _categoryFilter = null;
    _sortFilter = 'moi-nhat';
    await refreshDiaDanhFromApi();
  }

  Future<void> loadMapLandmarksInBounds({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
  }) async {
    if (_isLoadingMapLandmarks) return;

    _isLoadingMapLandmarks = true;
    _mapErrorMessage = '';
    notifyListeners();

    try {
      final items = await _diaDanhApi.getDiaDanhsInBounds(
        minLat: minLat,
        maxLat: maxLat,
        minLng: minLng,
        maxLng: maxLng,
        take: 30,
      );
      _mapLandmarks = items
          .map((item) => item.toLandmark(_diaDanhApi.fileBaseUrl))
          .toList();
      final selected = _selectedLandmark;
      if (selected != null &&
          !_mapLandmarks.any((item) => item.id == selected.id)) {
        _mapLandmarks = [..._mapLandmarks, selected];
      }
      _logAction(
        'Loaded ${_mapLandmarks.length} landmarks for current map bounds.',
        'MapBounds',
      );
    } catch (e) {
      _mapErrorMessage = e.toString();
      _logAction('Could not load map bounds: $e', 'MapBounds');
    } finally {
      _isLoadingMapLandmarks = false;
      notifyListeners();
    }
  }

  Future<void> fetchBackendImagesForLandmark(Landmark landmark) async {
    if (!imagesEnabled) return;
    final id = int.tryParse(landmark.id);
    if (id == null || _backendPhotoUrls.containsKey(landmark.id)) return;
    if (!_photoRequestsInFlight.add(landmark.id)) return;

    try {
      final images = await _diaDanhApi.getHinhAnh(id);
      final urls = images
          .map(
            (item) => _absoluteUrl(_diaDanhApi.fileBaseUrl, item.duongDanAnh),
          )
          .where((url) => url.isNotEmpty)
          .toList();
      _backendPhotoUrls[landmark.id] = urls;
      if (urls.isNotEmpty) notifyListeners();
    } catch (e) {
      _logAction('Could not load backend images: $e', 'DiaDanhImages');
    } finally {
      _photoRequestsInFlight.remove(landmark.id);
    }
  }

  List<Landmark> get filteredLandmarks {
    final results = _matchingLandmarks;
    if (isSearching) {
      results.sort((a, b) {
        final rankCompare = _searchRank(a).compareTo(_searchRank(b));
        if (rankCompare != 0) return rankCompare;
        return getTrendingScore(b).compareTo(getTrendingScore(a));
      });
    } else {
      results.sort(
        (a, b) => getTrendingScore(b).compareTo(getTrendingScore(a)),
      );
    }
    return results;
  }

  List<Landmark> get discoverVisibleLandmarks {
    return filteredLandmarks;
  }

  bool get canLoadMoreDiscover {
    return !_isLoadingMoreDiaDanh && _apiLandmarks.length < _diaDanhTotal;
  }

  bool get isLoadingMoreDiscover => _isLoadingMoreDiaDanh;

  bool get hasMoreDiscover {
    return _apiLandmarks.length < _diaDanhTotal;
  }

  List<Landmark> get recommendedLandmarks {
    final location = _userLocation;
    if (location == null) return [];

    if (_nearbyLandmarks.isNotEmpty) {
      final nearby = _nearbyLandmarks.where((item) {
        return _selectedCategory == null ||
            item.category == _selectedCategory;
      }).toList();
      if (nearby.isNotEmpty) return nearby;
    }

    final list = _matchingLandmarks;
    list.sort(
      (a, b) => a.coordinate
          .distanceTo(location)
          .compareTo(b.coordinate.distanceTo(location)),
    );
    final nearby = list
        .where((item) => item.coordinate.distanceTo(location) < 250)
        .toList();
    return nearby.isEmpty && list.isNotEmpty ? [list.first] : nearby;
  }

  double getTrendingScore(Landmark landmark, [DateTime? date]) {
    final now = date ?? DateTime.now();
    return landmark.rating * log(landmark.raterCount + 1) +
        _seasonalCategoryBoost(landmark.category, now) +
        _nearbySoftBoost(landmark) +
        _weeklyRotationBoost(landmark.id, now);
  }

  void loadMoreDiscoverLandmarks() {
    if (!canLoadMoreDiscover) return;
    if (_apiLandmarks.isNotEmpty) {
      loadMoreDiaDanhFromApi();
      return;
    }

    _discoverVisibleCount += 10;
    _logAction(
      'Loaded more explore items. Visible count: $_discoverVisibleCount',
      'ExplorePagination',
    );
    notifyListeners();
  }

  void toggleLanguage() {
    _isEnglish = !_isEnglish;
    _logAction('Switched locale language. IsEnglish: $_isEnglish', 'Locale');
    notifyListeners();
  }

  void setCategory(LandmarkCategory? category) {
    _selectedCategory = category;
    _discoverVisibleCount = 10;
    _logAction('Switched category filter.', 'SearchFilter');
    notifyListeners();
  }

  void updateSearchQuery(String value) {
    _searchQuery = value.trim();
    _discoverVisibleCount = 10;
    _searchDebounce?.cancel();
    if (_searchQuery.isEmpty) {
      _searchResults = [];
      _isSearchLoading = false;
      notifyListeners();
      return;
    }
    notifyListeners();
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      _performServerSearch,
    );
  }

  Future<void> _performServerSearch() async {
    final query = _searchQuery;
    if (query.isEmpty) return;

    _isSearchLoading = true;
    notifyListeners();

    try {
      final page = await _diaDanhApi.getDiaDanhs(
        keyword: query,
        pageSize: 50,
      );
      if (_searchQuery != query) return;
      _searchResults = page.data
          .map((item) => item.toLandmark(_diaDanhApi.fileBaseUrl))
          .toList();
      _logAction(
        'Searched destinations for "$query": ${_searchResults.length} results.',
        'DiaDanhAPI',
      );
    } catch (e) {
      if (_searchQuery != query) return;
      _searchResults = [];
      _logAction('Search failed for "$query": $e', 'DiaDanhAPI');
    } finally {
      if (_searchQuery == query) _isSearchLoading = false;
      notifyListeners();
    }
  }

  int _searchRank(Landmark landmark) {
    final query = normalizedSearchQuery;
    if (query.isEmpty) return 0;

    final nameVi = normalizeSearchText(landmark.nameVi);
    final nameEn = normalizeSearchText(landmark.nameEn);
    final locationVi = normalizeSearchText(landmark.locationVi);
    final locationEn = normalizeSearchText(landmark.locationEn);
    final compactQuery = query.replaceAll(' ', '');
    final compactNameVi = nameVi.replaceAll(' ', '');
    final compactNameEn = nameEn.replaceAll(' ', '');

    if (nameVi == query || nameEn == query) return 0;
    if (compactNameVi == compactQuery || compactNameEn == compactQuery)
      return 0;
    if (nameVi.startsWith(query) || nameEn.startsWith(query)) return 1;
    if (compactNameVi.startsWith(compactQuery) ||
        compactNameEn.startsWith(compactQuery)) {
      return 1;
    }
    if (locationVi.startsWith(query) || locationEn.startsWith(query)) return 2;
    if (nameVi.contains(query) || nameEn.contains(query)) return 3;
    return 4;
  }

  void selectLandmark(Landmark landmark) {
    _selectedLandmark = landmark;
    _logAction('Focused landmark: ${landmark.nameVi}', 'MapNavigation');
    notifyListeners();
  }

  void clearSelectedLandmark() {
    if (_selectedLandmark == null) return;
    _selectedLandmark = null;
    notifyListeners();
  }

  void changeUserSimulatedLocation(String name, Coordinate coord) {
    _userLocationName = name;
    _userLocation = coord;
    _discoverVisibleCount = 10;
    _logAction('Changed simulated location to: $name', 'Location');
    notifyListeners();
    _refreshNearbyLandmarks();
  }

  void updateUserCurrentLocation(Coordinate coord) {
    _userLocationName = _isEnglish ? 'Current location' : 'Vị trí hiện tại';
    _userLocation = coord;
    _selectedLandmark = null;
    _discoverVisibleCount = 10;
    _logAction(
      'Updated current GPS position to: ${coord.latitude}, ${coord.longitude}',
      'DeviceGPS',
    );
    notifyListeners();
    _refreshNearbyLandmarks();
  }

  Future<String?> locateCurrentUser() async {
    _isLocating = true;
    notifyListeners();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        return _isEnglish
            ? 'Location service is off. Please enable GPS.'
            : 'GPS đang tắt. Hãy bật dịch vụ vị trí.';
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return _isEnglish
            ? 'Location permission was denied.'
            : 'Bạn chưa cấp quyền vị trí.';
      }

      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return _isEnglish
            ? 'Location permission is permanently denied. Open app settings to enable it.'
            : 'Quyền vị trí đang bị từ chối vĩnh viễn. Hãy mở cài đặt ứng dụng để bật lại.';
      }

      final position = await _getBestAvailablePosition();
      if (position == null) {
        return _isEnglish
            ? 'No location is available yet. Set a point in the emulator and try again.'
            : 'Chưa có vị trí khả dụng. Hãy Set Location trong emulator rồi thử lại.';
      }

      _hasLocationPermission = true;
      updateUserCurrentLocation(
        Coordinate(latitude: position.latitude, longitude: position.longitude),
      );
      return null;
    } catch (e) {
      return _isEnglish
          ? 'Could not get your current location: $e'
          : 'Không lấy được vị trí hiện tại: $e';
    } finally {
      _isLocating = false;
      notifyListeners();
    }
  }

  Future<Position?> _getBestAvailablePosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } catch (_) {
      return Geolocator.getLastKnownPosition();
    }
  }

  void clearApiResults() {
    _apiLandmarks = [];
    _apiStatus = ApiStatus.idle;
    _apiStatusMessage = '';
    _discoverVisibleCount = 10;
    _logAction('Cleared Google Places results.', 'PlacesAPI');
    notifyListeners();
  }

  Future<void> clearCachedGooglePlaces() async {
    await _placesCacheDb.clearPlaces();
    _apiLandmarks = [];
    _cachedGooglePlaceCount = 0;
    _apiStatus = ApiStatus.idle;
    _apiStatusMessage = '';
    _discoverVisibleCount = 10;
    _logAction('Cleared saved Google Places from SQLite.', 'SQLiteCache');
    notifyListeners();
  }

  Future<void> _loadCachedGooglePlaces() async {
    final cachedPlaces = await _placesCacheDb.loadPlaces();
    _cachedGooglePlaceCount = await _placesCacheDb.countPlaces();
    if (_apiLandmarks.isNotEmpty) {
      notifyListeners();
      return;
    }
    if (cachedPlaces.isEmpty) {
      notifyListeners();
      return;
    }

    _apiLandmarks = _placesToLandmarks(cachedPlaces);
    _apiStatus = ApiStatus.success;
    _apiStatusMessage = _isEnglish
        ? 'Loaded ${_apiLandmarks.length} saved Google places'
        : 'Đã đọc ${_apiLandmarks.length} địa danh Google đã lưu';
    _discoverVisibleCount = 10;
    _logAction(
      'Loaded ${_apiLandmarks.length} Google Places from SQLite.',
      'SQLiteCache',
    );
    notifyListeners();
  }

  Future<void> fetchGooglePhotoForLandmark(Landmark landmark) async {
    if (!imagesEnabled) return;
    await fetchBackendImagesForLandmark(landmark);
  }

  Future<String?> _placeIdForLandmark(Landmark landmark) async {
    if (!_hasWebServicesApiKey) return null;

    if (landmark.googlePlaceId != null && landmark.googlePlaceId!.isNotEmpty) {
      return landmark.googlePlaceId;
    }
    if (_resolvedPlaceIds.containsKey(landmark.id)) {
      return _resolvedPlaceIds[landmark.id];
    }

    final input = Uri.encodeComponent(
      '${landmark.nameEn} ${landmark.locationEn} Vietnam',
    );
    final locationBias =
        'point:${landmark.coordinate.latitude},${landmark.coordinate.longitude}';
    final requestUrl =
        'https://maps.googleapis.com/maps/api/place/findplacefromtext/json'
        '?input=$input'
        '&inputtype=textquery'
        '&fields=place_id,name,geometry'
        '&locationbias=$locationBias'
        '&key=$_webServicesApiKey';

    final response = await http.get(Uri.parse(requestUrl));
    if (response.statusCode != 200) return null;

    final data = json.decode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK') {
      _logAction(
        'Find Place status: ${data['status']} - ${data['error_message'] ?? ''}',
        'PlacesFindPlace',
      );
      return null;
    }

    final candidates = data['candidates'] as List? ?? [];
    if (candidates.isEmpty) return null;

    final bestCandidate = _nearestPlaceCandidate(landmark, candidates);
    final placeId = bestCandidate['place_id'] as String?;
    if (placeId == null || placeId.isEmpty) return null;

    _resolvedPlaceIds[landmark.id] = placeId;
    return placeId;
  }

  Map<String, dynamic> _nearestPlaceCandidate(
    Landmark landmark,
    List<dynamic> candidates,
  ) {
    Map<String, dynamic>? best;
    var bestDistance = double.infinity;

    for (final candidate in candidates.whereType<Map<String, dynamic>>()) {
      final geometry = candidate['geometry'] as Map<String, dynamic>?;
      final location = geometry?['location'] as Map<String, dynamic>?;
      final lat = (location?['lat'] as num?)?.toDouble();
      final lng = (location?['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) {
        best ??= candidate;
        continue;
      }

      final distance = landmark.coordinate.distanceTo(
        Coordinate(latitude: lat, longitude: lng),
      );
      if (distance < bestDistance) {
        bestDistance = distance;
        best = candidate;
      }
    }

    return best ?? candidates.first as Map<String, dynamic>;
  }

  Future<List<dynamic>?> _fetchPhotosByPlaceId(String placeId) async {
    if (!_hasWebServicesApiKey) return null;

    final encodedPlaceId = Uri.encodeComponent(placeId);
    final requestUrl =
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=$encodedPlaceId'
        '&fields=photos'
        '&key=$_webServicesApiKey';

    final response = await http.get(Uri.parse(requestUrl));
    if (response.statusCode != 200) return null;

    final data = json.decode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK') {
      _logAction(
        'Place Details status: ${data['status']} - ${data['error_message'] ?? ''}',
        'PlacesDetails',
      );
      return null;
    }

    final result = data['result'] as Map<String, dynamic>?;
    return result?['photos'] as List?;
  }

  Future<LandmarkRouteResult?> fetchRouteToLandmark(Landmark landmark) async {
    if (_userLocation == null) return null;

    final origin = '${_userLocation!.longitude},${_userLocation!.latitude}';
    final destination =
        '${landmark.coordinate.longitude},${landmark.coordinate.latitude}';
    final requestUrl =
        'https://router.project-osrm.org/route/v1/driving/$origin;$destination'
        '?overview=full'
        '&geometries=polyline'
        '&alternatives=false'
        '&steps=false';

    try {
      final response = await http.get(Uri.parse(requestUrl));
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      if (data['code'] != 'Ok') {
        _logAction('OSRM status: ${data['code'] ?? 'Unknown'}', 'OSRM');
        return null;
      }

      final routes = data['routes'] as List? ?? [];
      if (routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final encoded = route['geometry'] as String?;
      if (encoded == null || encoded.isEmpty) return null;

      final distanceMeters = (route['distance'] as num?)?.toDouble() ?? 0;
      final durationSeconds = (route['duration'] as num?)?.toDouble() ?? 0;
      final points = _decodePolyline(encoded)
          .map((point) => Coordinate(latitude: point.$1, longitude: point.$2))
          .toList();

      return LandmarkRouteResult(
        points: points,
        distanceMeters: distanceMeters,
        distanceText: _formatRouteDistance(distanceMeters),
        durationText: _formatRouteDuration(durationSeconds),
        source: 'OSRM',
      );
    } catch (e) {
      _logAction('Could not load OSRM route: $e', 'OSRM');
      return null;
    }
  }

  String _formatRouteDistance(double meters) {
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '${meters.toStringAsFixed(0)} m';
  }

  String _formatRouteDuration(double seconds) {
    final minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes phút';
    final hours = minutes ~/ 60;
    final remainMinutes = minutes % 60;
    return remainMinutes == 0 ? '$hours giờ' : '$hours giờ $remainMinutes phút';
  }

  List<(double, double)> _decodePolyline(String encoded) {
    final points = <(double, double)>[];
    var index = 0;
    var lat = 0;
    var lng = 0;

    while (index < encoded.length) {
      var shift = 0;
      var result = 0;
      int byte;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20 && index < encoded.length);
      final deltaLat = (result & 1) != 0 ? ~(result >> 1) : result >> 1;
      lat += deltaLat;

      shift = 0;
      result = 0;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20 && index < encoded.length);
      final deltaLng = (result & 1) != 0 ? ~(result >> 1) : result >> 1;
      lng += deltaLng;

      points.add((lat / 1e5, lng / 1e5));
    }

    return points;
  }

  Future<void> _preloadInitialGooglePhotos() async {
    for (final landmark in _localLandmarks.take(10)) {
      await fetchGooglePhotoForLandmark(landmark);
    }
  }

  Future<void> fetchNearbyTouristAttractions() async {
    if (!_hasWebServicesApiKey) {
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = _isEnglish
          ? 'Missing GOOGLE_WEB_SERVICES_API_KEY.'
          : 'Thiếu GOOGLE_WEB_SERVICES_API_KEY.';
      notifyListeners();
      return;
    }

    if (_userLocation == null) {
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = _isEnglish
          ? 'Choose or allow your location first.'
          : 'Hãy chọn hoặc cấp quyền vị trí trước.';
      notifyListeners();
      return;
    }

    _apiStatus = ApiStatus.loading;
    _apiErrorMessage = '';
    _apiStatusMessage = _isEnglish
        ? 'Finding nearby tourist attractions...'
        : 'Đang tìm địa danh gần bạn...';
    notifyListeners();

    try {
      final page = await _fetchNearbyTouristAttractionsAt(_userLocation!);
      final loadedPlaces = _placesToLandmarks(page.results);

      await _placesCacheDb.savePlaces(
        page.results,
        source: 'nearby_user_location',
      );
      _cachedGooglePlaceCount = await _placesCacheDb.countPlaces();

      _apiLandmarks = loadedPlaces;
      _apiStatus = ApiStatus.success;
      _apiStatusMessage = _isEnglish
          ? 'Saved ${page.results.length} nearby places to SQLite'
          : 'Đã lưu ${page.results.length} địa danh gần bạn vào SQLite';
      _discoverVisibleCount = 10;
      if (loadedPlaces.isNotEmpty) _selectedLandmark = loadedPlaces.first;
    } catch (e) {
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = e.toString();
    }

    notifyListeners();
  }

  Future<void> downloadVietnamTouristAttractions() async {
    if (!_hasWebServicesApiKey) {
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = _isEnglish
          ? 'Missing GOOGLE_WEB_SERVICES_API_KEY.'
          : 'Thiếu GOOGLE_WEB_SERVICES_API_KEY.';
      notifyListeners();
      return;
    }
    if (_isDownloadingVietnamPlaces) return;

    _isDownloadingVietnamPlaces = true;
    _apiStatus = ApiStatus.loading;
    _apiErrorMessage = '';
    _apiStatusMessage = _isEnglish
        ? 'Downloading Vietnam tourist attractions...'
        : 'Đang tải địa danh Việt Nam từ Google...';
    notifyListeners();

    final dedupedPlaces = <String, Map<String, dynamic>>{};

    try {
      for (var i = 0; i < _vietnamDownloadCenters.length; i++) {
        final center = _vietnamDownloadCenters[i];
        String? pageToken;

        for (var pageIndex = 0; pageIndex < 3; pageIndex++) {
          if (pageToken != null) {
            await Future.delayed(const Duration(seconds: 2));
          }

          final page = await _fetchNearbyTouristAttractionsAt(
            center.coordinate,
            pageToken: pageToken,
          );
          for (final place in page.results) {
            final placeId = place['place_id'] as String?;
            if (placeId != null && placeId.isNotEmpty) {
              dedupedPlaces[placeId] = place;
            }
          }

          pageToken = page.nextPageToken;
          if (pageToken == null || pageToken.isEmpty) break;
        }

        await _placesCacheDb.savePlaces(
          dedupedPlaces.values,
          source: 'vietnam_seed_centers',
        );
        _cachedGooglePlaceCount = await _placesCacheDb.countPlaces();
        _apiLandmarks = _placesToLandmarks(dedupedPlaces.values);
        _apiStatusMessage = _isEnglish
            ? 'Downloaded ${dedupedPlaces.length} places (${i + 1}/${_vietnamDownloadCenters.length})'
            : 'Đã tải ${dedupedPlaces.length} địa danh (${i + 1}/${_vietnamDownloadCenters.length})';
        _discoverVisibleCount = 10;
        notifyListeners();
      }

      await _placesCacheDb.savePlaces(
        dedupedPlaces.values,
        source: 'vietnam_seed_centers',
      );
      _cachedGooglePlaceCount = await _placesCacheDb.countPlaces();
      _apiLandmarks = _placesToLandmarks(dedupedPlaces.values);
      _apiStatus = ApiStatus.success;
      _apiStatusMessage = _isEnglish
          ? 'Saved ${dedupedPlaces.length} Vietnam places to SQLite'
          : 'Đã lưu ${dedupedPlaces.length} địa danh Việt Nam vào SQLite';
      if (_apiLandmarks.isNotEmpty) _selectedLandmark = _apiLandmarks.first;
      _logAction(
        'Saved ${dedupedPlaces.length} Vietnam Google Places to SQLite.',
        'PlacesBulkDownload',
      );
    } catch (e) {
      _apiStatus = ApiStatus.error;
      _apiErrorMessage = e.toString();
    } finally {
      _isDownloadingVietnamPlaces = false;
      notifyListeners();
    }
  }

  Future<({List<Map<String, dynamic>> results, String? nextPageToken})>
  _fetchNearbyTouristAttractionsAt(
    Coordinate center, {
    String? pageToken,
    int pageTokenRetries = 1,
  }) async {
    final encodedPageToken = pageToken == null
        ? null
        : Uri.encodeComponent(pageToken);
    final requestUrl = pageToken == null
        ? 'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
              '?location=${center.latitude},${center.longitude}'
              '&radius=50000'
              '&type=tourist_attraction'
              '&key=$_webServicesApiKey'
        : 'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
              '?pagetoken=$encodedPageToken'
              '&key=$_webServicesApiKey';

    final response = await http.get(Uri.parse(requestUrl));
    if (response.statusCode != 200) {
      throw Exception('HTTP status code ${response.statusCode}');
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    final status = data['status'] as String? ?? '';
    if (status == 'INVALID_REQUEST' &&
        pageToken != null &&
        pageTokenRetries > 0) {
      await Future.delayed(const Duration(seconds: 2));
      return _fetchNearbyTouristAttractionsAt(
        center,
        pageToken: pageToken,
        pageTokenRetries: pageTokenRetries - 1,
      );
    }
    if (status != 'OK' && status != 'ZERO_RESULTS') {
      final errMsg = data['error_message'] ?? 'Unknown Google Maps error';
      throw Exception('Places Status: $status - $errMsg');
    }

    final results = (data['results'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return (
      results: results,
      nextPageToken: data['next_page_token'] as String?,
    );
  }

  List<Landmark> _placesToLandmarks(Iterable<Map<String, dynamic>> places) {
    return places
        .map((item) => Landmark.fromGooglePlace(item, _webServicesApiKey))
        .toList();
  }

  double _seasonalCategoryBoost(LandmarkCategory category, DateTime now) {
    final month = now.month;
    if (month >= 1 && month <= 3) {
      return switch (category) {
        LandmarkCategory.heritage => 14,
        LandmarkCategory.culture => 12,
        LandmarkCategory.cuisine => 8,
        LandmarkCategory.nature => 6,
      };
    }
    if (month >= 4 && month <= 8) {
      return switch (category) {
        LandmarkCategory.nature => 16,
        LandmarkCategory.cuisine => 8,
        LandmarkCategory.culture => 6,
        LandmarkCategory.heritage => 5,
      };
    }
    if (month >= 9 && month <= 11) {
      return switch (category) {
        LandmarkCategory.culture => 14,
        LandmarkCategory.cuisine => 12,
        LandmarkCategory.heritage => 9,
        LandmarkCategory.nature => 6,
      };
    }
    return switch (category) {
      LandmarkCategory.heritage => 12,
      LandmarkCategory.nature => 10,
      LandmarkCategory.culture => 8,
      LandmarkCategory.cuisine => 7,
    };
  }

  double _nearbySoftBoost(Landmark landmark) {
    if (_userLocation == null) return 0;
    final distanceKm = landmark.coordinate.distanceTo(_userLocation!);
    return max(0.0, 20.0 - distanceKm / 20.0);
  }

  int _weeklyRotationBoost(String landmarkId, DateTime now) {
    final startOfYear = DateTime(now.year, 1, 1);
    final dayOfYear = now.difference(startOfYear).inDays + 1;
    final weekOfYear = (dayOfYear / 7).ceil();
    return _stableHash('$landmarkId-$weekOfYear-${now.year}') % 8;
  }

  int _stableHash(String value) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash;
  }

  void _logAction(String message, String reason) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 23);
    _apiLogs.insert(0, '[$timestamp] [$reason]\n$message\n');
    if (_apiLogs.length > 50) _apiLogs.removeLast();
  }

  String _absoluteUrl(String baseUrl, String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return '';
    }
    if (trimmed.startsWith('//')) return '';
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanValue = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$cleanBase$cleanValue';
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}

class LandmarkRouteResult {
  final List<Coordinate> points;
  final String distanceText;
  final String durationText;
  final double distanceMeters;
  final String source;

  const LandmarkRouteResult({
    required this.points,
    required this.distanceText,
    required this.durationText,
    required this.distanceMeters,
    required this.source,
  });
}

const List<({String name, Coordinate coordinate})> _vietnamDownloadCenters = [
  (
    name: 'Ha Noi',
    coordinate: Coordinate(latitude: 21.0285, longitude: 105.8542),
  ),
  (
    name: 'Ha Long',
    coordinate: Coordinate(latitude: 20.9501, longitude: 107.0733),
  ),
  (
    name: 'Sa Pa',
    coordinate: Coordinate(latitude: 22.3364, longitude: 103.8438),
  ),
  (
    name: 'Ha Giang',
    coordinate: Coordinate(latitude: 23.2800, longitude: 105.3600),
  ),
  (
    name: 'Ninh Binh',
    coordinate: Coordinate(latitude: 20.2506, longitude: 105.9745),
  ),
  (
    name: 'Phong Nha',
    coordinate: Coordinate(latitude: 17.5375, longitude: 106.1513),
  ),
  (name: 'Hue', coordinate: Coordinate(latitude: 16.4697, longitude: 107.5777)),
  (
    name: 'Da Nang',
    coordinate: Coordinate(latitude: 16.0544, longitude: 108.2022),
  ),
  (
    name: 'Hoi An',
    coordinate: Coordinate(latitude: 15.8801, longitude: 108.3380),
  ),
  (
    name: 'Quy Nhon',
    coordinate: Coordinate(latitude: 13.7820, longitude: 109.2190),
  ),
  (
    name: 'Nha Trang',
    coordinate: Coordinate(latitude: 12.2388, longitude: 109.1967),
  ),
  (
    name: 'Da Lat',
    coordinate: Coordinate(latitude: 11.9404, longitude: 108.4583),
  ),
  (
    name: 'Ho Chi Minh City',
    coordinate: Coordinate(latitude: 10.7760, longitude: 106.6990),
  ),
  (
    name: 'Can Tho',
    coordinate: Coordinate(latitude: 10.0452, longitude: 105.7469),
  ),
  (
    name: 'Phu Quoc',
    coordinate: Coordinate(latitude: 10.2899, longitude: 103.9840),
  ),
  (
    name: 'Con Dao',
    coordinate: Coordinate(latitude: 8.6864, longitude: 106.6082),
  ),
];

List<Landmark> _getPresetLandmarks() {
  Landmark item({
    required String id,
    required String vi,
    required String en,
    required String provinceVi,
    required String provinceEn,
    required double lat,
    required double lng,
    required double rating,
    required int raterCount,
    required LandmarkCategory category,
    required String descVi,
    required String descEn,
    required List<String> highlightsVi,
    required List<String> highlightsEn,
  }) {
    return Landmark(
      id: id,
      nameVi: vi,
      nameEn: en,
      locationVi: provinceVi,
      locationEn: provinceEn,
      rating: rating,
      raterCount: raterCount,
      category: category,
      coordinate: Coordinate(latitude: lat, longitude: lng),
      imageUrl: Landmark.fallbackImageFor(id, category),
      descriptionVi: descVi,
      descriptionEn: descEn,
      addressVi: '$provinceVi, Việt Nam',
      addressEn: '$provinceEn, Vietnam',
      highlightsVi: highlightsVi,
      highlightsEn: highlightsEn,
    );
  }

  return [
    item(
      id: 'halong_bay',
      vi: 'Vịnh Hạ Long',
      en: 'Ha Long Bay',
      provinceVi: 'Quảng Ninh',
      provinceEn: 'Quang Ninh',
      lat: 20.9501,
      lng: 107.0733,
      rating: 4.9,
      raterCount: 14500,
      category: LandmarkCategory.nature,
      descVi:
          'Di sản thiên nhiên nổi tiếng với hàng nghìn đảo đá vôi trên mặt nước xanh.',
      descEn:
          'A natural wonder famous for limestone karsts rising from emerald water.',
      highlightsVi: ['Đi du thuyền', 'Chèo kayak', 'Tham quan hang động'],
      highlightsEn: ['Cruise trip', 'Kayaking', 'Cave exploration'],
    ),
    item(
      id: 'hoi_an',
      vi: 'Phố cổ Hội An',
      en: 'Hoi An Ancient Town',
      provinceVi: 'Quảng Nam',
      provinceEn: 'Quang Nam',
      lat: 15.8801,
      lng: 108.3380,
      rating: 4.9,
      raterCount: 19200,
      category: LandmarkCategory.heritage,
      descVi:
          'Khu phố cổ ven sông nổi bật với nhà vàng, đèn lồng và văn hóa thương cảng.',
      descEn:
          'A riverside ancient town known for yellow houses, lanterns and trading-port culture.',
      highlightsVi: ['Chùa Cầu', 'Thả hoa đăng', 'Ẩm thực Hội An'],
      highlightsEn: ['Japanese Bridge', 'Lantern boat ride', 'Hoi An food'],
    ),
    item(
      id: 'hue_imperial_city',
      vi: 'Kinh thành Huế',
      en: 'Hue Imperial City',
      provinceVi: 'Thừa Thiên Huế',
      provinceEn: 'Thua Thien Hue',
      lat: 16.4697,
      lng: 107.5777,
      rating: 4.7,
      raterCount: 13200,
      category: LandmarkCategory.heritage,
      descVi:
          'Quần thể cung điện và thành quách gắn với triều Nguyễn bên sông Hương.',
      descEn: 'A historic royal complex by the Perfume River.',
      highlightsVi: ['Đại Nội', 'Ngọ Môn', 'Sông Hương'],
      highlightsEn: ['Imperial enclosure', 'Ngo Mon Gate', 'Perfume River'],
    ),
    item(
      id: 'sapa',
      vi: 'Sa Pa',
      en: 'Sa Pa',
      provinceVi: 'Lào Cai',
      provinceEn: 'Lao Cai',
      lat: 22.3364,
      lng: 103.8438,
      rating: 4.6,
      raterCount: 16800,
      category: LandmarkCategory.nature,
      descVi:
          'Thị trấn vùng cao với ruộng bậc thang, khí hậu mát và bản làng dân tộc.',
      descEn:
          'A mountain town with terraced fields, cool weather and ethnic villages.',
      highlightsVi: ['Fansipan', 'Bản Cát Cát', 'Săn mây'],
      highlightsEn: ['Fansipan', 'Cat Cat Village', 'Cloud hunting'],
    ),
    item(
      id: 'da_lat',
      vi: 'Đà Lạt',
      en: 'Da Lat',
      provinceVi: 'Lâm Đồng',
      provinceEn: 'Lam Dong',
      lat: 11.9404,
      lng: 108.4583,
      rating: 4.6,
      raterCount: 21000,
      category: LandmarkCategory.culture,
      descVi:
          'Thành phố cao nguyên có hồ, rừng thông, vườn hoa và khí hậu mát.',
      descEn:
          'A cool highland city with lakes, pine forests and flower gardens.',
      highlightsVi: ['Hồ Xuân Hương', 'Chợ đêm', 'Đồi thông'],
      highlightsEn: ['Xuan Huong Lake', 'Night market', 'Pine hills'],
    ),
    item(
      id: 'phong_nha',
      vi: 'Phong Nha - Kẻ Bàng',
      en: 'Phong Nha - Ke Bang',
      provinceVi: 'Quảng Bình',
      provinceEn: 'Quang Binh',
      lat: 17.5375,
      lng: 106.1513,
      rating: 4.8,
      raterCount: 11800,
      category: LandmarkCategory.nature,
      descVi: 'Vườn quốc gia nổi tiếng với hệ thống hang động và núi đá vôi.',
      descEn: 'A national park famous for caves and limestone mountains.',
      highlightsVi: [
        'Động Phong Nha',
        'Động Thiên Đường',
        'Trekking hang động',
      ],
      highlightsEn: ['Phong Nha Cave', 'Paradise Cave', 'Cave trekking'],
    ),
    item(
      id: 'trang_an',
      vi: 'Tràng An',
      en: 'Trang An',
      provinceVi: 'Ninh Bình',
      provinceEn: 'Ninh Binh',
      lat: 20.2506,
      lng: 105.9745,
      rating: 4.8,
      raterCount: 15400,
      category: LandmarkCategory.nature,
      descVi:
          'Danh thắng sông nước, núi đá vôi và các tuyến thuyền xuyên hang.',
      descEn: 'A scenic landscape of rivers, karsts and cave boat routes.',
      highlightsVi: ['Đi thuyền', 'Hang động', 'Cảnh quan di sản'],
      highlightsEn: ['Boat tour', 'Caves', 'Heritage landscape'],
    ),
    item(
      id: 'ben_thanh_market',
      vi: 'Chợ Bến Thành',
      en: 'Ben Thanh Market',
      provinceVi: 'TP. Hồ Chí Minh',
      provinceEn: 'Ho Chi Minh City',
      lat: 10.7720,
      lng: 106.6983,
      rating: 4.3,
      raterCount: 25500,
      category: LandmarkCategory.cuisine,
      descVi:
          'Khu chợ biểu tượng ở trung tâm thành phố với ẩm thực và quà lưu niệm.',
      descEn: 'An iconic central market known for food and souvenirs.',
      highlightsVi: ['Ẩm thực đường phố', 'Mua quà lưu niệm', 'Chợ đêm'],
      highlightsEn: ['Street food', 'Souvenir shopping', 'Night market'],
    ),
    item(
      id: 'phu_quoc',
      vi: 'Phú Quốc',
      en: 'Phu Quoc Island',
      provinceVi: 'Kiên Giang',
      provinceEn: 'Kien Giang',
      lat: 10.2899,
      lng: 103.9840,
      rating: 4.7,
      raterCount: 18600,
      category: LandmarkCategory.nature,
      descVi: 'Đảo du lịch nổi tiếng với biển xanh, chợ đêm và khu nghỉ dưỡng.',
      descEn:
          'A popular island destination known for beaches, night markets and resorts.',
      highlightsVi: ['Bãi Sao', 'Chợ đêm', 'Cáp treo Hòn Thơm'],
      highlightsEn: ['Sao Beach', 'Night market', 'Hon Thom cable car'],
    ),
    item(
      id: 'ha_giang_loop',
      vi: 'Cao nguyên đá Hà Giang',
      en: 'Ha Giang Karst Plateau',
      provinceVi: 'Hà Giang',
      provinceEn: 'Ha Giang',
      lat: 23.2800,
      lng: 105.3600,
      rating: 4.9,
      raterCount: 9400,
      category: LandmarkCategory.nature,
      descVi:
          'Cung đường núi nổi tiếng với đèo Mã Pì Lèng, sông Nho Quế và bản làng vùng cao.',
      descEn:
          'A mountain route known for Ma Pi Leng Pass, Nho Que River and highland villages.',
      highlightsVi: ['Đèo Mã Pì Lèng', 'Sông Nho Quế', 'Cột cờ Lũng Cú'],
      highlightsEn: ['Ma Pi Leng Pass', 'Nho Que River', 'Lung Cu Flag Tower'],
    ),
    item(
      id: 'nha_trang',
      vi: 'Nha Trang',
      en: 'Nha Trang',
      provinceVi: 'Khánh Hòa',
      provinceEn: 'Khanh Hoa',
      lat: 12.2388,
      lng: 109.1967,
      rating: 4.5,
      raterCount: 19800,
      category: LandmarkCategory.nature,
      descVi: 'Thành phố biển sôi động với vịnh đẹp, đảo và hải sản.',
      descEn: 'A lively beach city with a scenic bay, islands and seafood.',
      highlightsVi: ['Vịnh Nha Trang', 'Hòn Mun', 'Hải sản'],
      highlightsEn: ['Nha Trang Bay', 'Hon Mun', 'Seafood'],
    ),
    item(
      id: 'con_dao',
      vi: 'Côn Đảo',
      en: 'Con Dao',
      provinceVi: 'Bà Rịa - Vũng Tàu',
      provinceEn: 'Ba Ria - Vung Tau',
      lat: 8.6864,
      lng: 106.6082,
      rating: 4.7,
      raterCount: 7600,
      category: LandmarkCategory.nature,
      descVi:
          'Quần đảo yên tĩnh với biển trong, rừng quốc gia và dấu ấn lịch sử.',
      descEn:
          'A quiet island group with clear beaches, forests and historic sites.',
      highlightsVi: ['Biển Đầm Trầu', 'Rừng quốc gia', 'Di tích lịch sử'],
      highlightsEn: ['Dam Trau Beach', 'National park', 'Historic sites'],
    ),
  ];
}
