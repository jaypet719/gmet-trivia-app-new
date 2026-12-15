// Site gate: pages that load this script need the Host PIN first.
// Put it as the FIRST script in <head> so nothing shows before the check.
// The PIN itself is checked by Supabase on login.html; this only remembers
// that this browser signed in (for 12 hours).
(function () {
  var KEY = 'gmetGate';
  var me = document.currentScript && document.currentScript.src;
  var loginUrl = new URL('login.html', me || location.href);

  function signedIn() {
    try {
      var g = JSON.parse(localStorage.getItem(KEY) || 'null');
      return !!(g && g.exp > Date.now());
    } catch (e) { return false; }
  }

  window.GmetGate = {
    signOut: function () {
      try {
        localStorage.removeItem(KEY);
        localStorage.removeItem('gmetHostPin');
        sessionStorage.removeItem('gmetHostPin');
      } catch (e) {}
      location.replace(loginUrl.href);
    },
  };

  if (!signedIn()) {
    document.documentElement.style.display = 'none';
    loginUrl.searchParams.set('next', location.pathname + location.search + location.hash);
    location.replace(loginUrl.href);
  }
})();
