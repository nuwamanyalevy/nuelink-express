import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api.dart';
import 'config.dart';
import 'products_api.dart';

class Listing {
  final Product product;
  final String sellerName;
  Listing(this.product, this.sellerName);
}

class CatalogApi {
  /// Public product list (newest first, in-stock only). Optional search text.
  static Future<List<Listing>> search({String q = ''}) async {
    final http.Response res;
    try {
      res = await http
          .get(Uri.parse('$baseUrl/api/products').replace(queryParameters: {'q': q}))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Cannot reach the server. Is it running?');
    }
    if (res.statusCode != 200) throw ApiException('Could not load products');
    final list = jsonDecode(res.body) as List;
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      return Listing(Product.fromJson(m), m['seller_name']?.toString() ?? '');
    }).toList();
  }

  /// One product by id, or null if it no longer exists.
  static Future<Listing?> byId(int id) async {
    final http.Response res;
    try {
      res = await http
          .get(Uri.parse('$baseUrl/api/products/$id'))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Cannot reach the server. Is it running?');
    }
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw ApiException('Could not load favourites');
    final m = jsonDecode(res.body) as Map<String, dynamic>;
    return Listing(Product.fromJson(m), m['seller_name']?.toString() ?? '');
  }
}
