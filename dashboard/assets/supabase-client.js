// Supabase browser client for the EVOMAC static website.
(function () {
  const config = window.EVOMAC_SUPABASE_CONFIG;
  if (!config || !config.url || !config.publishableKey) {
    console.error("Konfigurasi Supabase EVOMAC belum tersedia.");
    return;
  }
  const script = document.createElement("script");
  script.src = "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2";
  script.async = true;
  script.onload = function () {
    if (!window.supabase || !window.supabase.createClient) {
      console.error("Library Supabase gagal diinisialisasi.");
      return;
    }
    window.evomacSupabase = window.supabase.createClient(
      config.url,
      config.publishableKey
    );
    window.dispatchEvent(new Event("evomac-supabase-ready"));
  };
  script.onerror = function () {
    console.error("Gagal memuat library Supabase.");
  };
  document.head.appendChild(script);
})();