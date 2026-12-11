import 'package:active_ecommerce_flutter/app_config.dart';
import 'package:active_ecommerce_flutter/helpers/api_client.dart' as http;

import 'package:active_ecommerce_flutter/data_model/search_suggestion_response.dart';
import 'package:active_ecommerce_flutter/helpers/shared_value_helper.dart';

class SearchRepository {
  Future<List<SearchSuggestionResponse>> getSearchSuggestionListResponse(
      {query_key = "", type = "product"}) async {
    final url = Uri.parse("${AppConfig.BASE_URL}/get-search-suggestions")
        .replace(queryParameters: {
      "query_key": query_key.toString(),
      "type": type.toString(),
    });

    try {
      final response = await http.get(
        url,
        headers: {
          "App-Language": app_language.$,
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return [];
      }

      return searchSuggestionResponseFromJson(response.body);
    } catch (_) {
      // A failed suggestion request should dismiss autocomplete's loader.
      return [];
    }
  }
}
