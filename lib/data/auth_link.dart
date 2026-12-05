/// عنوان الرجوع اللي بيتبعت في إيميل استعادة كلمة السر.
const String passwordRecoveryRedirect = 'syanti://reset';

/// بيتأكد إن الرابط اللي فتح التطبيق هو رابط استعادة كلمة السر.
bool isPasswordRecoveryLink(Uri uri) {
  return uri.scheme.toLowerCase() == 'syanti' &&
      uri.host.toLowerCase() == 'reset';
}
