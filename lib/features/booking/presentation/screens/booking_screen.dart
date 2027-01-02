import 'dart:math' as math;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pakland/core/widgets/responsive_body.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/countries.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:get/get.dart';
import 'package:pakland/core/constants/image_constant.dart';
import 'package:pakland/core/theme/colors.dart';
import 'package:pakland/core/widgets/app_header_bar.dart';
import 'package:pakland/core/widgets/custom_buttons.dart';
import 'package:pakland/core/widgets/toast_message.dart';
import 'package:pakland/features/auth/presentation/controllers/communication_policy_controller.dart';
import 'package:pakland/features/company/presentation/controllers/get_projects_controller.dart';

import '../../../verify_booking_otp/presentation/screens/verify_booking_otp_screen.dart';

class BookingScreen extends StatefulWidget {
  final String? initialBranchCode;
  final String? initialProject;
  final String? initialBlockNo;
  final String? initialBlock;
  final String? initialPlotSize;
  final String? initialPlotNature;
  final String? initialPlotType;
  final String? initialPlotTypeCode;
  final String? initialPlotNo;

  const BookingScreen({
    super.key,
    this.initialBranchCode,
    this.initialProject,
    this.initialBlockNo,
    this.initialBlock,
    this.initialPlotSize,
    this.initialPlotNature,
    this.initialPlotType,
    this.initialPlotTypeCode,
    this.initialPlotNo,
  });

  bool get hasPrefill =>
      (initialProject ?? '').isNotEmpty ||
          (initialBranchCode ?? '').isNotEmpty ||
          (initialPlotSize ?? '').isNotEmpty ||
          (initialPlotNature ?? '').isNotEmpty ||
          (initialPlotType ?? '').isNotEmpty ||
          (initialPlotTypeCode ?? '').isNotEmpty ||
          (initialPlotNo ?? '').isNotEmpty;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _Metrics {
  final double pagePad;
  final double cardPad;
  final double rowGap;
  final double colGap;
  final double labelH;
  final double buttonH;
  final double belowGap;
  final double minField;
  final double maxField;

  const _Metrics({
    required this.pagePad,
    required this.cardPad,
    required this.rowGap,
    required this.colGap,
    required this.labelH,
    required this.buttonH,
    required this.belowGap,
    required this.minField,
    required this.maxField,
  });

  static const normal = _Metrics(
    pagePad: 14, cardPad: 14, rowGap: 12, colGap: 12, labelH: 22,
    buttonH: 50, belowGap: 14, minField: 38, maxField: 50,
  );

  static const dense = _Metrics(
    pagePad: 8, cardPad: 10, rowGap: 8, colGap: 8, labelH: 20,
    buttonH: 44, belowGap: 8, minField: 34, maxField: 46,
  );

  _Metrics withLabelH(double v) => _Metrics(
    pagePad: pagePad,
    cardPad: cardPad,
    rowGap: rowGap,
    colGap: colGap,
    labelH: v,
    buttonH: buttonH,
    belowGap: belowGap,
    minField: minField,
    maxField: maxField,
  );

  /// Height of everything except the input fields themselves.
  double fixed(int rows) =>
      pagePad * 2 +
          cardPad * 2 +
          labelH * rows +
          rowGap * (rows - 1) +
          belowGap +
          buttonH;
}

class _BookingScreenState extends State<BookingScreen> {
  static const double _fieldRadius = 12;
  static const double _bannerHeight = 58;
  static const double _labelFontSize = 12.5;
  static const double _labelLineHeight = 1.3;

  // Spacing set + column count chosen per build (see build()).
  _Metrics _m = _Metrics.normal;
  int _cols = 2;

  static const Color _fieldBorder = Color(0xFFDCE3EC);
  static const Color _fieldFill = Color(0xFFF8FAFC);

  String? selectedProject;
  String? selectedBlock;
  String? selectedPlotNatureCode;
  String? selectedPlotType;
  String? selectedPlotSize;

  bool _submitted = false;

  String _initialCountryCode = 'PK';
  Country _country = countries.firstWhere((c) => c.code == 'PK');

  final TextEditingController nameController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController plotNoController = TextEditingController();

  // Focus nodes: keep focus stable across rebuilds
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _mobileFocus = FocusNode();
  final FocusNode _cityFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _plotNoFocus = FocusNode();

  final BookingController bookingController = Get.put(BookingController());
  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _resetForm();
    final prefillPlotNo = (widget.initialPlotNo ?? '').trim();
    if (prefillPlotNo.isNotEmpty) {
      plotNoController.text = _limit(prefillPlotNo, 20);
    }
    _loadUserDetails();
    if (widget.hasPrefill) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyPrefill());
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    cityController.dispose();
    contactController.dispose();
    emailController.dispose();
    plotNoController.dispose();
    _plotNoFocus.dispose();
    _nameFocus.dispose();
    _mobileFocus.dispose();
    _cityFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  void _resetForm() {
    selectedProject = null;
    selectedBlock = null;
    selectedPlotNatureCode = null;
    selectedPlotType = null;
    selectedPlotSize = null;
    _submitted = false;

    nameController.clear();
    cityController.clear();
    contactController.clear();
    _initialCountryCode = 'PK';
    _country = countries.firstWhere((c) => c.code == 'PK');
    emailController.clear();
    plotNoController.clear();

    bookingController.selectedBranchName.value = "";
    bookingController.selectedBranchCode.value = "";
    bookingController.selectedBlockName.value = "";
    bookingController.selectedBlockCode.value = "";
    bookingController.blocks.clear();
    bookingController.plotSizes.clear();
  }

  Future<void> _loadUserDetails() async {
    try {
      final userId = await _storage.read(key: "user_id");
      if (userId == null || userId.trim().isEmpty) return; // not logged in

      final name = (await _storage.read(key: "user_name") ?? '').trim();
      final mobile = (await _storage.read(key: "mobile_no1") ?? '').trim();
      final email = (await _storage.read(key: "email_no1") ?? '').trim();
      final address = (await _storage.read(key: "address") ?? '').trim();
      final city = _extractCity(address);

      if (!mounted) return;
      setState(() {
        if (nameController.text.isEmpty && name.isNotEmpty) {
          nameController.text = _limit(name, 35);
        }
        if (contactController.text.isEmpty && mobile.isNotEmpty) {
          _applyStoredMobile(mobile);
        }
        if (cityController.text.isEmpty && city.isNotEmpty) {
          cityController.text = _limit(city, 100);
        }
        if (emailController.text.isEmpty && email.isNotEmpty) {
          emailController.text = _limit(email, 200);
        }
      });
    } catch (e) {
      debugPrint('Error loading user details: $e');
    }
  }

  String _extractCity(String address) {
    if (address.isEmpty) return '';
    final parts =
    address
        .split(RegExp(r'[,\n]'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';

    if (parts.length > 1 && _norm(parts.last) == 'pakistan') {
      parts.removeLast();
    }
    return parts.length > 1 ? parts.last : '';
  }

  void _applyStoredMobile(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.isEmpty) return;

    Country match = countries.firstWhere((c) => c.code == 'PK');
    String national = digits;

    if (digits.startsWith('0')) {
      national = digits.replaceFirst(RegExp(r'^0+'), ''); // local PK format
    } else if (digits.startsWith('92')) {
      national = digits.substring(2);
    } else {
      Country? best;
      for (final c in countries) {
        if (digits.startsWith(c.dialCode) &&
            (best == null || c.dialCode.length > best.dialCode.length)) {
          final rest = digits.substring(c.dialCode.length);
          if (rest.length >= c.minLength && rest.length <= c.maxLength) {
            best = c;
          }
        }
      }
      if (best != null) {
        match = best;
        national = digits.substring(best.dialCode.length);
      }
    }

    _country = match;
    _initialCountryCode = match.code;
    contactController.text = national;
  }
  String get _nationalNumber => contactController.text
      .replaceAll(RegExp(r'\D'), '')
      .replaceFirst(RegExp(r'^0+'), '');

  bool get _isPhoneValid =>
      _nationalNumber.length >= _country.minLength &&
          _nationalNumber.length <= _country.maxLength;
  String get _fullContactNo => '${_country.dialCode}$_nationalNumber';

  InputDecoration _phoneDecoration(
      double fontSize,
      double verticalPad,
      bool hasError,
      ) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
    final Color idle = hasError ? Colors.red.shade400 : _fieldBorder;
    return InputDecoration(
      isDense: true,
      counterText: '',
      hintText: 'Add Mobile No.',
      hintStyle: TextStyle(color: Colors.black38, fontSize: fontSize),
      filled: true,
      fillColor: _fieldFill,
      contentPadding: EdgeInsets.only(
        left: 0,
        right: 12,
        top: verticalPad,
        bottom: verticalPad,
      ),
      border: border(idle, hasError ? 1.4 : 1),
      enabledBorder: border(idle, hasError ? 1.4 : 1),
      focusedBorder: border(
        hasError ? Colors.red.shade400 : AppColors.appColor,
        1.6,
      ),
    );
  }

  Widget _phoneField({required double height, required double fontSize}) {
    final double verticalPad = ((height - 22) / 2).clamp(4.0, 14.0).toDouble();
    final bool hasError = _submitted && !_isPhoneValid;

    return SizedBox(
      height: height,
      child: IntlPhoneField(
        key: ValueKey(_initialCountryCode),
        controller: contactController,
        focusNode: _mobileFocus,
        initialCountryCode: _initialCountryCode,
        cursorColor: AppColors.appColor,
        style: TextStyle(color: Colors.black87, fontSize: fontSize),
        dropdownTextStyle: TextStyle(color: Colors.black87, fontSize: fontSize),
        dropdownIcon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 20,
          color: AppColors.appColor,
        ),
        dropdownIconPosition: IconPosition.trailing,
        flagsButtonPadding: const EdgeInsets.symmetric(horizontal: 6),
        showDropdownIcon: true,
        disableLengthCheck: false,
        autovalidateMode: AutovalidateMode.disabled,
        textInputAction: TextInputAction.next,
        decoration: _phoneDecoration(fontSize, verticalPad, hasError),
        onChanged: (_) {
          if (_submitted) setState(() {});
        },
        onCountryChanged: (country) => setState(() => _country = country),
      ),
    );
  }

  String _limit(String s, int max) => s.length > max ? s.substring(0, max) : s;

  Future<bool> _waitFor(
      bool Function() condition, {
        int timeoutMs = 8000,
      }) async {
    final stopwatch = Stopwatch()..start();
    while (!condition()) {
      if (!mounted || stopwatch.elapsedMilliseconds > timeoutMs) return false;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return mounted;
  }

  String _norm(String? s) => (s ?? '').trim().toLowerCase();
  String _key(String? s) =>
      (s ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  String? _matchIgnoreCase(Iterable<String> options, String? wanted) {
    final w = _key(wanted);
    if (w.isEmpty) return null;
    for (final o in options) {
      if (_key(o) == w) return o;
    }
    return null;
  }

  String? _findPlotTypeCode() {
    final wantedText = _key(widget.initialPlotType);
    final wantedCode = _key(widget.initialPlotTypeCode);
    if (wantedText.isEmpty && wantedCode.isEmpty) return null;

    for (final type in bookingController.plotTypes) {
      final code = _key((type["plot_type"] ?? "").toString());
      final desc = _key((type["plot_type_desc"] ?? "").toString());
      if ((wantedCode.isNotEmpty &&
          (code == wantedCode || desc == wantedCode)) ||
          (wantedText.isNotEmpty &&
              (code == wantedText || desc == wantedText))) {
        return (type["plot_type"] ?? "").toString();
      }
    }

    final w = wantedText.isNotEmpty ? wantedText : wantedCode;
    if (w.length >= 3) {
      for (final type in bookingController.plotTypes) {
        final desc = _key((type["plot_type_desc"] ?? "").toString());
        if (desc.isNotEmpty && (desc.contains(w) || w.contains(desc))) {
          return (type["plot_type"] ?? "").toString();
        }
      }
    }
    return null;
  }

  Future<void> _prefillProject() async {
    final loaded = await _waitFor(() => bookingController.branches.length > 1);
    if (!loaded) return;

    String? projectName;
    for (final branch in bookingController.branches.sublist(1)) {
      final name = (branch["brn_name"] ?? "").toString().trim();
      final code = (branch["brn_code"] ?? "").toString().trim();
      if ((_norm(name) == _norm(widget.initialProject) && name.isNotEmpty) ||
          (_norm(code) == _norm(widget.initialBranchCode) && code.isNotEmpty)) {
        projectName = name;
        break;
      }
    }
    if (projectName == null) return;

    setState(() {
      selectedProject = projectName;
      selectedBlock = null;
      selectedPlotSize = null;
    });
    bookingController.plotSizes.clear();
    bookingController.selectedBlockName.value = "";
    bookingController.selectedBlockCode.value = "";
    bookingController.selectBranch(projectName);

    if ((widget.initialBlock ?? '').isNotEmpty) {
      final hasBlocks = await _waitFor(
            () => bookingController.blocks.isNotEmpty,
        timeoutMs: 5000,
      );
      if (hasBlocks && mounted) {
        final blockNames = bookingController.blocks.map(
              (b) => (b["block_name"] ?? "").toString(),
        );
        final match = _matchIgnoreCase(blockNames, widget.initialBlock);
        if (match != null) {
          setState(() => selectedBlock = match);
          bookingController.plotSizes.clear();
          bookingController.selectBlock(match);
          // give controller a moment to refresh plot sizes for the block
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }
    }

    if ((widget.initialPlotSize ?? '').isNotEmpty) {
      final hasSizes = await _waitFor(
            () => bookingController.plotSizes.isNotEmpty,
        timeoutMs: 6000,
      );
      if (hasSizes && mounted) {
        final codes = bookingController.plotSizes
            .map((p) => (p["plot_size_code"] ?? "").toString())
            .where((c) => c.isNotEmpty);
        final match = _matchIgnoreCase(codes, widget.initialPlotSize);
        if (match != null) setState(() => selectedPlotSize = match);
      }
    }
  }

  Future<void> _applyPrefill() async {
    final hasProject =
        (widget.initialProject ?? '').isNotEmpty ||
            (widget.initialBranchCode ?? '').isNotEmpty;
    try {
      if (hasProject) await _prefillProject();
    } catch (e) {
      debugPrint('[Booking] project prefill error: $e');
    }
    if (!mounted) return;
    final nature = _norm(widget.initialPlotNature);
    if (nature.isNotEmpty) {
      String? mapped;
      if (nature.contains('comm') || nature == 'c') {
        mapped = 'Commercial';
      } else if (nature.contains('resi') || nature == 'r') {
        mapped = 'Residential';
      }
      if (mapped != null) setState(() => selectedPlotNatureCode = mapped);
    }
    if ((widget.initialPlotType ?? '').isNotEmpty ||
        (widget.initialPlotTypeCode ?? '').isNotEmpty) {
      final found = await _waitFor(
            () => _findPlotTypeCode() != null,
        timeoutMs: 8000,
      );
      if (!mounted) return;
      if (found) {
        setState(() => selectedPlotType = _findPlotTypeCode());
      } else {
        debugPrint(
          '[Booking] plot type "${widget.initialPlotType}" / '
              'code "${widget.initialPlotTypeCode}" not found in: '
              '${bookingController.plotTypes}',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: AppColors.bgColor,
      appBar: AppHeaderBar(
        title: const Text("Booking Form"),
        centerTitle: true,
      ),
      body: ResponsiveBody(
        child: SafeArea(
          // Fixed-height fields: huge system font sizes would clip descenders
          // (e.g. the "y" in City), so cap the text scale on this screen.
          child: MediaQuery(
            data: mq.copyWith(
              textScaleFactor: mq.textScaleFactor.clamp(1.0, 1.15).toDouble(),
            ),
            child: Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(ImageConstant.book),
                  opacity: 0.08,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double keyboard =
                      MediaQuery.of(context).viewInsets.bottom;
                  final double stableMaxHeight =
                      constraints.maxHeight + keyboard;
                  final double width = constraints.maxWidth;

                  // Label ki height text size ke hisab se: fixed height hone par
                  // bari font (tablet) me "y" / "j" ka neecha hissa kat jata tha.
                  final double textScale =
                      MediaQuery.of(context).textScaleFactor;
                  final double labelNeeded =
                  (_labelFontSize * textScale * _labelLineHeight + 6)
                      .ceilToDouble();
                  final _Metrics normalM = _Metrics.normal.withLabelH(
                      math.max(_Metrics.normal.labelH, labelNeeded));
                  final _Metrics denseM = _Metrics.dense.withLabelH(
                      math.max(_Metrics.dense.labelH, labelNeeded));

                  // 1) Try the normal 2-column layout (7 rows).
                  _Metrics m = normalM;
                  int cols = 2;
                  final bool normalFits =
                      (stableMaxHeight - m.fixed(7)) / 7 >= m.minField;

                  // 2) Not enough height (tablet landscape / small phone):
                  //    use tighter spacing, and 3 columns when wide enough.
                  if (!normalFits) {
                    m = denseM;
                    cols = width >= 520 ? 3 : 2;
                  }
                  final int rows = cols == 3 ? 4 : 7;

                  bool showBanner = false;
                  if (normalFits) {
                    final double withBanner =
                        (stableMaxHeight -
                            m.fixed(rows) -
                            _bannerHeight -
                            m.rowGap) /
                            rows;
                    showBanner = withBanner >= 42;
                  }
                  final double bannerSpace =
                  showBanner ? _bannerHeight + m.rowGap : 0;

                  final double fieldHeight =
                  ((stableMaxHeight - m.fixed(rows) - bannerSpace) / rows)
                      .clamp(m.minField, m.maxField)
                      .toDouble();

                  final double needed =
                      m.fixed(rows) + bannerSpace + fieldHeight * rows;
                  // Whole form fits: lock scrolling. Keyboard open / still too
                  // tall: allow scrolling.
                  final bool lockScroll =
                      needed <= stableMaxHeight + 0.5 && keyboard == 0;

                  _m = m;
                  _cols = cols;
                  const double fontSize = 13.5;

                  return Center(
                    child: SingleChildScrollView(
                      physics:
                      lockScroll
                          ? const NeverScrollableScrollPhysics()
                          : const ClampingScrollPhysics(),
                      keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.all(m.pagePad),
                      child: Obx(
                            () => _buildForm(fieldHeight, fontSize, showBanner),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildForm(double h, double fontSize, bool showBanner) {
    final loading = bookingController.isLoading.value;

    final Widget projectField =               _field(
      label: 'Project',
      isRequired: true,
      child: _dropdown(
        height: h,
        fontSize: fontSize,
        icon: Icons.domain_rounded,
        hint: loading ? "Loading projects..." : "Select Project",
        value: selectedProject,
        hasError: _submitted && selectedProject == null,
        items:
        bookingController.branches.length > 1
            ? bookingController.branches.sublist(1).map((branch) {
          final name = branch["brn_name"]?.trim() ?? "";
          return DropdownMenuItem<String>(
            value: name,
            child: _ellipsis(name, fontSize),
          );
        }).toList()
            : [],
        onChanged:
        loading
            ? null
            : (value) {
          setState(() {
            selectedProject = value;
            selectedBlock = null;
            selectedPlotSize = null;
          });
          bookingController.plotSizes.clear();
          bookingController.selectedBlockName.value = "";
          bookingController.selectedBlockCode.value = "";
          bookingController.selectBranch(value ?? "");
        },
      ),
    );

    final Widget blockField =                 _field(
      label: 'Block/Floor',
      child: _dropdown(
        height: h,
        fontSize: fontSize,
        icon: Icons.layers_rounded,
        hint: loading ? "Loading..." : "Select Block",
        value: selectedBlock,
        items:
        bookingController.blocks.map((block) {
          final name = (block["block_name"] ?? "").toString();
          return DropdownMenuItem<String>(
            value: name,
            child: _ellipsis(name, fontSize),
          );
        }).toList(),
        onChanged:
        loading
            ? null
            : (value) {
          setState(() => selectedBlock = value);
          bookingController.selectBlock(value ?? "");
        },
      ),
    );

    final Widget plotNoField =                 _field(
      label: 'Plot No.',
      child: _textField(
        height: h,
        fontSize: fontSize,
        icon: Icons.tag_rounded,
        controller: plotNoController,
        focusNode: _plotNoFocus,
        hint: 'Add Plot No.',
        maxLength: 20,
        keyboardType: TextInputType.text,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.next,
      ),
    );

    final Widget sizeField =                 _field(
      label: 'Plot/Unit Size',
      isRequired: true,
      child: _dropdown(
        height: h,
        fontSize: fontSize,
        icon: Icons.straighten_rounded,
        hint: loading ? "Loading..." : "Select Size",
        value: selectedPlotSize,
        hasError: _submitted && selectedPlotSize == null,
        items:
        bookingController.plotSizes
            .map(
              (plot) =>
              (plot["plot_size_code"] ?? "").toString(),
        )
            .where((code) => code.isNotEmpty)
            .toSet()
            .map(
              (code) => DropdownMenuItem<String>(
            value: code,
            child: _ellipsis(code, fontSize),
          ),
        )
            .toList(),
        onChanged:
        loading
            ? null
            : (value) =>
            setState(() => selectedPlotSize = value),
      ),
    );

    final Widget natureField =                 _field(
      label: 'Plot/Unit Nature',
      isRequired: true,
      child: _dropdown(
        height: h,
        fontSize: fontSize,
        icon: Icons.category_rounded,
        hint: "Select Nature",
        value: selectedPlotNatureCode,
        hasError: _submitted && selectedPlotNatureCode == null,
        items: [
          for (final nature in const ["Commercial", "Residential"])
            DropdownMenuItem<String>(
              value: nature,
              child: _ellipsis(nature, fontSize),
            ),
        ],
        onChanged:
            (value) =>
            setState(() => selectedPlotNatureCode = value),
      ),
    );

    final Widget prefField =               _field(
      label: 'Plot/Unit Preference',
      isRequired: true,
      child: _dropdown(
        height: h,
        fontSize: fontSize,
        icon: Icons.star_rounded,
        hint: loading ? "Loading..." : "Select Preference",
        value: selectedPlotType,
        hasError: _submitted && selectedPlotType == null,
        items:
        bookingController.plotTypes.map((type) {
          return DropdownMenuItem<String>(
            value: type["plot_type"],
            child: _ellipsis(
              (type["plot_type_desc"] ?? "").toString(),
              fontSize,
            ),
          );
        }).toList(),
        onChanged:
        loading
            ? null
            : (value) => setState(() => selectedPlotType = value),
      ),
    );

    final Widget nameField =                 _field(
      label: 'Name',
      isRequired: true,
      child: _textField(
        height: h,
        fontSize: fontSize,
        icon: Icons.person_outline_rounded,
        controller: nameController,
        focusNode: _nameFocus,
        hint: 'Add Name',
        maxLength: 35,
        keyboardType: TextInputType.name,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        hasError: _submitted && nameController.text.trim().isEmpty,
      ),
    );

    final Widget cityField =                 _field(
      label: 'City',
      child: _textField(
        height: h,
        fontSize: fontSize,
        icon: Icons.location_city_rounded,
        controller: cityController,
        focusNode: _cityFocus,
        hint: 'Add City',
        maxLength: 100,
        keyboardType: TextInputType.text,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
      ),
    );

    final Widget mobileField =               _field(
      label: 'Mobile No.',
      isRequired: true,
      child: _phoneField(height: h, fontSize: fontSize),
    );

    final Widget emailField =               _field(
      label: 'Email',
      child: _textField(
        height: h,
        fontSize: fontSize,
        icon: Icons.mail_outline_rounded,
        controller: emailController,
        focusNode: _emailFocus,
        hint: 'Add Email',
        maxLength: 200,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        isEmail: true,
        hasError: _submitted && !_isEmailValidOrEmpty(),
      ),
    );

    final List<Widget> rows =
    _cols == 3
        ? [
      _gridRow([projectField, blockField, plotNoField]),
      _gridRow([sizeField, natureField, prefField]),
      _gridRow([nameField, cityField, mobileField]),
      emailField,
    ]
        : [
      projectField,
      _gridRow([blockField, plotNoField]),
      _gridRow([sizeField, natureField]),
      prefField,
      _gridRow([nameField, cityField]),
      mobileField,
      emailField,
    ];

    final List<Widget> cardChildren = [];
    for (int i = 0; i < rows.length; i++) {
      if (i > 0) cardChildren.add(SizedBox(height: _m.rowGap));
      cardChildren.add(rows[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBanner) ...[
          _buildBanner(),
          SizedBox(height: _m.rowGap),
        ],

        Container(
          padding: EdgeInsets.all(_m.cardPad),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.appColor.withOpacity(0.10),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cardChildren,
          ),
        ),
        SizedBox(height: _m.belowGap),

        SizedBox(
          height: _m.buttonH,
          child: CustomButton(
            text: 'Submit',
            onPressed: _submitForm,
            isLoading: loading,
            borderRadius: _fieldRadius + 2,
          ),
        ),
      ],
    );
  }


  Widget _buildBanner() {
    return Container(
      height: _bannerHeight,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.appColor, AppColors.lightAppColor],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.appColor.withOpacity(0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.home_work_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Reserve Your Plot / Unit",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "Our sales team will contact you shortly.",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridRow(List<Widget> cells) {
    final List<Widget> children = [];
    for (int i = 0; i < cells.length; i++) {
      if (i > 0) children.add(SizedBox(width: _m.colGap));
      children.add(Expanded(child: cells[i]));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _field({
    required String label,
    required Widget child,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _m.labelH,
          child: Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 5),
            child: Text.rich(
              TextSpan(
                text: label,
                style: const TextStyle(
                  fontSize: _labelFontSize,
                  height: _labelLineHeight,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B3A42),
                ),
                children: [
                  if (isRequired)
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: AppColors.iconColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        child,
      ],
    );
  }

  Widget _ellipsis(String text, double fontSize) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: fontSize, color: Colors.black87),
  );

  BoxDecoration _boxDecoration({bool hasError = false, bool filled = false}) =>
      BoxDecoration(
        borderRadius: BorderRadius.circular(_fieldRadius),
        color: _fieldFill,
        border: Border.all(
          color:
          hasError
              ? Colors.red.shade400
              : (filled
              ? AppColors.appColor.withOpacity(0.6)
              : _fieldBorder),
          width: hasError ? 1.4 : 1,
        ),
      );

  Widget _dropdown({
    required double height,
    required double fontSize,
    required IconData icon,
    required String hint,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?>? onChanged,
    bool hasError = false,
  }) {
    final bool disabled = onChanged == null;
    final String? safeValue =
    (value != null && items.any((i) => i.value == value)) ? value : null;

    Widget withIcon(Widget child, Color color) => Row(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    );

    return DropdownButtonHideUnderline(
      child: DropdownButton2<String>(
        isExpanded: true,
        hint: withIcon(
          Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              color: disabled ? Colors.black38 : Colors.black45,
            ),
          ),
          Colors.grey.shade500,
        ),
        selectedItemBuilder:
            (context) =>
            items
                .map((item) => withIcon(item.child, AppColors.appColor))
                .toList(),
        items: items,
        value: safeValue,
        onChanged: onChanged,
        buttonStyleData: ButtonStyleData(
          height: height,
          width: double.infinity,
          padding: const EdgeInsets.only(left: 12, right: 6),
          decoration: _boxDecoration(
            hasError: hasError,
            filled: safeValue != null,
          ),
          elevation: 0,
        ),
        iconStyleData: IconStyleData(
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          iconSize: 22,
          iconEnabledColor: AppColors.appColor,
          iconDisabledColor: Colors.grey.shade400,
        ),
        dropdownStyleData: DropdownStyleData(
          maxHeight: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_fieldRadius),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          offset: const Offset(0, -4),
          scrollbarTheme: ScrollbarThemeData(
            radius: const Radius.circular(40),
            thickness: MaterialStateProperty.all<double>(5),
            thumbVisibility: MaterialStateProperty.all<bool>(true),
          ),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
    );
  }

  Widget _textField({
    required double height,
    required double fontSize,
    required IconData icon,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required int maxLength,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool isEmail = false,
    bool hasError = false,
  }) {
    final String text = controller.text;
    final bool emailValid =
        isEmail && text.isNotEmpty && _emailRegex.hasMatch(text);
    final bool emailInvalid =
        isEmail && text.isNotEmpty && !_emailRegex.hasMatch(text);
    hasError = hasError || emailInvalid;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );

    final Color idle = hasError ? Colors.red.shade400 : _fieldBorder;

    return SizedBox(
      height: height,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        maxLength: maxLength,
        // expands: the text area is the full field height (not height - padding),
        // so tall glyphs / large fonts are never clipped at the bottom.
        maxLines: null,
        minLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.center,
        cursorColor: AppColors.appColor,
        onChanged: (_) {
          if (_submitted || isEmail) setState(() {});
        },
        style: TextStyle(color: Colors.black87, fontSize: fontSize),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          prefixIcon: Icon(icon, size: 17, color: Colors.grey.shade500),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 38,
            minHeight: 20,
          ),
          suffixIcon:
          emailValid
              ? const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 20,
          )
              : emailInvalid
              ? const Icon(Icons.error, color: Colors.red, size: 20)
              : null,
          hintText: hint,
          hintMaxLines: 1,
          hintStyle: TextStyle(
            color: Colors.black38,
            fontSize: fontSize,
            overflow: TextOverflow.ellipsis,
          ),
          filled: true,
          fillColor: _fieldFill,
          contentPadding: const EdgeInsets.only(left: 0, right: 12),
          border: border(idle, hasError ? 1.4 : 1),
          enabledBorder: border(idle, hasError ? 1.4 : 1),
          focusedBorder: border(
            hasError ? Colors.red.shade400 : AppColors.appColor,
            1.6,
          ),
        ),
      ),
    );
  }

  static final RegExp _emailRegex = RegExp(
    r'^[\w\.\-]+@[a-zA-Z0-9\-]+\.[a-zA-Z]{2,}$',
  );

  bool _isEmailValidOrEmpty() {
    final email = emailController.text;
    return email.isEmpty || _emailRegex.hasMatch(email);
  }

  /// null = communication policy available nahi (obj null)
  Future<String?> _resolveOtpVia() async {
    final policy = Get.isRegistered<CommunicationPolicyController>()
        ? Get.find<CommunicationPolicyController>()
        : Get.put(CommunicationPolicyController());
    await policy.fetchCommunicationPolicy();
    if (policy.isUnavailable.value) return null;
    return policy.otpMethod.value?.value ?? 'sms';
  }

  Future<void> _submitAsGuest() async {
    bookingController.isLoading.value = true;
    String? otpVia;
    try {
      otpVia = await _resolveOtpVia();
    } finally {
      bookingController.isLoading.value = false;
    }
    if (!mounted) return;

    if (otpVia == null) {
      showTopSnackBar(
        context,
        title: CommunicationPolicyController.unavailableTitle,
        CommunicationPolicyController.unavailableMessage,
        Colors.red.withOpacity(0.7),
        icon: Icons.warning,
      );
      return;
    }

    final payload = bookingController.buildPlotBookingPayload(
      brnCode: bookingController.selectedBranchCode.value,
      contactName: nameController.text.trim(),
      contactNo: _fullContactNo,
      plotSizeCode: selectedPlotSize ?? "",
      plotNo: plotNoController.text.trim(),
      blockNo: bookingController.selectedBlockCode.value,
      email: emailController.text.trim(),
      plotType: selectedPlotType ?? "",
      plotNature: selectedPlotNatureCode ?? "",
      otpVia: otpVia,
    );

    final bool otpSent = await bookingController.submitPlotBooking(
      payload,
      context,
    );
    if (!otpSent || !mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => VerifyBookingOtpScreen(
          contactNo: _fullContactNo,
          bookingPayload: payload,
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (selectedProject == null ||
        selectedPlotType == null ||
        selectedPlotSize == null ||
        selectedPlotNatureCode == null ||
        nameController.text.isEmpty ||
        contactController.text.isEmpty) {
      setState(() => _submitted = true);
      showTopSnackBar(
        context,
        title: "Alert",
        "Please fill all required fields",
        Colors.red.withOpacity(0.7),
        icon: Icons.warning,
      );
      return;
    }

    if (!_isPhoneValid) {
      setState(() => _submitted = true);
      showTopSnackBar(
        context,
        title: "Alert",
        "Please enter a valid mobile number",
        Colors.red.withOpacity(0.7),
        icon: Icons.warning,
      );
      return;
    }

    if (!_isEmailValidOrEmpty()) {
      setState(() => _submitted = true);
      showTopSnackBar(
        context,
        title: "Alert",
        "Please enter a valid email address",
        Colors.red.withOpacity(0.7),
        icon: Icons.warning,
      );
      return;
    }
    final userId = ((await _storage.read(key: "user_id")) ?? '').trim();
    if (!mounted) return;
    if (userId.isEmpty) {
      await _submitAsGuest();
      return;
    }

    bookingController.submitBooking(
      brnCode: bookingController.selectedBranchCode.value,
      selectedProject: selectedProject ?? "",
      contactName: nameController.text.trim(),
      contactNo: _fullContactNo,
      plotSizeCode: selectedPlotSize ?? "",
      plotNo: plotNoController.text.trim(),
      blockNo: bookingController.selectedBlockCode.value,
      email: emailController.text.trim(),
      plotNature: selectedPlotNatureCode ?? "",
      plotType: selectedPlotType ?? "",
      context: context,
    );
  }
}