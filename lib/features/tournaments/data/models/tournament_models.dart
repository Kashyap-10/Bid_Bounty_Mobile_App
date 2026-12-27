class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.tournamentId,
    required this.code,
    required this.sortOrder,
    required this.basePrice,
    required this.increment,
  });

  final int id;
  final int tournamentId;
  final String code;
  final int sortOrder;
  final int basePrice;
  final int increment;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tournamentId: (json['tournamentId'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      basePrice: (json['basePrice'] as num?)?.toInt() ?? 0,
      increment: (json['increment'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tournamentId': tournamentId,
      'code': code,
      'sortOrder': sortOrder,
      'basePrice': basePrice,
      'increment': increment,
    };
  }
}

class TournamentModel {
  const TournamentModel({
    required this.id,
    required this.name,
    required this.format,
    required this.status,
    required this.categories,
    required this.playerCount,
  });

  final int id;
  final String name;
  final String format;
  final String status;
  final List<CategoryModel> categories;
  final int playerCount;

  int get lowestBasePrice {
    if (categories.isEmpty) return 1;
    return categories
        .map((c) => c.basePrice)
        .reduce((a, b) => a < b ? a : b);
  }

  factory TournamentModel.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'] as List<dynamic>? ?? const [];
    return TournamentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      format: json['format']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      categories: rawCategories
          .whereType<Map>()
          .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      playerCount: (json['playerCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'format': format,
      'status': status,
      'categories': categories.map((c) => c.toJson()).toList(),
      'playerCount': playerCount,
    };
  }
}
