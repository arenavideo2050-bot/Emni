/* সব টেস্ট একসাথে: node test/run.js  (বা npm test) */
'use strict';
const { spawnSync } = require('child_process');
const files = ['rules.test.js', 'ai.test.js', 'ui.test.js'];
let bad = 0;
for (const f of files) {
  console.log('\n▶ ' + f);
  const r = spawnSync(process.execPath, [require('path').join(__dirname, f)], { stdio: 'inherit' });
  if (r.status !== 0) bad++;
}
console.log(bad ? '\nকিছু টেস্ট ব্যর্থ ✗\n' : '\nসব টেস্ট পাস ✓\n');
process.exit(bad ? 1 : 0);
