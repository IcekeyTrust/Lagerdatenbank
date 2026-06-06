class PaginatedResponse<T> {
  const PaginatedResponse({required this.count, this.next, this.previous, required this.results});
  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  factory PaginatedResponse.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) mapper) {
    final rawResults = (json['results'] as List? ?? const []);
    return PaginatedResponse<T>(
      count: (json['count'] as num?)?.toInt() ?? rawResults.length,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results: rawResults.whereType<Map>().map((e) => mapper(Map<String, dynamic>.from(e))).toList(),
    );
  }
}

class Category {
  const Category({required this.id, required this.name, this.description});
  final int id;
  final String name;
  final String? description;
  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: (json['id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        description: json['description']?.toString(),
      );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'description': description};
}

class TagType {
  const TagType({required this.id, required this.name});
  final int id;
  final String name;
  factory TagType.fromJson(Map<String, dynamic> json) => TagType(id: (json['id'] as num).toInt(), name: (json['name'] ?? '').toString());
  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Tag {
  const Tag({required this.id, required this.name, this.type});
  final int id;
  final String name;
  final TagType? type;
  factory Tag.fromJson(Map<String, dynamic> json) => Tag(
        id: (json['id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        type: json['type'] is Map ? TagType.fromJson(Map<String, dynamic>.from(json['type'] as Map)) : null,
      );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'type': type?.toJson()};
}

class StorageLocation {
  const StorageLocation({required this.id, required this.name, this.parentId, this.fullPath, this.children = const []});
  final int id;
  final String name;
  final int? parentId;
  final String? fullPath;
  final List<StorageLocation> children;
  factory StorageLocation.fromJson(Map<String, dynamic> json) => StorageLocation(
        id: (json['id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        parentId: (json['parent'] as num?)?.toInt(),
        fullPath: json['full_path']?.toString(),
        children: (json['children'] as List?)
                ?.whereType<Map>()
                .map((e) => StorageLocation.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            [],
      );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'parent': parentId, 'full_path': fullPath, 'children': children.map((e) => e.toJson()).toList()};
}

class Overview {
  const Overview({required this.id, required this.name, this.description});
  final int id;
  final String name;
  final String? description;
  factory Overview.fromJson(Map<String, dynamic> json) => Overview(
        id: (json['id'] as num).toInt(),
        name: (json['name'] ?? '').toString(),
        description: json['description']?.toString(),
      );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'description': description};
}

class BorrowedItem {
  const BorrowedItem({required this.id, this.borrower, this.borrowedAt, this.returnedAt, this.note});
  final int id;
  final String? borrower;
  final DateTime? borrowedAt;
  final DateTime? returnedAt;
  final String? note;
  factory BorrowedItem.fromJson(Map<String, dynamic> json) => BorrowedItem(
        id: (json['id'] as num).toInt(),
        borrower: json['borrower']?.toString() ?? json['borrowed_by']?.toString(),
        borrowedAt: _date(json['borrowed_at']),
        returnedAt: _date(json['returned_at']),
        note: json['note']?.toString(),
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'borrower': borrower,
        'borrowed_at': borrowedAt?.toIso8601String(),
        'returned_at': returnedAt?.toIso8601String(),
        'note': note,
      };
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    this.description,
    this.quantity = 0,
    this.lowQuantity,
    this.itemType,
    this.favorite = false,
    this.barcode,
    this.categoryId,
    this.categoryName,
    this.storageLocationId,
    this.storageLocationPath,
    this.tags = const [],
    this.overview,
    this.borrowedQuantity = 0,
    this.mussBestelltWerden = false,
    this.imageUrl,
    this.qrUrl,
  });

  final int id;
  final String name;
  final String? description;
  final int quantity;
  final int? lowQuantity;
  final String? itemType;
  final bool favorite;
  final String? barcode;
  final int? categoryId;
  final String? categoryName;
  final int? storageLocationId;
  final String? storageLocationPath;
  final List<Tag> tags;
  final Overview? overview;
  final int borrowedQuantity;
  final bool mussBestelltWerden;
  final String? imageUrl;
  final String? qrUrl;

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    // Tags aus der API (entweder als [{id, name}] oder [{id, name, type, type_name}])
    final tagsRaw = json['tags'] as List? ?? json['application_tags'] as List? ?? const [];
    final tags = tagsRaw.whereType<Map>().map((e) => Tag.fromJson(Map<String, dynamic>.from(e))).toList();

    return InventoryItem(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      lowQuantity: (json['low_quantity'] as num?)?.toInt(),
      itemType: json['item_type']?.toString(),
      favorite: json['is_favorite'] == true,
      barcode: json['barcode']?.toString(),
      categoryId: (json['category'] as num?)?.toInt(),
      categoryName: json['category_name']?.toString(),
      storageLocationId: (json['storage_location'] as num?)?.toInt(),
      storageLocationPath: json['storage_location_path']?.toString(),
      tags: tags,
      overview: json['overview'] is Map
          ? Overview.fromJson(Map<String, dynamic>.from(json['overview'] as Map))
          : null,
      borrowedQuantity: (json['borrowed_quantity'] as num?)?.toInt() ?? 0,
      mussBestelltWerden: json['muss_bestellt_werden'] == true,
      imageUrl: json['image_url']?.toString(),
      qrUrl: json['qr_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'quantity': quantity,
        'low_quantity': lowQuantity,
        'item_type': itemType,
        'is_favorite': favorite,
        'barcode': barcode,
        'category': categoryId,
        'storage_location': storageLocationId,
        'tags': tags.map((e) => e.id).toList(),
        'application_tags': tags.map((e) => e.id).toList(),
      };
}

DateTime? _date(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
