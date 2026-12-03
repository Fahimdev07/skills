#!/usr/bin/env node
// Configures Claude Code from config/claude.json on macOS, Windows or Linux.
// Safe to re-run: anything already in place is skipped, and nothing is overwritten.
// Usage: node scripts/configure-claude.mjs [--dry-run] [--skip name1,name2]
//   --skip  items to leave out: a marketplace, plugin, MCP server or skill name, CLAUDE.md, or vault
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const argv = process.argv.slice(2);
const dryRun = argv.includes('--dry-run');
const skipArg = argv[argv.indexOf('--skip') + 1] ?? '';
const skip = new Set(argv.includes('--skip') ? skipArg.split(',').map((s) => s.trim()).filter(Boolean) : []);
const skillDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const repoSkills = path.resolve(skillDir, '..');
const claudeHome = path.join(os.homedir(), '.claude');
const config = JSON.parse(fs.readFileSync(path.join(skillDir, 'config', 'claude.json'), 'utf8'));
const expand = (p) => p.replace(/^~(?=$|[\\/])/, os.homedir());

const report = { done: [], skipped: [], attention: [] };

function claude(args) {
  const r = spawnSync('claude', args, { encoding: 'utf8', shell: process.platform === 'win32' });
  if (r.error) throw new Error(`claude CLI not found: install Claude Code first (${r.error.message})`);
  return { ok: r.status === 0, out: `${r.stdout ?? ''}${r.stderr ?? ''}` };
}

// name: what --skip matches; label: what the report shows.
function act(name, label, fn) {
  if (skip.has(name)) return report.skipped.push(`${label} (skipped by request)`);
  if (dryRun) return report.done.push(`[dry run] ${label}`);
  try {
    const ok = fn();
    if (ok === false) report.attention.push(`FAILED: ${label}`);
    else report.done.push(label);
  } catch (e) {
    report.attention.push(`FAILED: ${label}: ${e.message}`);
  }
}

// 1. Plugin marketplaces and plugins
const marketplaces = claude(['plugin', 'marketplace', 'list']).out;
for (const m of config.marketplaces) {
  if (marketplaces.includes(m.name)) report.skipped.push(`marketplace ${m.name}`);
  else act(m.name, `marketplace ${m.name}`, () => claude(['plugin', 'marketplace', 'add', m.source]).ok);
}
const plugins = claude(['plugin', 'list']).out;
for (const p of config.plugins) {
  if (plugins.includes(p)) report.skipped.push(`plugin ${p}`);
  else act(p, `plugin ${p}`, () => claude(['plugin', 'install', p, '--scope', 'user']).ok);
}

// 2. MCP servers
for (const s of config.mcpServers) {
  if (claude(['mcp', 'get', s.name]).ok) report.skipped.push(`MCP server ${s.name}`);
  else act(s.name, `MCP server ${s.name}`, () =>
    claude(['mcp', 'add', '--scope', 'user', '--transport', s.transport, s.name, s.url]).ok);
}

// 3. Global CLAUDE.md: copied when missing, reported when it differs.
const globalMd = path.join(claudeHome, 'CLAUDE.md');
const repoMd = path.join(skillDir, 'config', 'CLAUDE.md');
if (!fs.existsSync(globalMd)) {
  act('CLAUDE.md', 'global CLAUDE.md', () => { fs.mkdirSync(claudeHome, { recursive: true }); fs.copyFileSync(repoMd, globalMd); });
} else if (fs.readFileSync(globalMd, 'utf8') !== fs.readFileSync(repoMd, 'utf8')) {
  report.attention.push(`DIFFERS: ${globalMd} vs ${repoMd}; merge by hand`);
} else report.skipped.push('global CLAUDE.md');

// 4. Link every skill in this repo into ~/.claude/skills (a junction on Windows, so no admin rights needed).
const skillsHome = path.join(claudeHome, 'skills');
for (const name of fs.readdirSync(repoSkills)) {
  const target = path.join(repoSkills, name);
  if (!fs.existsSync(path.join(target, 'SKILL.md'))) continue;
  const link = path.join(skillsHome, name);
  let exists = false;
  try { fs.lstatSync(link); exists = true; } catch {}
  if (exists) report.skipped.push(`skill ${name}`);
  else act(name, `skill ${name}`, () => { fs.mkdirSync(skillsHome, { recursive: true }); fs.symlinkSync(target, link, 'junction'); });
}

// 5. Obsidian vault: scaffolded only when the folder does not exist.
const vault = expand(config.vault);
if (fs.existsSync(vault)) report.skipped.push(`vault ${vault}`);
else act('vault', `vault ${vault}`, () => {
  for (const d of ['Inbox', 'Notes', 'Projects', 'Daily', 'Attachments']) fs.mkdirSync(path.join(vault, d), { recursive: true });
  fs.copyFileSync(path.join(skillDir, 'config', 'vault', 'CLAUDE.md'), path.join(vault, 'CLAUDE.md'));
});

for (const [k, title] of [['done', 'Done'], ['skipped', 'Already in place'], ['attention', 'Needs attention']]) {
  console.log(`\n${title}:`);
  for (const line of report[k]) console.log(`  - ${line}`);
  if (!report[k].length) console.log('  (none)');
}
process.exit(report.attention.some((l) => l.startsWith('FAILED')) ? 1 : 0);
