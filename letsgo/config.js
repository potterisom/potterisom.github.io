// letsgo database settings (Supabase). Both values are safe to be public:
// the publishable key only allows what the row-level security rules in setup.sql allow.
// Leave them empty to run in preview mode (answers stay in each person's browser).
window.LETSGO_DB = {
  url: "",   // e.g. "https://abcdefgh.supabase.co"
  key: "",   // e.g. "sb_publishable_..."
  trip: "spring-break-mexico"
};
