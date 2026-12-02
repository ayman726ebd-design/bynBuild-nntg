import 'package:flutter/material.dart';

class AppConstants {
  AppConstants._();

  // Optional: Leave empty to hide the developer credit line in the drawer & About dialog.
  static const String developerCredit = '';

  // TODO: Replace with your final applicationId prefix (must match android/app/build.gradle.kts).
  static const String notificationChannelId =
      'com.example.sermons_almawi.channel.audio';
  static const String notificationChannelName = 'تشغيل الخطب';

  // Assets.
  static const String bgAsset = 'assets/bg.webp';
  static const String logoAsset = 'assets/logo.png';

  // App Arabic strings.
  static const String appTitle = 'خطب الشيخ عبد الرزاق الماوي';
  static const String sheikhName = 'الشيخ عبد الرزاق بن عبدالله الماوي';
  static const String cardSubtitle = 'للشيخ عبد الرزاق بن عبدالله الماوي';
  static const String aboutTitle = 'حول البرنامج';
  static const String aboutBody =
      'يحتوي هذا التطبيق على صوتيات للشيخ عبد الرزاق بن عبدالله الماوي\n\n'
      'برمجة وتطوير مشروع أبو الفداء الزراعي 736018025';

  static const String chipAll = 'الكل';
  static const String chipFavorites = 'المفضلة';
  static const String searchHint = 'ابحث عن خطبة...';
  static const String addToFavorites = 'إضافة إلى المفضلة';
  static const String inFavorites = 'في المفضلة';
  static const String cancelLabel = 'إلغاء';
  static const String closeLabel = 'إغلاق';

  static const String noFavoritesMessage = 'لا توجد خطب في المفضلة بعد.';
  static const String noSearchResultsMessage = 'لا توجد خطب مطابقة لبحثك.';
  static const String playbackErrorMessage = 'تعذر تشغيل الخطبة. حاول مجدداً.';
  static const String saveTooltip = 'تنزيل الخطبة على الهاتف';
  static const String saveLabel = 'تنزيل';
  static const String savingLabel = 'جاري التنزيل...';
  static const String savedLabel = 'تم التنزيل';
  static const String saveStartedMessage = 'جاري حفظ الخطبة على الهاتف...';
  static const String saveCompleteMessage =
      'تم حفظ الخطبة في مجلد التنزيلات > خطب الماوي، ويمكنك إرسالها من هناك.';
  static const String savePermissionMessage =
      'اسمح للتطبيق بالوصول إلى التخزين ثم اضغط تنزيل مرة أخرى.';
  static const String saveErrorMessage = 'تعذر حفظ الخطبة على الهاتف.';
  static const String linkErrorMessage = 'تعذر فتح الرابط.';

  // Verified social & contact links (open in external apps).
  static const String whatsappChannelUrl =
      'https://whatsapp.com/channel/0029Vb6gBLuGufIobexZR01O';
  static const String tiktokUrl = 'https://tiktok.com/@user9811469137813';
  static const String telegramUrl = 'https://t.me/+s2AgF2UuIi5hOWM0';
  static const String contactWhatsappUrl = 'https://wa.me/967736018025';

  // Palette matching the reference screenshots.
  static const Color bgFallback = Color(0xFFF6F0E1);
  static const Color mintBar = Color(0xFFE4F2E7);
  static const Color mintCardHighlight = Color(0xFFDFF2E3);
  static const Color mintDrawerBg = Color(0xFFEAF6EC);
  static const Color mintPlayerBg = Color(0xFFE0F0E3);
  static const Color mintBorder = Color(0xFFC5DFCA);
  static const Color maroon = Color(0xFF8B1E2B);
  static const Color darkBrown = Color(0xFF4A2E1B);
  static const Color gold = Color(0xFFF2B441);
  static const Color goldBorder = Color(0xFFD99A26);
  static const Color cardDivider = Color(0xFF1F1F1F);
}
