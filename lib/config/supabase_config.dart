/// Supabase connection settings.
///
/// Setup (one time):
/// 1. Create a free project at https://supabase.com/dashboard
/// 2. Copy the **Project URL** and **anon public key** from
///    Project Settings → API into the two constants below.
/// 3. Run `supabase/setup.sql` in the SQL Editor to create the
///    `patients` table.
///
/// While the placeholders are still in place the app runs fully local
/// (Hive) exactly as before; as soon as real credentials are present it
/// switches to Supabase as the primary database with a local offline cache.
class SupabaseConfig {
  /// e.g. 'https://abcdefghij.supabase.co'
  static const String url = 'https://rcliaqyrxisrdggtpitv.supabase.co';

  /// The publishable (client-side) key — safe to ship in the client bundle,
  /// access is controlled by the row-level security policies in setup.sql.
  static const String anonKey =
      'sb_publishable_xVzdvX12KQg8bHJsPSkf-g_EEz-yQv-';

  /// True once real credentials have been pasted in.
  static bool get isConfigured =>
      url.startsWith('https://') && !url.contains('YOUR_SUPABASE') &&
      anonKey.isNotEmpty && !anonKey.startsWith('YOUR_SUPABASE');
}
