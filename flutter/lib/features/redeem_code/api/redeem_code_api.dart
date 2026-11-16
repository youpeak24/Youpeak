import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:youpeak/core/constants/app_constant.dart';
import 'package:youpeak/core/settings/app_settings.dart';
import 'package:youpeak/core/network/app_session.dart';

/// Result of a redeem attempt. [message] is always set (success or failure) so the
/// caller can show it directly; [coinsEarned]/[totalCoins] are only meaningful on success.
class RedeemCodeResult {
  final bool status;
  final String message;
  final num coinsEarned;
  final num totalCoins;

  RedeemCodeResult({required this.status, required this.message, this.coinsEarned = 0, this.totalCoins = 0});
}

class RedeemCodeApi {
  static Future<RedeemCodeResult> redeem(String code) async {
    AppSettings.showLog("RedeemCodeApi: redeem calling...");
    final uri = Uri.parse("${Constant.baseURL}${Constant.redeemGiftCode}");
    final headers = await AppSession.authHeaders({"Content-Type": "application/json; charset=UTF-8"});
    final body = json.encode({"code": code});

    try {
      final response = await http.post(uri, headers: headers, body: body);
      AppSettings.showLog("RedeemCodeApi: redeem response => ${response.body}");
      final jsonResponse = json.decode(response.body);
      return RedeemCodeResult(
        status: jsonResponse["status"] == true,
        message: jsonResponse["message"]?.toString() ?? "Something went wrong. Please try again.",
        coinsEarned: jsonResponse["coinsEarned"] ?? 0,
        totalCoins: jsonResponse["totalCoins"] ?? 0,
      );
    } catch (e) {
      AppSettings.showLog("RedeemCodeApi redeem error: $e");
      return RedeemCodeResult(status: false, message: "Couldn't reach the server. Please check your connection and try again.");
    }
  }
}
