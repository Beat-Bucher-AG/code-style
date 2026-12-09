#!/usr/bin/env bash
set -euo pipefail

T="$RUNNER_TEMP/code-style/templates"
V="$RUNNER_TEMP/code-style/versions"
LINK="https://github.com/Beat-Bucher-AG/code-style/tree/main/templates"
errors=0
prefix=""

fail() { echo "::error::$1"; errors=$((errors + 1)); }
same() { diff -q "$1" "$T/$2/$1" > /dev/null 2>&1 || fail "$prefix$1 fehlt oder weicht ab. Vorlage: $LINK/$2"; }
starts_with() {
  n=$(wc -l < "$T/$2/$1")
  [ -f "$1" ] && head -n "$n" "$1" | diff -q - "$T/$2/$1" > /dev/null 2>&1 \
    || fail "$prefix$1 fehlt oder beginnt nicht mit der Vorlage. Eigene Einträge nur am Ende. Vorlage: $LINK/$2"
}
min() { grep -v '^[[:space:]]*$' "$1" | head -n 1; }
# Exact version (no ^ or ~) that is at least the minimum version.
allowed() {
  [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && [ "$(printf '%s\n%s\n' "$(min "$2")" "$1" | sort -V | head -n 1)" = "$(min "$2")" ]
}

same .editorconfig shared
same .gitattributes shared
same lefthook.yml shared
same .github/workflows/code-style.yml shared
same .claude/rules/team.md shared
same .claude/settings.json shared
same .claude/hooks/format-and-lint.mjs shared

if [ -n "$(git ls-files '*.csproj')" ]; then
  same Directory.Build.targets dotnet
  CSHARPIER_VERSION=$(jq -r '.tools.csharpier.version // "fehlt"' .config/dotnet-tools.json 2>/dev/null || echo fehlt)
  allowed "$CSHARPIER_VERSION" "$V/csharpier" \
    || fail "CSharpier muss in .config/dotnet-tools.json mit einer exakten Version ab $(min "$V/csharpier") stehen (gefunden: $CSHARPIER_VERSION). Fix: dotnet tool update csharpier"
fi

# Every folder with a package.json is checked on its own (for example a frontend folder in a monorepo).
NODE_DIRS=$(git ls-files package.json '*/package.json' | xargs -r -n 1 dirname)

for d in $NODE_DIRS; do
  (
    cd "$d"
    errors=0
    prefix=$([ "$d" = "." ] || echo "$d/")
    same .prettierrc node
    starts_with .prettierignore node
    actual=$(jq -r '.devDependencies.prettier // "fehlt"' package.json)
    allowed "$actual" "$V/prettier" \
      || fail "${prefix}package.json: prettier muss mit einer exakten Version ab $(min "$V/prettier") stehen, ohne ^ oder ~ (gefunden: $actual). Fix in $d: npm install --save-dev --save-exact prettier@latest"
    for plugin in $(jq -r '.plugins[]?' "$T/node/.prettierrc"); do
      jq -e --arg p "$plugin" '.devDependencies[$p]' package.json > /dev/null \
        || fail "${prefix}package.json: $plugin fehlt. Fix in $d: npm install --save-dev --save-exact $plugin"
    done
    jq -e '.devDependencies.lefthook' package.json > /dev/null \
      || fail "${prefix}package.json: lefthook fehlt. Fix in $d: npm install --save-dev lefthook"
    exit "$errors"
  ) || errors=$((errors + 1))
done

[ "$errors" -eq 0 ] || exit 1

if [ -n "$(git ls-files '*.csproj')" ]; then
  dotnet tool install csharpier --version "$CSHARPIER_VERSION" --tool-path "$RUNNER_TEMP/tools"
  "$RUNNER_TEMP/tools/csharpier" check .
fi

for d in $NODE_DIRS; do
  (cd "$d" && npm ci --ignore-scripts && npx prettier --check .) || errors=$((errors + 1))
done

[ "$errors" -eq 0 ] || exit 1
