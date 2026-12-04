import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/temporary_image.dart';
import '../../../gen/api.dart';
import 'search_product.dart';
import 'search_query.dart';

part 'search_repository.g.dart';

/// Product search and image upload (`/api/products/search`,
/// `/api/products/search-by-image`, `/api/uploads/images`). Failures are
/// `ApiFailure`s.
class SearchRepository {
  const SearchRepository(this._api);

  final Api _api;

  /// `POST /api/products/search` (public), with channel-supported refinements.
  /// Dewu (POIZON) pages after the first send the previous [cursor] as
  /// `start_id`; the server then ignores [page].
  Future<ProductSearchPage> searchKeyword(
    SearchQuery query,
    int page, {
    String? cursor,
  }) async {
    final poizon = query.channel == SearchChannel.poizon;
    final refinements = query.refinements;
    final sort = refinements.sort.apiToken;
    final shipping = refinements.shipWithinHours;
    final response = await guardApi(
      () => _api.products.searchPurchaseProducts(
        body: SearchPurchaseProductsRequest(
          channel: SearchPurchaseProductsRequestChannel.fromJson(
            query.channel.apiValue,
          ),
          keyword: query.keyword.trim(),
          sort: sort == null
              ? null
              : SearchPurchaseProductsRequestSort.fromJson(sort),
          priceStart: num.tryParse(refinements.priceStart),
          priceEnd: num.tryParse(refinements.priceEnd),
          shipWithinHours: shipping == null
              ? null
              : SearchPurchaseProductsRequestShipWithinHours.fromJson(shipping),
          productAttrs: refinements.productAttrs,
          page: page,
          pageSize: SearchQuery.pageSize,
          startId: poizon && page > 1 ? cursor : null,
          language: query.language,
        ),
      ),
    );
    final data = response.data;
    final items = [
      for (final item in data.items)
        SearchProduct(
          id: item.id,
          channel: item.channel,
          title: localizedText(item.title, query.language),
          sourceUrl: item.sourceUrl,
          imageUrl: item.images.isEmpty ? null : item.images.first,
          priceCnyCents: item.price.unitPriceCents,
        ),
    ];
    if (poizon) {
      return ProductSearchPage.fromCursor(
        items: items,
        nextCursor: data.nextCursor,
      );
    }
    return ProductSearchPage.fromResponse(
      items: items,
      page: data.page,
      pageSize: data.pageSize,
      total: data.total,
    );
  }

  /// `POST /api/products/search-by-image` (needs a session). [SearchQuery.img]
  /// is an upload id, or an https URL sent as `image_url`.
  Future<ProductSearchPage> searchImage(SearchQuery query, int page) async {
    final refinements = query.refinements;
    final sort = refinements.sort.apiToken;
    final response = await guardApi(
      () => _api.products.searchProductsByImage(
        body: SearchProductsByImageRequest(
          channel: SearchProductsByImageRequestChannel.fromJson(
            query.channel.apiValue,
          ),
          imageUrl: query.imageIsUrl ? query.img : null,
          uploadId: query.imageIsUrl ? null : query.img,
          sort: sort == null
              ? null
              : SearchProductsByImageRequestSort.fromJson(sort),
          priceStart: num.tryParse(refinements.priceStart),
          priceEnd: num.tryParse(refinements.priceEnd),
          page: page,
          pageSize: SearchQuery.pageSize,
          language: query.language,
        ),
      ),
    );
    final data = response.data;
    return ProductSearchPage.fromResponse(
      items: [
        for (final item in data.items)
          SearchProduct(
            id: item.id,
            channel: item.channel,
            title: localizedText(item.title, query.language),
            sourceUrl: item.sourceUrl,
            imageUrl: item.images.isEmpty ? null : item.images.first,
            priceCnyCents: item.price.unitPriceCents,
          ),
      ],
      page: data.page,
      pageSize: data.pageSize,
      total: data.total,
    );
  }

  /// One page for [query]: image search when it has an image, else keyword.
  /// A query with neither keyword nor image is empty without a request, as
  /// on the website.
  /// [cursor] is the previous page's [ProductSearchPage.nextCursor].
  Future<ProductSearchPage> search(
    SearchQuery query,
    int page, {
    String? cursor,
  }) async {
    if (query.isEmpty) {
      return const ProductSearchPage(items: [], hasMore: false);
    }
    return query.isImage
        ? searchImage(query, page)
        : searchKeyword(query, page, cursor: cursor);
  }

  /// `POST /api/uploads/images` with `temporary=true`: the id to search with.
  Future<String> uploadSearchImage(List<int> jpegBytes) =>
      uploadTemporaryJpeg(_api, jpegBytes, filename: 'search.jpg');

  /// The uploaded image (`GET /api/uploads/images/{id}`, owner only).
  Future<List<int>> readUploadedImage(String id) =>
      guardApi(() => _api.uploads.readClientImage(id: id));
}

@Riverpod(keepAlive: true)
SearchRepository searchRepository(Ref ref) =>
    SearchRepository(ref.watch(apiProvider));
