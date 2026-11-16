import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:youpeak/core/assets/app_icons.dart';
import 'package:youpeak/core/theme/app_color.dart';
import 'package:youpeak/core/utils/custom_toast.dart';
import 'package:youpeak/features/redeem_code/api/redeem_code_api.dart';
import 'package:youpeak/main.dart';

/// Redeem an admin-issued gift card code for coins. Printed cards show a code
/// like "YP-4K9Q-XM2W-AB"; dashes/spacing/case don't matter, the server
/// normalizes it the same way before looking it up.
class RedeemCodeView extends StatefulWidget {
  const RedeemCodeView({super.key});

  @override
  State<RedeemCodeView> createState() => _RedeemCodeViewState();
}

class _RedeemCodeViewState extends State<RedeemCodeView> {
  final _controller = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    final code = _controller.text.trim();
    if (code.isEmpty) {
      CustomToast.show("Enter a redeem code first.");
      return;
    }
    setState(() => _isSubmitting = true);
    final result = await RedeemCodeApi.redeem(code);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    CustomToast.show(result.message, long: true);
    if (result.status) {
      _controller.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode.value;
    return Scaffold(
      backgroundColor: isDark ? AppColor.mainDark : AppColor.lightGreyBG,
      appBar: AppBar(
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: isDark ? Brightness.light : Brightness.dark,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDark ? AppColor.white : AppColor.black),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Redeem Gift Card",
          style: GoogleFonts.urbanist(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppColor.white : AppColor.black),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(AppIcons.giftImage, width: 120, height: 120, errorBuilder: (_, __, ___) => const SizedBox(height: 120)),
            const SizedBox(height: 16),
            Text(
              "Got a YouPeak gift card?",
              style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppColor.white : AppColor.black),
            ),
            const SizedBox(height: 6),
            Text(
              "Enter the code printed on it to add coins to your wallet.",
              textAlign: TextAlign.center,
              style: GoogleFonts.urbanist(fontSize: 13, color: AppColor.grey),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.characters,
              textAlign: TextAlign.center,
              enabled: !_isSubmitting,
              onSubmitted: (_) => _redeem(),
              style: GoogleFonts.urbanist(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                color: isDark ? AppColor.white : AppColor.black,
              ),
              decoration: InputDecoration(
                hintText: "YP-XXXX-XXXX-XXXX",
                hintStyle: GoogleFonts.urbanist(fontSize: 16, color: AppColor.grey, letterSpacing: 1),
                filled: true,
                fillColor: isDark ? AppColor.black.withOpacity(0.2) : AppColor.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColor.grey.withOpacity(0.3))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColor.grey.withOpacity(0.3))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColor.primaryColor, width: 1.5)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _redeem,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColor.white))
                    : Text(
                        "Redeem",
                        style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.bold, color: AppColor.white),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
