// Runs after every file change by Claude Code (PostToolUse on Edit and Write).
// Formats the changed file like the git hook does before a commit, then lints it.
// Exit code 2 shows the output to Claude, so it fixes the problem right away.
// ESLint warnings do not block, only errors do.
import { execSync } from 'node:child_process'
import { existsSync, readFileSync } from 'node:fs'
import path from 'node:path'

const PRETTIER = new Set(['.js', '.jsx', '.mjs', '.cjs', '.ts', '.tsx', '.css', '.scss', '.json', '.md'])
const ESLINT = new Set(['.js', '.jsx', '.mjs', '.cjs', '.ts', '.tsx'])
const ESLINT_CONFIGS = ['eslint.config.js', 'eslint.config.mjs', 'eslint.config.cjs', 'eslint.config.ts', 'eslint.config.mts']

const input = JSON.parse(readFileSync(0, 'utf8'))
const file = input.tool_input?.file_path
if (!file || !existsSync(file)) process.exit(0)

const root = path.resolve(process.env.CLAUDE_PROJECT_DIR ?? process.cwd())
const ext = path.extname(file).toLowerCase()
const errors = []

function run(label, command, cwd) {
  try {
    execSync(command, { cwd, stdio: 'pipe' })
  } catch (e) {
    errors.push(`${label}:\n${e.stdout ?? ''}${e.stderr ?? ''}`.trim())
  }
}

function insideRoot(dir) {
  const rel = path.relative(root, dir)
  return !rel.startsWith('..') && !path.isAbsolute(rel)
}

// Nearest folder with a package.json, but never above the project root.
function packageDir(start) {
  for (let dir = path.resolve(start); insideRoot(dir); dir = path.dirname(dir)) {
    if (existsSync(path.join(dir, 'package.json'))) return dir
    if (dir === root) break
  }
  return null
}

if (ext === '.cs') {
  run('CSharpier', `dotnet csharpier format "${file}"`, root)
}

const pkg = packageDir(path.dirname(file))
if (pkg && PRETTIER.has(ext)) {
  run('Prettier', `npx --no-install prettier --write --ignore-unknown "${file}"`, pkg)
}
if (pkg && ESLINT.has(ext) && ESLINT_CONFIGS.some((c) => existsSync(path.join(pkg, c)))) {
  run('ESLint', `npx --no-install eslint "${file}"`, pkg)
}

if (errors.length > 0) {
  console.error(errors.join('\n\n'))
  process.exit(2)
}
