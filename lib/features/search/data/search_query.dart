import 'package:flutter/foundation.dart';

/// Marketplace tab, in display order.
enum SearchChannel {
  alibaba1688('1688', '1688'),
  taobao('taobao', 'Taobao'),
  weidian('weidian', 'Weidian'),
  poizon('poizon', 'Dewu (POIZON)');

  const SearchChannel(this.apiValue, this.label);

  /// `channel` value of the product APIs.
  final String apiValue;

  /// Brand name (the Poizon label is localized in the tab).
  final String label;

  bool get supportsPriceRefinements => this == alibaba1688 || this == taobao;

  bool supportsKeywordFilters({required bool isImage}) =>
      this == alibaba1688 && !isImage;

  static SearchChannel fromPlatform(String? platform) =>
      values.where((channel) => channel.apiValue == platform).firstOrNull ??
      alibaba1688;
}

/// Price ordering for supported keyword and image searches.
enum SearchSort {
  bestMatch(null),
  priceAsc('PRICE_ASC'),
  priceDesc('PRICE_DESC');

  const SearchSort(this.apiToken);

  final String? apiToken;

  /// The Price button of the sort row: first tap Low to High, then High to
  /// low, then back (website `sort === '_bid2' ? 'bid2' : '_bid2'`).
  SearchSort get nextPriceSort =>
      this == SearchSort.priceAsc ? SearchSort.priceDesc : SearchSort.priceAsc;
}

/// One option of the Filter sheet: label key and the website's filter value.
class SearchFilterOption {
  const SearchFilterOption(this.label, this.value);

  /// English source text of the label.
  final String label;
  final String value;
}

/// The website's supported chips, in display order.
const searchFilterOptions = [
  SearchFilterOption('Ships Today', 'shipInToday'),
  SearchFilterOption('Curated', 'isQqyx'),
  SearchFilterOption('Selection 1688', '1688Selection'),
  SearchFilterOption('Ships in 24 hrs', 'shipIn24Hours'),
  SearchFilterOption('Ships in 48 hrs', 'shipIn48Hours'),
];

const _shippingHours = {
  'shipInToday': 0,
  'shipIn24Hours': 24,
  'shipIn48Hours': 48,
};
const _productAttributes = {'isQqyx', '1688Selection'};
final _prefixedNumber = RegExp(r'^0([box])([0-9a-f]+)$', caseSensitive: false);

/// Mirrors the website's Number-based parser for selling prices in CNY.
num? parseSearchPrice(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final prefixed = _prefixedNumber.firstMatch(text);
  final double? value;
  if (prefixed == null) {
    value = double.tryParse(text);
  } else {
    final radix = switch (prefixed.group(1)!.toLowerCase()) {
      'b' => 2,
      'o' => 8,
      _ => 16,
    };
    value = BigInt.tryParse(prefixed.group(2)!, radix: radix)?.toDouble();
  }
  if (value == null || !value.isFinite || value < 0) return null;
  if (value >= 999999) return 999999;
  return value == value.toInt() ? value.toInt() : value;
}

/// Sort, price range and chips remembered while editing a search.
@immutable
class SearchRefinements {
  const SearchRefinements({
    this.sort = SearchSort.bestMatch,
    this.priceStart = '',
    this.priceEnd = '',
    this.filters = const {},
  });

  final SearchSort sort;

  /// Applied bounds in CNY yuan, displayed as text when the sheet reopens.
  final String priceStart;
  final String priceEnd;
  final Set<String> filters;

  static const none = SearchRefinements();

  /// The Filter badge counts the applicable chips.
  int get filterCount => filters.length;

  int? get shipWithinHours => _shippingHours[_shippingFilter];

  String? get productAttrs {
    final attrs = filters.where(_productAttributes.contains);
    return attrs.isEmpty ? null : attrs.join(',');
  }

  String? get _shippingFilter =>
      filters.where(_shippingHours.containsKey).firstOrNull;

  SearchRefinements toggleFilter(String value) {
    final next = {...filters};
    if (!next.remove(value)) {
      if (_shippingHours.containsKey(value)) {
        next.removeWhere(_shippingHours.containsKey);
      }
      next.add(value);
    }
    return copyWith(filters: next);
  }

  SearchRefinements withPriceInputs(String min, String max) {
    var start = parseSearchPrice(min);
    var end = parseSearchPrice(max);
    // The website treats zero as unset for the maximum. Image search also
    // requires a positive maximum on the wire.
    if (end == 0) end = null;
    if (start != null && end != null && start > end) {
      (start, end) = (end, start);
    }
    return copyWith(
      priceStart: start?.toString() ?? '',
      priceEnd: end?.toString() ?? '',
    );
  }

  SearchRefinements forSearch(SearchChannel channel, {required bool isImage}) {
    if (!channel.supportsPriceRefinements) return none;
    final shipping = _shippingFilter;
    return withPriceInputs(priceStart, priceEnd).copyWith(
      filters: Set.unmodifiable(
        channel.supportsKeywordFilters(isImage: isImage)
            ? filters.where(
                (value) =>
                    value == shipping || _productAttributes.contains(value),
              )
            : const <String>[],
      ),
    );
  }

  SearchRefinements copyWith({
    SearchSort? sort,
    String? priceStart,
    String? priceEnd,
    Set<String>? filters,
  }) => SearchRefinements(
    sort: sort ?? this.sort,
    priceStart: priceStart ?? this.priceStart,
    priceEnd: priceEnd ?? this.priceEnd,
    filters: filters ?? this.filters,
  );

  @override
  bool operator ==(Object other) =>
      other is SearchRefinements &&
      other.sort == sort &&
      other.priceStart == priceStart &&
      other.priceEnd == priceEnd &&
      setEquals(other.filters, filters);

  @override
  int get hashCode =>
      Object.hash(sort, priceStart, priceEnd, Object.hashAllUnordered(filters));
}

/// What a results screen shows: products for a [keyword], or for an uploaded
/// image ([img], an upload id or an https URL). Equal queries share one
/// results provider instance.
@immutable
class SearchQuery {
  const SearchQuery({
    this.keyword = '',
    this.img = '',
    SearchChannel channel = SearchChannel.alibaba1688,
    this._refinements = SearchRefinements.none,
    required this.language,
  }) : channel = img != '' && channel == SearchChannel.poizon
           ? SearchChannel.alibaba1688
           : channel;

  final String keyword;
  final String img;
  final SearchChannel channel;
  final SearchRefinements _refinements;

  /// Only requestable values participate in caching, paging and the badge.
  SearchRefinements get refinements =>
      _refinements.forSearch(channel, isImage: isImage);

  /// Content language tag (`en`, `zh-CN`, ...), for translated titles.
  final String language;

  static const pageSize = 20;

  /// True for an `https://` image URL (sent as `image_url`), false for an
  /// upload id (sent as `uploadId`).
  bool get imageIsUrl =>
      RegExp('^https?://', caseSensitive: false).hasMatch(img);

  bool get isImage => img.isNotEmpty;

  bool get isEmpty => !isImage && keyword.trim().isEmpty;

  SearchQuery copyWith({
    SearchChannel? channel,
    SearchRefinements? refinements,
  }) => SearchQuery(
    keyword: keyword,
    img: img,
    channel: channel ?? this.channel,
    refinements: refinements ?? _refinements,
    language: language,
  );

  @override
  bool operator ==(Object other) =>
      other is SearchQuery &&
      other._requestKeyword == _requestKeyword &&
      other.img == img &&
      other.channel == channel &&
      other.refinements == refinements &&
      other.language == language;

  @override
  int get hashCode =>
      Object.hash(_requestKeyword, img, channel, refinements, language);

  String get _requestKeyword => isImage ? '' : keyword.trim();
}
