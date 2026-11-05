/// Pagination metadata the API returns next to a paged list payload.
///
/// The backend keeps `data` a plain array for backwards compatibility and adds a
/// sibling `pagination` object, so a client can tell whether more rows exist
/// without requesting a page beyond the end.
class PageInfo {
  const PageInfo({
    required this.page,
    required this.limit,
    required this.total,
    required this.hasMore,
  });

  final int page;
  final int limit;
  final int total;
  final bool hasMore;

  static const PageInfo empty =
      PageInfo(page: 1, limit: 0, total: 0, hasMore: false);

  /// Parses the `pagination` block, tolerating a missing/legacy response.
  ///
  /// When the server omits the block we infer `hasMore` from a full-length page
  /// so page-walking callers still terminate correctly against an older build.
  factory PageInfo.fromJson(
    Map<String, dynamic>? json, {
    int fallbackLimit = 0,
    int fallbackCount = 0,
  }) {
    if (json == null) {
      return PageInfo(
        page: 1,
        limit: fallbackLimit,
        total: fallbackCount,
        hasMore: fallbackLimit > 0 && fallbackCount >= fallbackLimit,
      );
    }
    return PageInfo(
      page: _asInt(json['page']) ?? 1,
      limit: _asInt(json['limit']) ?? fallbackLimit,
      total: _asInt(json['total']) ?? fallbackCount,
      hasMore: json['has_more'] == true,
    );
  }

  @override
  String toString() =>
      'PageInfo(page: $page, limit: $limit, total: $total, hasMore: $hasMore)';
}

/// One page of [T] together with its [PageInfo].
class PagedResult<T> {
  const PagedResult({required this.items, required this.info});

  final List<T> items;
  final PageInfo info;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get length => items.length;
  bool get hasMore => info.hasMore;

  /// Next page number to request, or `null` when the last page is reached.
  int? get nextPage => info.hasMore ? info.page + 1 : null;

  /// Converts every item while preserving the pagination metadata.
  PagedResult<R> map<R>(R Function(T item) convert) {
    return PagedResult<R>(items: items.map(convert).toList(), info: info);
  }

  static const PagedResult<Never> emptyResult = PagedResult<Never>(
    items: <Never>[],
    info: PageInfo.empty,
  );

  /// Parses a `{"data": [...], "pagination": {...}}` envelope.
  ///
  /// Falls back to a flat list payload (older servers) so callers never have to
  /// branch on the response shape themselves.
  factory PagedResult.fromResponse(
    dynamic response,
    T Function(Map<String, dynamic>) parse, {
    int requestedPage = 1,
    int requestedLimit = 20,
  }) {
    List<dynamic> rows = const [];
    Map<String, dynamic>? meta;

    if (response is Map<String, dynamic>) {
      final data = response['data'];
      if (data is List) rows = data;
      final pagination = response['pagination'];
      if (pagination is Map<String, dynamic>) meta = pagination;
    } else if (response is List) {
      rows = response;
    }

    return PagedResult<T>(
      items: rows
          .whereType<Map>()
          .map((e) => parse(e.cast<String, dynamic>()))
          .toList(),
      info: PageInfo.fromJson(
        meta,
        fallbackLimit: requestedLimit,
        fallbackCount: rows.length,
      ),
    );
  }

  /// Parses a raw list payload without pagination metadata.
  factory PagedResult.fromList(List<T> items, {int page = 1, int limit = 0}) {
    return PagedResult<T>(
      items: items,
      info: PageInfo(
        page: page,
        limit: limit == 0 ? items.length : limit,
        total: items.length,
        hasMore: false,
      ),
    );
  }
}

int? _asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}
