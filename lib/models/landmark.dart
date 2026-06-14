import 'dart:math';

enum LandmarkCategory {
  heritage('heritage', 'Di sản hành trình', 'Heritage Journey'),
  nature('nature', 'Kỳ quan thiên nhiên', 'Natural Wonders'),
  cuisine('cuisine', 'Ẩm thực truyền thống', 'Local Cuisine'),
  culture('culture', 'Văn hóa lịch sử', 'Culture & History');

  final String id;
  final String nameVi;
  final String nameEn;
  const LandmarkCategory(this.id, this.nameVi, this.nameEn);
}

class Coordinate {
  final double latitude;
  final double longitude;

  const Coordinate({required this.latitude, required this.longitude});

  double distanceTo(Coordinate other) {
    const r = 6371.0;
    final dLat = _toRadians(other.latitude - latitude);
    final dLng = _toRadians(other.longitude - longitude);

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(latitude)) *
            cos(_toRadians(other.latitude)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _toRadians(double degree) => degree * pi / 180.0;
}

class Landmark {
  final String id;
  final String nameVi;
  final String nameEn;
  final String locationVi;
  final String locationEn;
  final double rating;
  final int raterCount;
  final LandmarkCategory category;
  final Coordinate coordinate;
  final String imageUrl;
  final String descriptionVi;
  final String descriptionEn;
  final String addressVi;
  final String addressEn;
  final List<String> highlightsVi;
  final List<String> highlightsEn;
  final String? googlePlaceId;

  Landmark({
    required this.id,
    required this.nameVi,
    required this.nameEn,
    required this.locationVi,
    required this.locationEn,
    required this.rating,
    required this.raterCount,
    required this.category,
    required this.coordinate,
    required this.imageUrl,
    required this.descriptionVi,
    required this.descriptionEn,
    required this.addressVi,
    required this.addressEn,
    required this.highlightsVi,
    required this.highlightsEn,
    this.googlePlaceId,
  });

  String getName(bool isEn) => isEn ? nameEn : nameVi;
  String getDescription(bool isEn) => isEn ? descriptionEn : descriptionVi;
  String getLocation(bool isEn) => isEn ? locationEn : locationVi;
  String getAddress(bool isEn) => isEn ? addressEn : addressVi;
  List<String> getHighlights(bool isEn) => isEn ? highlightsEn : highlightsVi;

  factory Landmark.fromGooglePlace(Map<String, dynamic> json, String apiKey) {
    final geometry = json['geometry'] ?? {};
    final location = geometry['location'] ?? {};
    final lat = (location['lat'] as num?)?.toDouble() ?? 16.0;
    final lng = (location['lng'] as num?)?.toDouble() ?? 108.0;
    final id =
        json['place_id'] ?? DateTime.now().millisecondsSinceEpoch.toString();
    final name = json['name'] ?? 'Địa điểm Google';
    final vicinity = json['vicinity'] ?? '';
    final types = (json['types'] as List? ?? []).cast<String>();
    final category = categoryFromGoogleTypes(types);

    final photos = json['photos'] as List?;
    var imgUrl = fallbackImageFor(id, category);
    if (apiKey.isNotEmpty && photos != null && photos.isNotEmpty) {
      final photoRef = photos.first['photo_reference'] ?? '';
      if (photoRef.toString().isNotEmpty) {
        imgUrl =
            'https://maps.googleapis.com/maps/api/place/photo?maxwidth=800&photo_reference=$photoRef&key=$apiKey';
      }
    }

    return Landmark(
      id: id,
      nameVi: name,
      nameEn: name,
      locationVi: vicinity,
      locationEn: vicinity,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
      raterCount: (json['user_ratings_total'] as num?)?.toInt() ?? 120,
      category: category,
      coordinate: Coordinate(latitude: lat, longitude: lng),
      imageUrl: imgUrl,
      descriptionVi:
          'Địa điểm được tải trực tiếp từ Google Places quanh vị trí của bạn.',
      descriptionEn:
          'A live tourist attraction loaded from Google Places near your location.',
      addressVi: vicinity,
      addressEn: vicinity,
      highlightsVi: ['Dữ liệu Google Places', category.nameVi],
      highlightsEn: ['Google Places data', category.nameEn],
      googlePlaceId: id,
    );
  }

  static LandmarkCategory categoryFromGoogleTypes(List<String> types) {
    final typeSet = types.toSet();

    const cuisineTypes = {
      'restaurant',
      'meal_takeaway',
      'meal_delivery',
      'cafe',
      'bakery',
      'bar',
      'food',
      'night_market',
    };
    const natureTypes = {
      'natural_feature',
      'park',
      'campground',
      'zoo',
      'aquarium',
      'beach',
      'rv_park',
      'tourist_attraction',
    };
    const heritageTypes = {
      'place_of_worship',
      'hindu_temple',
      'mosque',
      'church',
      'synagogue',
      'cemetery',
      'landmark',
    };
    const cultureTypes = {
      'museum',
      'art_gallery',
      'library',
      'university',
      'city_hall',
      'local_government_office',
      'amusement_park',
    };

    if (typeSet.any(cuisineTypes.contains)) return LandmarkCategory.cuisine;
    if (typeSet.any(heritageTypes.contains)) return LandmarkCategory.heritage;
    if (typeSet.any(natureTypes.contains)) return LandmarkCategory.nature;
    if (typeSet.any(cultureTypes.contains)) return LandmarkCategory.culture;
    return LandmarkCategory.culture;
  }

  static String fallbackImageFor(String id, LandmarkCategory category) {
    final images = _fallbackImages[category]!;
    final index = _stableHash(id) % images.length;
    return images[index];
  }

  static List<String> fallbackGalleryFor(String id, LandmarkCategory category) {
    final images = _fallbackImages[category]!;
    final startIndex = _stableHash(id) % images.length;
    return [
      for (var i = 0; i < images.length; i++)
        images[(startIndex + i) % images.length],
    ];
  }

  static int _stableHash(String value) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash;
  }

  static const Map<LandmarkCategory, List<String>> _fallbackImages = {
    LandmarkCategory.cuisine: [
      'https://images.unsplash.com/photo-1582878826629-29b7adcefcc4?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1552611052-33e04de081de?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&w=900&q=80',
    ],
    LandmarkCategory.nature: [
      'https://images.unsplash.com/photo-1528127269322-539801943592?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=900&q=80',
    ],
    LandmarkCategory.heritage: [
      'https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1548013146-72479768bada?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1539650116574-75c0c6d73f6e?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1564507592333-c60657eea523?auto=format&fit=crop&w=900&q=80',
    ],
    LandmarkCategory.culture: [
      'https://images.unsplash.com/photo-1545569341-9eb8b30979d9?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1511818966892-d7d671e672a2?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1494526585095-c41746248156?auto=format&fit=crop&w=900&q=80',
      'https://images.unsplash.com/photo-1518005020951-eccb494ad742?auto=format&fit=crop&w=900&q=80',
    ],
  };
}
