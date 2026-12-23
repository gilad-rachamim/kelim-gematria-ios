// יוצר reference.json מהכלי שבאתר. הרצה: node tests/make_reference.js <gematria.js> <tanach.txt>
const fs = require('fs'), path = require('path'), vm = require('vm');
const src = fs.readFileSync(process.argv[2], 'utf8');
const ctx = {}; vm.createContext(ctx);
vm.runInContext(src.slice(0, src.indexOf('function calc()')).replace(/var cur = 'reg', kind = 'w';/, "var cur = 'reg';"), ctx);
const samples = ['שלום', 'אהבה', 'אחד', 'חי', 'ירושלים', 'מָשִׁיחַ', 'תשפ"ז', 'בראשית ברא אלהים', 'ךםןףץ', 'גילעד רחמים', 'abc 12'];
const totals = [];
for (const s of samples) for (const m of ['reg', 'big', 'small', 'ord', 'atbash', 'mil']) totals.push([s, m, ctx.total(s, m)]);
const words = new Map(); const verses = {};
for (let line of fs.readFileSync(process.argv[3], 'utf8').split('\n')) {
  line = line.trim(); if (!line || line[0] === '#' || line === '@') continue;
  let sum = 0;
  line.split(/[^א-ת]+/).forEach(w => { if (!w) return; const n = ctx.total(w, 'reg'); sum += n; words.set(w, n); });
  verses[sum] = (verses[sum] || 0) + 1;
}
const counts = [13, 26, 376, 913, 2701].map(n => [n, [...words.values()].filter(v => v === n).length, verses[n] || 0]);
fs.writeFileSync(path.join(__dirname, 'reference.json'), JSON.stringify({ totals, counts, words: words.size }));
console.log(totals.length, JSON.stringify(counts), words.size);
