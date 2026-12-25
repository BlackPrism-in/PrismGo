// Sets light or dark before the first paint, so the page never flashes the wrong one.
// The app then keeps it up to date (src/lib/preferences.ts uses the same names).
(function () {
  var choice = null;
  try {
    choice = localStorage.getItem('prismgo.theme');
  } catch {
    // Storage is blocked: follow the device.
  }
  var dark =
    choice === 'dark' || (choice !== 'light' && matchMedia('(prefers-color-scheme: dark)').matches);
  document.documentElement.dataset.theme = dark ? 'dark' : 'light';
})();
