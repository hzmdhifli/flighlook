// Optional generated Travelpayouts link template. Replace its encoded destination
// with {destination} only if your generated link supports a dynamic destination.
const affiliateTemplate = '';
// Paste the public HTTPS URLs of your published store listings here.
const googlePlayUrl = '';
const appleStoreUrl = '';
function configureStore(id, value, hostname) {
  if (!value) return false;
  try {
    const url = new URL(value);
    if (url.protocol !== 'https:' || url.hostname !== hostname) return false;
    const link = document.getElementById(id);
    link.href = url.toString();
    link.removeAttribute('aria-disabled');
    return true;
  } catch (_) { return false; }
}
const playReady = configureStore('google-play', googlePlayUrl, 'play.google.com');
const appleReady = configureStore('apple-store', appleStoreUrl, 'apps.apple.com');
if (playReady || appleReady) {
  document.querySelector('#store-status').textContent =
    playReady && appleReady ? 'Available on Google Play and the App Store.' :
    playReady ? 'Available on Google Play · App Store listing coming soon.' :
    'Available on the App Store · Google Play listing coming soon.';
}
const form = document.querySelector('#route-form');
const message = document.querySelector('#form-message');
const dateField = form.elements.date;
const today = new Date();
const localDate = d => [d.getFullYear(), String(d.getMonth()+1).padStart(2,'0'), String(d.getDate()).padStart(2,'0')].join('-');
dateField.min = localDate(today);
today.setDate(today.getDate()+1);
dateField.value = localDate(today);
form.addEventListener('submit', event => {
  event.preventDefault();
  const origin = form.elements.origin.value.trim().toUpperCase();
  const destination = form.elements.destination.value.trim().toUpperCase();
  if (origin === destination) {
    message.textContent = 'Choose two different airport codes.';
    return;
  }
  const [, month, day] = dateField.value.split('-');
  const route = origin + day + month + destination + '1';
  const url = new URL('https://www.aviasales.com/search/' + route);
  let target = url.toString();
  if (affiliateTemplate.includes('{destination}')) {
    try {
      const candidate = new URL(affiliateTemplate.replace('{destination}', encodeURIComponent(target)));
      if (candidate.protocol === 'https:' && candidate.hostname === 'tp.media') {
        target = candidate.toString();
      }
    } catch (_) {}
  }
  message.textContent = 'Opening Aviasales in a new tab.';
  window.open(target, '_blank', 'noopener,noreferrer');
});
