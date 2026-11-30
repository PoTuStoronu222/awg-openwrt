// Generate a compact index from GitHub's release API (including all pages).
const fs = require('fs');
const data = JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).flat();
if (!Array.isArray(data)) throw new Error('Invalid GitHub releases response');
const rows = [];
for (const release of data) {
  if (release.draft || !/^snapshot-[A-Za-z0-9._-]+$/.test(release.tag_name || '')) continue;
  for (const asset of release.assets || []) {
    if (!/^[A-Za-z0-9._-]+\.apk$/.test(asset.name || '')) continue;
    if (!/^sha256:[0-9a-f]{64}$/.test(asset.digest || '')) continue;
    rows.push(`${release.tag_name} ${asset.digest.slice(7)} ${asset.name}`);
  }
}
if (!rows.length) throw new Error('No release APKs with GitHub SHA-256 digests');
fs.writeFileSync(process.argv[3], rows.join('\n') + '\n');
