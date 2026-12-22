import 'package:pakland/core/constants/api_constant.dart';

class DealerModel {
  final String idNo;
  final String memberName;
  final String city;
  final String mobileNo;
  final String emailAddress;
  final String whatsappNo;
  final String address;
  final String clientPicture;

  const DealerModel({
    required this.idNo,
    required this.memberName,
    required this.city,
    required this.mobileNo,
    required this.emailAddress,
    required this.whatsappNo,
    required this.address,
    required this.clientPicture,
  });

  /// null, "", "null", "NULL" sab ko empty string bana deta hai.
  static String _clean(dynamic value) {
    if (value == null) return '';
    final v = value.toString().trim();
    if (v.isEmpty || v.toLowerCase() == 'null') return '';
    return v;
  }

  /// add_1, add_2, add_3 ko ek address me combine karta hai (commas ke baghair).
  static String _combineAddress(Map<String, dynamic> json) {
    final parts = <String>[];
    for (final key in ['add_1', 'add_2', 'add_3']) {
      final part = _clean(json[key])
          .replaceAll(',', ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (part.isNotEmpty) parts.add(part);
    }
    return parts.join(' ');
  }

  factory DealerModel.fromJson(Map<String, dynamic> json) {
    return DealerModel(
      idNo: _clean(json['id_no']),
      memberName: _clean(json['member_name']),
      city: _clean(json['city_code']),
      mobileNo: _clean(json['mobile_no']),
      emailAddress: _clean(json['email_address']),
      whatsappNo: _clean(json['whatsapp_no']),
      address: _combineAddress(json),
      clientPicture: _clean(json['client_picture']),
    );
  }

  /// "islamabad" -> "Islamabad", "BWP" / "Lahore" jaisa hai waisa hi.
  String get cityLabel {
    if (city.isEmpty) return '';
    return city == city.toLowerCase()
        ? city[0].toUpperCase() + city.substring(1)
        : city;
  }

  String get pictureUrl => ApiConstants.buildImageUrl(clientPicture);

  bool get hasContact =>
      mobileNo.isNotEmpty || whatsappNo.isNotEmpty || emailAddress.isNotEmpty;
}