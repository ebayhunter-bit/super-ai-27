#!/bin/bash
# eBay Titan AI — Build Script
# Works on Vercel, Netlify, Railway.
# Node.js injection is cross-platform (no perl/sed edge cases).
set -e
echo "=== eBay Titan AI Build === Node: $(node --version)"

# Firebase config strategy:
#   1. If VITE_FIREBASE_* env vars are set, they are injected (production best practice).
#   2. If they are NOT set, the real values already hardcoded in firebase-config.js
#      are used as-is. The build no longer fails when env vars are absent.
ENVSET=0
for V in VITE_FIREBASE_API_KEY VITE_FIREBASE_AUTH_DOMAIN VITE_FIREBASE_PROJECT_ID \
         VITE_FIREBASE_STORAGE_BUCKET VITE_FIREBASE_MESSAGING_SENDER_ID VITE_FIREBASE_APP_ID; do
  [ -n "${!V}" ] && { echo "  OK (env): $V"; ENVSET=1; } || echo "  (env unset, using hardcoded): $V"
done

rm -rf dist && mkdir -p dist/emails
cp *.html dist/
cp *.js   dist/
cp *.css  dist/
[ -f _redirects ] && cp _redirects dist/
[ -f robots.txt ] && cp robots.txt dist/
[ -f sitemap.xml ] && cp sitemap.xml dist/
cp emails/*.html dist/emails/ 2>/dev/null || true
echo "Copied $(ls dist/*.html|wc -l) HTML, $(ls dist/*.js|wc -l) JS, $(ls dist/*.css|wc -l) CSS"

node << 'INJECT'
const fs  = require("fs");
const src = "dist/firebase-config.js";
let c = fs.readFileSync(src, "utf8");
// Only substitute placeholders that still exist AND have a matching env var.
// If a value is already hardcoded (no placeholder present), it is left untouched.
const subs = [
  ["REPLACE_WITH_YOUR_API_KEY",                    process.env.VITE_FIREBASE_API_KEY],
  ["REPLACE_WITH_YOUR_PROJECT_ID.firebaseapp.com", process.env.VITE_FIREBASE_AUTH_DOMAIN],
  ["REPLACE_WITH_YOUR_PROJECT_ID.appspot.com",     process.env.VITE_FIREBASE_STORAGE_BUCKET],
  ["REPLACE_WITH_YOUR_PROJECT_ID",                 process.env.VITE_FIREBASE_PROJECT_ID],
  ["REPLACE_WITH_YOUR_SENDER_ID",                  process.env.VITE_FIREBASE_MESSAGING_SENDER_ID],
  ["REPLACE_WITH_YOUR_APP_ID",                     process.env.VITE_FIREBASE_APP_ID],
];
for (const [k, v] of subs) { if (c.includes(k) && v) c = c.split(k).join(v); }
fs.writeFileSync(src, c, "utf8");
// Validation: the final apiKey must be real (no leftover placeholder).
const m = c.match(/apiKey:\s*"([^"]+)"/);
if (!m || !m[1] || m[1].includes("REPLACE")) {
  console.error("ERROR: Firebase apiKey is a placeholder. Set VITE_FIREBASE_* env vars OR hardcode real values in firebase-config.js.");
  process.exit(1);
}
console.log("Firebase config OK. apiKey: " + m[1].slice(0, 10) + "... project: " + (c.match(/projectId:\s*"([^"]+)"/)||[])[1]);
INJECT

[ -f dist/index.html ] && [ -f dist/firebase-config.js ] && [ -f dist/_redirects ] \
  || { echo "ERROR: critical files missing from dist/"; exit 1; }
echo "=== Build OK — dist/ ($(ls dist/|wc -l) files) ==="
