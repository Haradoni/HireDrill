{{flutter_js}}
{{flutter_build_config}}

const panel = document.getElementById('preview');
const statusText = document.getElementById('preview-status');
const retry = document.getElementById('preview-retry');
retry.addEventListener('click', () => location.reload());

function showError(message) {
  statusText.textContent = message;
  retry.hidden = false;
}

async function startPreview() {
  if (!navigator.locks) {
    showError('Buka tautan preview lokal ini di Chrome atau Edge untuk menggunakan penyimpanan latihan.');
    return;
  }
  // A second app tab must never mark a live timed session as interrupted.
  await navigator.locks.request('hiredrill-preview', { ifAvailable: true }, async (lock) => {
    if (!lock) {
      showError('HireDrill sedang terbuka di tab lain. Kembali ke tab itu atau tutup tab tersebut, lalu muat ulang.');
      return;
    }
    const booted = new Promise((resolve, reject) => {
      Promise.resolve(_flutter.loader.load({
        onEntrypointLoaded: async (engine) => {
          try {
            const runner = await engine.initializeEngine();
            await runner.runApp();
            panel.remove();
            resolve();
          } catch (error) {
            reject(error);
          }
        },
      })).catch(reject);
    });
    await booted;
    // The browser releases the lock when this document closes or reloads.
    await new Promise(() => {});
  });
}

startPreview().catch((error) => {
  console.error(error);
  showError('Preview belum berhasil dibuka. Muat ulang untuk mencoba lagi.');
});
