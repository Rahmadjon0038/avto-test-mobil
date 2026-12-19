// Saytdagi nazariya ma'lumotlarini (Qoidalar, Jarimalar, Shpargalka, Markazlar, belgilar
// kichik rasmlari va matnlar) ilova ichiga ko'chiradi. Sayt yangilanganda qayta ishga tushiring:
//
//   node tool/sync_theory.js ../frontend
//
// Argument — sayt `frontend/` papkasi.
const fs = require("fs");
const path = require("path");
const os = require("os");
const { createRequire } = require("module");

const web = path.resolve(process.argv[2] || path.join(__dirname, "..", "..", "frontend"));
const out = path.join(__dirname, "..", "assets");
const theory = path.join(out, "theory");
const signs = path.join(out, "signs");
fs.mkdirSync(theory, { recursive: true });
fs.rmSync(signs, { recursive: true, force: true });
fs.mkdirSync(signs, { recursive: true });

for (const name of ["fines.json", "cheatsheets.json", "centers.json"]) {
  fs.copyFileSync(path.join(web, "data", name), path.join(theory, name));
}
for (const lang of ["uz_latn", "uz_cyrl", "ru"]) {
  fs.copyFileSync(path.join(web, "public", "data", "rules", `${lang}.json`), path.join(theory, `rules_${lang}.json`));
}
for (const name of fs.readdirSync(path.join(web, "public", "img", "signs"))) {
  fs.copyFileSync(path.join(web, "public", "img", "signs", name), path.join(signs, name));
}

// Matnlar: saytdagi lib/site-language.ts dan kerakli bo'limlarni olamiz.
const webRequire = createRequire(path.join(web, "package.json"));
const ts = webRequire("typescript");
const source = fs.readFileSync(path.join(web, "lib", "site-language.ts"), "utf8") + "\nexport { translations as __all };\n";
const compiled = ts.transpileModule(source, { compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020 } }).outputText;
const temp = path.join(os.tmpdir(), `site-language-${process.pid}.cjs`);
fs.writeFileSync(temp, compiled);
const all = require(temp).__all;
fs.rmSync(temp);

const sections = ["rules", "fines", "cheats", "centers", "roadSigns", "home"];
const strings = {};
for (const lang of ["uz_latn", "uz_cyrl", "ru"]) {
  strings[lang] = {};
  for (const section of sections) {
    for (const [key, value] of Object.entries(all[lang][section] || {})) {
      if (typeof value === "string") strings[lang][`${section}.${key}`] = value;
    }
  }
}
fs.writeFileSync(path.join(theory, "strings.json"), JSON.stringify(strings));
console.log(`OK: ${fs.readdirSync(theory).length} ta fayl, ${fs.readdirSync(signs).length} ta belgi, ${Object.keys(strings.uz_latn).length} ta matn`);
