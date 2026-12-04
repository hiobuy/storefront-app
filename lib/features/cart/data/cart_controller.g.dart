// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cart state of the Cart tab (`GET /api/cart`) and its writes. Every write
/// refreshes the cart badge.

@ProviderFor(CartController)
final cartControllerProvider = CartControllerProvider._();

/// Cart state of the Cart tab (`GET /api/cart`) and its writes. Every write
/// refreshes the cart badge.
final class CartControllerProvider
    extends $AsyncNotifierProvider<CartController, CartSnapshot> {
  /// Cart state of the Cart tab (`GET /api/cart`) and its writes. Every write
  /// refreshes the cart badge.
  CartControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'cartControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartControllerHash();

  @$internal
  @override
  CartController create() => CartController();
}

String _$cartControllerHash() => r'17c2372ffe755976751aff6d48ea5941938a329e';

/// Cart state of the Cart tab (`GET /api/cart`) and its writes. Every write
/// refreshes the cart badge.

abstract class _$CartController extends $AsyncNotifier<CartSnapshot> {
  FutureOr<CartSnapshot> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<CartSnapshot>, CartSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CartSnapshot>, CartSnapshot>,
              AsyncValue<CartSnapshot>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
