import 'dart:convert';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'api.dart';
import 'config.dart';

String ugx(int n) {
  final s = n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return 'UGX $s';
}

class Product {
  final int id;
  final String name;
  final String description;
  final int price;
  final int stock;
  final String? imageUrl;
  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    this.imageUrl,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        name: j['name'],
        description: j['description'] ?? '',
        price: j['price'],
        stock: j['stock'],
        imageUrl: j['image_url'] == null ? null : '$baseUrl${j['image_url']}',
      );
}

/// A photo the user picked, with its bytes loaded for preview and upload.
class PickedImage {
  final XFile file;
  final Uint8List bytes;
  PickedImage(this.file, this.bytes);

  static Future<PickedImage?> pick() async {
    const group = XTypeGroup(
      label: 'Images',
      extensions: ['jpg', 'jpeg', 'png', 'webp'],
      mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
    );
    final f = await openFile(acceptedTypeGroups: [group]);
    if (f == null) return null;
    return PickedImage(f, await f.readAsBytes());
  }

  MediaType get mediaType {
    final n = file.name.toLowerCase();
    if (n.endsWith('.png')) return MediaType('image', 'png');
    if (n.endsWith('.webp')) return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }
}

class ProductsApi {
  static Future<http.Response> _call(Future<http.Response> Function() fn) async {
    final http.Response res;
    try {
      res = await fn().timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiException('Cannot reach the server. Is it running?');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return res;

    var msg = 'Something went wrong';
    try {
      msg = (jsonDecode(res.body) as Map)['error']?.toString() ?? msg;
    } catch (_) {}
    if (res.statusCode == 401) msg = 'Your session expired. Please log in again.';
    throw ApiException(msg);
  }

  static Map<String, String> _auth(String token) => {'Authorization': 'Bearer $token'};

  static Future<List<Product>> mine(String token) async {
    final res = await _call(() => http.get(
          Uri.parse('$baseUrl/api/products/mine/list'),
          headers: _auth(token),
        ));
    final list = jsonDecode(res.body) as List;
    return list.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> create(
    String token, {
    required String name,
    required String description,
    required int price,
    required int stock,
    PickedImage? image,
  }) async {
    await _call(() async {
      final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/products'));
      req.headers.addAll(_auth(token));
      req.fields.addAll({
        'name': name,
        'description': description,
        'price': '$price',
        'stock': '$stock',
      });
      if (image != null) {
        req.files.add(http.MultipartFile.fromBytes(
          'image',
          image.bytes,
          filename: image.file.name,
          contentType: image.mediaType,
        ));
      }
      return http.Response.fromStream(await req.send());
    });
  }

  static Future<void> delete(String token, int id) async {
    await _call(() => http.delete(
          Uri.parse('$baseUrl/api/products/$id'),
          headers: _auth(token),
        ));
  }
}
