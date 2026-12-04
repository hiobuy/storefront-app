import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/ui/toaster.dart';
import '../../product/data/product_request.dart';
import '../data/purchase_order_models.dart';

final _orderTime = DateFormat('yyyy-MM-dd HH:mm:ss', 'en');

/// `2026-11-24 18:42:10` in the device's time zone (the website's dayjs
/// `YYYY-MM-DD HH:mm:ss`).
String formatOrderTime(int epochMillis) =>
    _orderTime.format(DateTime.fromMillisecondsSinceEpoch(epochMillis));

/// Copies [text] and tells the customer, as the website's `copyToClipboard`.
Future<void> copyOrderText(WidgetRef ref, String text) async {
  final toaster = ref.read(toasterProvider);
  try {
    await Clipboard.setData(ClipboardData(text: text));
    toaster.success('Successfully copied to clipboard'.tr());
  } on Object {
    toaster.error('Failed to copy to clipboard'.tr());
  }
}

/// Product page of an order line, or null when the line has no marketplace
/// product ID. Like the website, such a line is not a link, and order lines
/// never open a page outside the app.
VoidCallback? orderItemOpener(
  BuildContext context, {
  required PurchaseOrder order,
  required OrderItem item,
}) {
  final channel = order.platform.trim().toLowerCase();
  final productId = item.productId;
  if (productId == null ||
      productId.isEmpty ||
      !productChannels.contains(channel)) {
    return null;
  }
  return () => unawaited(
    ProductRoute(channel: channel, id: productId).push<void>(context),
  );
}
