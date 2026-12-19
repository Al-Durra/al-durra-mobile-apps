import 'dart:async';

import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell_tabs.dart';
import '../../config/language/locale_keys.g.dart';
import '../../features/cart/cubit/cart_cubit.dart';
import 'cart_flight.dart';

/// Adds to the cart from anywhere: on success the image flies to the cart;
/// on refusal (`cart.maxReached`, `cart.unavailable`) the reason shows instead.
Future<bool> addToCart(
  BuildContext context, {
  required int variantId,
  int quantity = 1,
  required BuildContext imageContext,
  required Widget flyingImage,
}) async {
  final cart = context.read<CartCubit>();
  final previous = cart.state.count;
  final failure = await cart.add(variantId, quantity: quantity);
  if (failure != null) {
    MessageUtils.showFailure(failure);
    return false;
  }
  if (imageContext.mounted) {
    unawaited(CartFlight.launch(source: imageContext, image: flyingImage, previousCount: previous));
  }
  MessageUtils.showSnackBar(
    LocaleKeys.web_product_added,
    type: MessageType.success,
    action: SnackBarAction(
      label: LocaleKeys.app_product_viewCart.tr(),
      textColor: Colors.white,
      onPressed: () {
        Go.popToFirst();
        ShellTabs.select(ShellTab.cart);
      },
    ),
  );
  return true;
}
