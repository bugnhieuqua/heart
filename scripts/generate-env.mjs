import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const envPath = path.join(rootDir, '.env');
const outPath = path.join(rootDir, 'env-config.js');

// Chi cho phep xuat dung cac khoa cong khai phia client (tuyet doi khong xuat secret/service_role)
const ALLOWED_KEYS = ['SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY', 'SUPABASE_ANON_KEY'];

function parseEnvFile(filePath) {
  const result = {};
  if (!fs.existsSync(filePath)) return result;

  const content = fs.readFileSync(filePath, 'utf8');
  for (const rawLine of content.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;

    const eqIdx = line.indexOf('=');
    if (eqIdx <= 0) continue;

    const key = line.slice(0, eqIdx).trim();
    let val = line.slice(eqIdx + 1).trim();

    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1);
    }
    result[key] = val;
  }
  return result;
}

const fileEnv = parseEnvFile(envPath);
const output = {};

for (const key of ALLOWED_KEYS) {
  const value = (process.env[key] ?? fileEnv[key] ?? '').trim();
  if (!value) continue;

  if (value.startsWith('sb_secret_') || key.includes('SERVICE_ROLE')) {
    console.error(`[SECURITY] Tu choi xuat khoa bi mat "${key}" ra client env-config.js!`);
    process.exit(1);
  }
  output[key] = value;
}

const js =
  '// Auto-generated from .env — DO NOT COMMIT (listed in .gitignore)\n' +
  `window.__ENV__ = Object.freeze(${JSON.stringify(output, null, 2)});\n`;

fs.writeFileSync(outPath, js, 'utf8');
console.log(`Generated ${path.basename(outPath)} with keys: ${Object.keys(output).join(', ') || '(none)'}`);
