import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:pakland/core/constants/image_constant.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/toast_message.dart';
import 'package:pakland/features/authorize_dealers/data/models/dealer_model.dart';
import 'package:pakland/features/authorize_dealers/presentation/controllers/dealers_controller.dart';
import 'package:url_launcher/url_launcher.dart';

// Same palette as SalesCenterScreen.
class _Palette {
  static const bg = Color(0xFFF6F7FB);
  static const cardBg = Colors.white;
  static const ink = Color(0xFF14181F);
  static const inkMuted = Color(0xFF6B7280);
  static const inkFaint = Color(0xFF9AA1AC);
  static const hairline = Color(0xFFE7E9F0);
  static const whatsapp = Color(0xFF1FAF56);
  static const gold = Color(0xFFC9A24B);
  static const goldSoft = Color(0xFFFFF1C6);
  static const callBlue = Color(0xFF1E88E5);
  static const mailRed = Color(0xFFE5533D);
}

class AuthorizeDealorsScreen extends StatefulWidget {
  const AuthorizeDealorsScreen({super.key});

  @override
  State<AuthorizeDealorsScreen> createState() => _AuthorizeDealorsScreenState();
}

class _AuthorizeDealorsScreenState extends State<AuthorizeDealorsScreen> {
  late final DealersController controller;

  @override
  void initState() {
    super.initState();
    // Controller memory me rehta hai: dobara khulne par purani list aur
    // pictures foran dikhti hain, aur peeche se list update hoti rehti hai.
    final existed = Get.isRegistered<DealersController>();
    controller = Get.put(DealersController(), permanent: true);
    if (existed) controller.fetchDealers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.precacheImages(context);
    });
  }

  // ───────────────────────── Actions ─────────────────────────

  Future<void> _launch(Uri uri, String errorMessage) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) showTopSnackBar(context, errorMessage, Colors.red);
    } catch (_) {
      if (mounted) showTopSnackBar(context, errorMessage, Colors.red);
    }
  }

  void _call(String number) {
    final cleaned = number.replaceAll(RegExp(r'[^0-9+]'), '');
    _launch(Uri(scheme: 'tel', path: cleaned), 'Unable to open dialer');
  }

  void _email(String email) {
    _launch(Uri(scheme: 'mailto', path: email), 'Unable to open email app');
  }

  String _waNumber(String raw) {
    final d = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (d.startsWith('+')) return d.substring(1);
    if (d.startsWith('00')) return d.substring(2);
    if (d.startsWith('0')) return '92${d.substring(1)}';
    return d;
  }

  Future<void> _openWhatsApp(String number) async {
    final n = _waNumber(number);
    try {
      final ok = await launchUrl(
        Uri.parse('whatsapp://send?phone=$n'),
        mode: LaunchMode.externalApplication,
      );
      if (ok) return;
    } catch (_) {}
    await _launch(Uri.parse('https://wa.me/$n'), 'Unable to open WhatsApp');
  }

  Future<void> _openMaps(String address) async {
    final enc = Uri.encodeComponent(address);
    await _launch(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$enc'),
      'Unable to open maps',
    );
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) showTopSnackBar(context, 'Copied to clipboard', Colors.green);
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final h = mq.size.height;
    // Wide screens (tablet / TV) par fonts / paddings bohat bade na hon.
    final sw = math.min(w, 480.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.appColor,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _Palette.bg,
        body: Column(
          children: [
            _buildHeader(w, sw, h),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    children: [
                      _searchBar(sw),
                      _cityChips(sw),
                      Expanded(child: _content(sw, h)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Header ─────────────────────────

  Widget _buildHeader(double w, double sw, double h) {
    final canPop = Navigator.of(context).canPop();
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.appColor,
            Color.lerp(AppColors.appColor, Colors.black, 0.28)!,
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.appColor.withOpacity(0.30),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -sw * 0.22,
            right: -sw * 0.16,
            child: Container(
              width: sw * 0.6,
              height: sw * 0.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            bottom: -sw * 0.28,
            left: -sw * 0.12,
            child: Container(
              width: sw * 0.42,
              height: sw * 0.42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.045),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withOpacity(0.06),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  sw * 0.03, h * 0.012, sw * 0.045, h * 0.026),
              child: Row(
                children: [
                  if (canPop)
                    Material(
                      color: Colors.white.withOpacity(0.12),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Padding(
                          padding: EdgeInsets.all(sw * 0.022),
                          child: Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: sw * 0.048),
                        ),
                      ),
                    ),
                  SizedBox(width: sw * 0.032),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Authorized Dealers',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: sw * 0.056,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: h * 0.004),
                        Text(
                          'Verified partners you can trust',
                          style: TextStyle(
                            fontSize: sw * 0.031,
                            color: Colors.white.withOpacity(0.75),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: sw * 0.032, vertical: h * 0.009),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(sw * 0.06),
                      border: Border.all(color: Colors.white.withOpacity(0.22)),
                    ),
                    child: Obx(() => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.workspace_premium_rounded,
                            color: Colors.white.withOpacity(0.95),
                            size: sw * 0.045),
                        SizedBox(width: sw * 0.016),
                        Text(
                          '${controller.dealers.length}',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: sw * 0.034,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    )),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Content ─────────────────────────

  Widget _content(double sw, double h) {
    return Obx(() {
      if (controller.isLoading.value && controller.dealers.isEmpty) {
        return _loadingState(sw);
      }
      if (controller.errorMessage.value.isNotEmpty &&
          controller.dealers.isEmpty) {
        return _errorState(sw, controller.errorMessage.value);
      }

      final list = controller.filteredDealers;
      if (list.isEmpty) return _emptyState(sw);

      return RefreshIndicator(
        color: AppColors.appColor,
        onRefresh: controller.fetchDealers,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Wide screen (tablet / TV / landscape) par multi-column grid.
            final cw = constraints.maxWidth;
            final cols = cw >= 900 ? 3 : (cw >= 600 ? 2 : 1);
            final rowCount = (list.length / cols).ceil();

            return ListView.separated(
              cacheExtent: 1500,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                sw * 0.045,
                h * 0.012,
                sw * 0.045,
                h * 0.04 + MediaQuery.of(context).padding.bottom,
              ),
              itemCount: rowCount,
              separatorBuilder: (_, __) => SizedBox(height: h * 0.02),
              itemBuilder: (context, row) {
                Widget cardAt(int i) => KeyedSubtree(
                  key: ValueKey('dealer_${list[i].idNo}_${list[i].memberName}'),
                  child: _DealerCard(
                    dealer: list[i],
                    screenWidth: sw,
                    onDetails: () => _showDetails(list[i]),
                    onCall: () => _call(list[i].mobileNo),
                    onEmail: () => _email(list[i].emailAddress),
                    onWhatsApp: () => _openWhatsApp(list[i].whatsappNo),
                    onMap: () => _openMaps(list[i].address),
                  ),
                );

                if (cols == 1) return cardAt(row);

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var j = 0; j < cols; j++) ...[
                        if (j > 0) SizedBox(width: sw * 0.03),
                        Expanded(
                          child: (row * cols + j) < list.length
                              ? cardAt(row * cols + j)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      );
    });
  }

  // ───────────────────────── Search ─────────────────────────

  Widget _searchBar(double sw) {
    return Padding(
      padding: EdgeInsets.fromLTRB(sw * 0.045, sw * 0.045, sw * 0.045, sw * 0.02),
      child: Container(
        decoration: BoxDecoration(
          color: _Palette.cardBg,
          borderRadius: BorderRadius.circular(sw * 0.045),
          border: Border.all(color: _Palette.hairline),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.045),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: TextField(
          onChanged: (v) => controller.searchQuery.value = v,
          cursorColor: AppColors.appColor,
          style: TextStyle(
            fontSize: sw * 0.0355,
            fontWeight: FontWeight.w600,
            color: _Palette.ink,
            letterSpacing: 0.1,
          ),
          decoration: InputDecoration(
            hintText: 'Search by name, city, phone…',
            hintStyle: TextStyle(
              fontSize: sw * 0.0345,
              fontWeight: FontWeight.w500,
              color: _Palette.inkFaint,
            ),
            prefixIcon: Icon(Icons.search_rounded,
                color: AppColors.appColor, size: sw * 0.058),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: sw * 0.04),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── City chips ─────────────────────────

  Widget _cityChips(double sw) {
    return Obx(() {
      final cities = controller.cities;
      if (cities.length < 2) return const SizedBox.shrink();
      final options = ['All', ...cities];
      final selected = controller.selectedCity.value;

      return SizedBox(
        height: sw * 0.115,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(sw * 0.045, sw * 0.008, sw * 0.045, sw * 0.012),
          itemCount: options.length,
          separatorBuilder: (_, __) => SizedBox(width: sw * 0.02),
          itemBuilder: (context, i) {
            final label = options[i];
            final isSel = label.toLowerCase() == selected.toLowerCase();
            return GestureDetector(
              onTap: () => controller.selectedCity.value = label,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: sw * 0.042),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSel ? AppColors.appColor : _Palette.cardBg,
                  borderRadius: BorderRadius.circular(sw * 0.06),
                  border: Border.all(
                    color: isSel ? AppColors.appColor : _Palette.hairline,
                  ),
                  boxShadow: isSel
                      ? [
                    BoxShadow(
                      color: AppColors.appColor.withOpacity(0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                      : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: sw * 0.032,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                    color: isSel ? Colors.white : _Palette.ink,
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  // ───────────────────────── Detail sheet ─────────────────────────

  void _showDetails(DealerModel d) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (sheetContext) {
        final maxH = MediaQuery.of(sheetContext).size.height * 0.88;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Container(
            decoration: const BoxDecoration(
              color: _Palette.cardBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gradient header, same look as the card header.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.appColor,
                          Color.lerp(AppColors.appColor, Colors.black, 0.28)!,
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _DealerAvatar(dealer: d, size: 96),
                        const SizedBox(height: 12),
                        Text(
                          d.memberName.isEmpty ? 'Unnamed Dealer' : d.memberName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _pill(
                              Icons.workspace_premium_rounded,
                              'Authorized Dealer',
                              _Palette.goldSoft,
                              Colors.white.withOpacity(0.14),
                            ),
                            if (d.cityLabel.isNotEmpty)
                              _pill(
                                Icons.location_city_rounded,
                                d.cityLabel,
                                Colors.white,
                                Colors.white.withOpacity(0.14),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 2.5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _Palette.gold.withOpacity(0.0),
                          _Palette.gold.withOpacity(0.85),
                          _Palette.gold.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        children: [
                          if (d.address.isNotEmpty)
                            _sheetTile(
                              icon: Icons.location_on_rounded,
                              color: AppColors.appColor,
                              label: 'Address',
                              value: d.address,
                              onTap: () => _openMaps(d.address),
                            ),
                          _sheetTile(
                            icon: Icons.call_rounded,
                            color: _Palette.callBlue,
                            label: 'Mobile',
                            value: d.mobileNo,
                            onTap: () => _call(d.mobileNo),
                          ),
                          _sheetTile(
                            icon: Icons.chat_rounded,
                            color: _Palette.whatsapp,
                            label: 'WhatsApp',
                            value: d.whatsappNo,
                            onTap: () => _openWhatsApp(d.whatsappNo),
                          ),
                          _sheetTile(
                            icon: Icons.mail_rounded,
                            color: _Palette.mailRed,
                            label: 'Email',
                            value: d.emailAddress,
                            onTap: () => _email(d.emailAddress),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pill(IconData icon, String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final available = value.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: available ? color.withOpacity(0.07) : const Color(0xFFF3F5F8),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: available ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: available ? color : const Color(0xFFE3E7ED),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: available ? color : _Palette.inkFaint,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        available ? value : 'N/A',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: available ? _Palette.ink : _Palette.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                if (available) ...[
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _copy(value),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.copy_rounded,
                          size: 18, color: _Palette.inkMuted),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.north_east_rounded,
                        size: 16, color: Colors.white),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── States ─────────────────────────

  Widget _loadingState(double sw) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset('assets/images/loading.json', width: 150, height: 150),
          const SizedBox(height: 16),
          Text(
            'Loading dealers…',
            style: TextStyle(
              color: _Palette.inkMuted,
              fontWeight: FontWeight.w600,
              fontSize: sw * 0.033,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(double sw) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(sw * 0.065),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppColors.appColor.withOpacity(0.12),
                  AppColors.appColor.withOpacity(0.015),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.storefront_rounded,
                size: sw * 0.14, color: AppColors.appColor),
          ),
          SizedBox(height: sw * 0.055),
          Text(
            'No dealers found',
            style: TextStyle(
              color: _Palette.ink,
              fontWeight: FontWeight.w800,
              fontSize: sw * 0.047,
              letterSpacing: 0.1,
            ),
          ),
          SizedBox(height: sw * 0.022),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sw * 0.14),
            child: Text(
              'Try a different search or city.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _Palette.inkFaint,
                fontSize: sw * 0.033,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: sw * 0.12),
        ],
      ),
    );
  }

  Widget _errorState(double sw, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(sw * 0.065),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppColors.errorColor.withOpacity(0.14),
                  AppColors.errorColor.withOpacity(0.015),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.cloud_off_rounded,
                size: sw * 0.14, color: AppColors.errorColor),
          ),
          SizedBox(height: sw * 0.055),
          Text(
            'Something went wrong',
            style: TextStyle(
              color: _Palette.ink,
              fontWeight: FontWeight.w800,
              fontSize: sw * 0.047,
              letterSpacing: 0.1,
            ),
          ),
          SizedBox(height: sw * 0.022),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sw * 0.14),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _Palette.inkFaint,
                fontSize: sw * 0.033,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: sw * 0.055),
          ElevatedButton.icon(
            onPressed: controller.fetchDealers,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.appColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
          SizedBox(height: sw * 0.12),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════
//  Dealer card (same structure as SalesCenter's _BranchCard)
// ═════════════════════════════════════════════════════════════

class _DealerCard extends StatefulWidget {
  final DealerModel dealer;
  final double screenWidth;
  final VoidCallback onDetails, onCall, onEmail, onWhatsApp, onMap;

  const _DealerCard({
    required this.dealer,
    required this.screenWidth,
    required this.onDetails,
    required this.onCall,
    required this.onEmail,
    required this.onWhatsApp,
    required this.onMap,
  });

  @override
  State<_DealerCard> createState() => _DealerCardState();
}

class _DealerCardState extends State<_DealerCard> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.screenWidth;
    final d = widget.dealer;
    final hasAnyContact = d.address.isNotEmpty ||
        d.mobileNo.isNotEmpty ||
        d.emailAddress.isNotEmpty ||
        d.whatsappNo.isNotEmpty;

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: _Palette.cardBg,
          borderRadius: BorderRadius.circular(w * 0.05),
          border: Border.all(color: _Palette.hairline),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.045),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gradient header (tap => details)
            Material(
              color: Colors.transparent,
              child: Ink(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.appColor,
                      Color.lerp(AppColors.appColor, Colors.black, 0.22)!,
                    ],
                  ),
                ),
                child: InkWell(
                  splashColor: Colors.white.withOpacity(0.10),
                  highlightColor: Colors.white.withOpacity(0.05),
                  onTap: widget.onDetails,
                  onHighlightChanged: _setPressed,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: w * 0.042, vertical: w * 0.034),
                    child: Row(
                      children: [
                        _DealerAvatar(dealer: d, size: w * 0.13),
                        SizedBox(width: w * 0.032),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.memberName.isEmpty
                                    ? 'Unnamed Dealer'
                                    : d.memberName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: w * 0.043,
                                  letterSpacing: 0.15,
                                ),
                              ),
                              SizedBox(height: w * 0.01),
                              Row(
                                children: [
                                  Icon(Icons.workspace_premium_rounded,
                                      size: w * 0.037, color: _Palette.goldSoft),
                                  SizedBox(width: w * 0.01),
                                  Flexible(
                                    child: Text(
                                      d.cityLabel.isEmpty
                                          ? 'Authorized Dealer'
                                          : 'Authorized Dealer  •  ${d.cityLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: w * 0.03,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withOpacity(0.8),
                                        letterSpacing: 0.15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: Colors.white.withOpacity(0.6),
                            size: w * 0.06),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Gold fade line
            Container(
              height: 2.5,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _Palette.gold.withOpacity(0.0),
                    _Palette.gold.withOpacity(0.85),
                    _Palette.gold.withOpacity(0.0),
                  ],
                ),
              ),
            ),
            // Contact rows
            Padding(
              padding:
              EdgeInsets.fromLTRB(w * 0.042, w * 0.038, w * 0.042, w * 0.03),
              child: !hasAnyContact
                  ? Padding(
                padding: EdgeInsets.symmetric(vertical: w * 0.02),
                child: Text(
                  'No contact details available',
                  style: TextStyle(
                    fontSize: w * 0.033,
                    color: _Palette.inkFaint,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _rows(w, d),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _rows(double w, DealerModel d) {
    final rows = <Widget>[];
    void add(Widget row) {
      if (rows.isNotEmpty) rows.add(_fadeDivider(w));
      rows.add(row);
    }

    if (d.address.isNotEmpty) {
      add(_ContactRow(
        icon: Icons.location_on_rounded,
        label: d.address,
        screenWidth: w,
        onTap: widget.onMap,
        onHighlight: _setPressed,
        trailing: Icon(Icons.chevron_right_rounded,
            color: _Palette.inkFaint, size: w * 0.05),
      ));
    }
    if (d.mobileNo.isNotEmpty) {
      add(_ContactRow(
        icon: Icons.phone_rounded,
        label: d.mobileNo,
        screenWidth: w,
        onTap: widget.onCall,
        onHighlight: _setPressed,
      ));
    }
    if (d.emailAddress.isNotEmpty) {
      add(_ContactRow(
        icon: Icons.email_rounded,
        label: d.emailAddress,
        screenWidth: w,
        onTap: widget.onEmail,
        onHighlight: _setPressed,
      ));
    }
    if (d.whatsappNo.isNotEmpty) {
      add(_ContactRow(
        imagePath: ImageConstant.whatsapp,
        label: d.whatsappNo,
        screenWidth: w,
        onTap: widget.onWhatsApp,
        onHighlight: _setPressed,
        iconColor: _Palette.whatsapp,
      ));
    }
    return rows;
  }

  Widget _fadeDivider(double w) => Padding(
    padding: EdgeInsets.symmetric(vertical: w * 0.008),
    child: Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            _Palette.hairline,
            _Palette.hairline,
            Colors.transparent,
          ],
          stops: const [0.0, 0.06, 0.94, 1.0],
        ),
      ),
    ),
  );
}

class _ContactRow extends StatelessWidget {
  final IconData? icon;
  final String? imagePath;
  final String label;
  final double screenWidth;
  final VoidCallback onTap;
  final Color? iconColor;
  final Widget? trailing;
  final ValueChanged<bool>? onHighlight;

  const _ContactRow({
    this.icon,
    this.imagePath,
    required this.label,
    required this.screenWidth,
    required this.onTap,
    this.iconColor,
    this.trailing,
    this.onHighlight,
  });

  @override
  Widget build(BuildContext context) {
    final w = screenWidth;
    final color = iconColor ?? AppColors.appColor;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(w * 0.03),
      child: InkWell(
        borderRadius: BorderRadius.circular(w * 0.03),
        onTap: onTap,
        onHighlightChanged: onHighlight,
        splashColor: color.withOpacity(0.08),
        highlightColor: color.withOpacity(0.05),
        child: Padding(
          padding:
          EdgeInsets.symmetric(vertical: w * 0.018, horizontal: w * 0.008),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(w * 0.024),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(w * 0.028),
                ),
                child: imagePath != null
                    ? Image.asset(imagePath!, height: w * 0.044, width: w * 0.044)
                    : Icon(icon, size: w * 0.044, color: color),
              ),
              SizedBox(width: w * 0.032),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: w * 0.0355,
                    color: _Palette.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════
//  Avatar (gold ring, cached image, initial fallback)
// ═════════════════════════════════════════════════════════════

class _DealerAvatar extends StatelessWidget {
  final DealerModel dealer;
  final double size;

  const _DealerAvatar({required this.dealer, required this.size});

  @override
  Widget build(BuildContext context) {
    final url = dealer.pictureUrl;
    final initial = dealer.memberName.isNotEmpty
        ? dealer.memberName[0].toUpperCase()
        : '?';

    Widget initialBox() => Container(
      color: const Color(0xFFE9EEF3),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w800,
          color: AppColors.appColor,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Palette.gold, _Palette.goldSoft],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child: ClipOval(
          child: url.isEmpty
              ? initialBox()
          // precache ki hui image memory se foran aati hai (no flicker).
              : Image(
            image: CachedNetworkImageProvider(url),
            fit: BoxFit.cover,
            width: size,
            height: size,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, sync) {
              if (sync || frame != null) return child;
              return initialBox();
            },
            errorBuilder: (_, __, ___) => initialBox(),
          ),
        ),
      ),
    );
  }
}