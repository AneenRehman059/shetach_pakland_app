import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:pakland/features/authorize_dealers/data/models/dealer_model.dart';
import 'package:pakland/features/authorize_dealers/data/repositories/dealers_repo.dart';

class DealersController extends GetxController {
  final DealersRepository _repo = DealersRepository();
  final GetStorage _storage = GetStorage();
  static const String _cacheKey = 'dealers_cache_v2';

  final dealers = <DealerModel>[].obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final searchQuery = ''.obs;
  final selectedCity = 'All'.obs;

  /// Dealers me maujood unique shehron ki list (A-Z).
  List<String> get cities {
    final map = <String, String>{};
    for (final d in dealers) {
      if (d.city.isEmpty) continue;
      map.putIfAbsent(d.city.toLowerCase(), () => d.cityLabel);
    }
    return map.values.toList()..sort();
  }

  List<DealerModel> get filteredDealers {
    final q = searchQuery.value.trim().toLowerCase();
    final city = selectedCity.value;
    return dealers.where((d) {
      if (city != 'All' && d.city.toLowerCase() != city.toLowerCase()) {
        return false;
      }
      if (q.isEmpty) return true;
      return d.memberName.toLowerCase().contains(q) ||
          d.mobileNo.toLowerCase().contains(q) ||
          d.whatsappNo.toLowerCase().contains(q) ||
          d.emailAddress.toLowerCase().contains(q) ||
          d.address.toLowerCase().contains(q) ||
          d.city.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    _loadCache(); // foran purani list dikha do
    fetchDealers(); // phir background me update
  }

  List<DealerModel> _parse(List raw) => raw
      .whereType<Map>()
      .map((e) => DealerModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();

  void _loadCache() {
    try {
      final data = _storage.read(_cacheKey);
      if (data is List && data.isNotEmpty) {
        dealers.value = _parse(data);
        precacheImages();
      }
    } catch (_) {}
  }

  Future<void> fetchDealers() async {
    try {
      if (dealers.isEmpty) isLoading.value = true;
      errorMessage.value = '';
      final raw = await _repo.fetchDealersRaw();
      dealers.value = _parse(raw);
      _storage.write(_cacheKey, raw);
      precacheImages();
    } catch (e) {
      // Cache maujood ho to error nahi dikhana.
      if (dealers.isEmpty) {
        errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Saari pictures ko memory me pehle se load kar leta hai, taake screen
  /// khulte hi foran dikhein (placeholder / dobara load nazar na aaye).
  void precacheImages([BuildContext? context]) {
    final ctx = context ?? Get.context;
    if (ctx == null) return;
    for (final d in dealers) {
      final url = d.pictureUrl;
      if (url.isEmpty) continue;
      precacheImage(
        CachedNetworkImageProvider(url),
        ctx,
        onError: (_, __) {},
      );
    }
  }
}