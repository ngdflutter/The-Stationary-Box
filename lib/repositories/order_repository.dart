import 'dart:developer';

import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/api_client.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:active_ecommerce_flutter/data_model/order_mini_response.dart';
import 'package:active_ecommerce_flutter/data_model/order_detail_response.dart';
import 'package:active_ecommerce_flutter/data_model/order_item_response.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';

class OrderRepository {
  Future<OrderMiniResponse> getOrderList(
      {page = 1, payment_status = "", delivery_status = ""}) async {
    Uri url = Uri.parse("${AppConfig.BASE_URL}/purchase-history/" +
        "${user_id.$}" +
        "?page=${page}&payment_status=${payment_status}&delivery_status=${delivery_status}");

    final response = await http.get(url, headers: {
      "App-Language": app_language.$,
    });
    print("url:====${response.body}=====${user_id.$}" + url.toString());
    return orderMiniResponseFromJson(response.body);
  }

  Future<OrderDetailResponse> getOrderDetails({@required int id = 0}) async {
    Uri url = Uri.parse(
        "${AppConfig.BASE_URL}/purchase-history-details/" + id.toString());

    final response = await http.get(url, headers: {
      "App-Language": app_language.$,
    });
    //print("url:" +url.toString());
    log("ORDER_DETAILS====$url====${response.body}");
    return orderDetailResponseFromJson(response.body);
  }

  Future<OrderItemResponse> getOrderItems({@required int id = 0}) async {
    Uri url = Uri.parse(
        "${AppConfig.BASE_URL}/purchase-history-items/" + id.toString());
    final response = await http.get(url, headers: {
      "App-Language": app_language.$,
    });
    log("OrderItems====$url====${response.body}:");

    return orderItemlResponseFromJson(response.body);
  }
}
