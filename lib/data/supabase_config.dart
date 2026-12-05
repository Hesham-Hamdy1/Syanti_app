/// قيم مشروع سوبابيس. المفتاح العام مش سر، لكن القيم دي خاصة بالمشروع.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://cxjytgzidogvedjwvzvx.supabase.co';
  static const String anonKey = 'sb_publishable_zmB_UWUh9xliLkpUNmu-4w_5oLgqivW';

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
