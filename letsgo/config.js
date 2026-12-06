// letsgo database settings (Supabase). Both values are safe to be public:
// the publishable key can only call the functions in setup.sql, and each trip
// can only be opened with its exact private link.
// Leave them empty to run in preview mode (answers stay in each person's browser).
window.LETSGO_DB = {
  url: "",   // e.g. "https://abcdefgh.supabase.co"
  key: ""    // e.g. "sb_publishable_..."
};
