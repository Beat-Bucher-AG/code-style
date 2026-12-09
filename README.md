# code-style

Shared formatting rules for all repositories of the team, for .NET and Node.js. Every repository uses the same files from this repository, so code looks the same everywhere and nobody has to discuss formatting in a review.

Formatting happens automatically in two places:

- **Before every commit** on your machine. Lefthook runs CSharpier and Prettier on the files you commit.
- **In every pull request and on every push to `dev` and `main`.** A GitHub Actions workflow checks that the repository uses the current templates and that all files are formatted.

## What is in it

| Path | What it is for |
|---|---|
| `templates/shared/.editorconfig` | Indentation, line endings and line length for every editor and IDE. CSharpier reads it too. |
| `templates/shared/.gitattributes` | Line endings in git (LF, except `.cmd` and `.bat`). |
| `templates/shared/lefthook.yml` | Git hook that formats the committed files before every commit. Prettier runs in every folder with a `package.json`. |
| `templates/shared/.claude/rules/team.md` | Team rules for Claude Code. Claude loads them automatically in addition to the `CLAUDE.md` of the project, which stays free for project rules. |
| `templates/shared/.claude/settings.json`, `templates/shared/.claude/hooks/format-and-lint.mjs` | Hook for Claude Code. After every file change by Claude, it formats the file and runs ESLint on it, not only at the commit. ESLint errors go back to Claude, so it fixes them right away. Warnings do not block. Needs Node.js on the machine, also in repositories with only .NET. Personal Claude settings go into `.claude/settings.local.json`, which is not committed. |
| `templates/shared/.github/workflows/code-style.yml` | Workflow that runs the check in every pull request. |
| `templates/dotnet/Directory.Build.targets` | Installs the git hook and restores CSharpier automatically when a .NET project is restored or built. |
| `templates/node/.prettierrc` | Prettier settings, including the plugins for sorted imports and Tailwind classes. |
| `templates/node/.prettierignore` | Files that Prettier does not format. A `.gitignore` in the same folder is applied automatically, one in a parent folder is not. |
| `versions/csharpier`, `versions/prettier` | The minimum version of each formatter. |
| `check.sh` | The script that the workflow runs. |
| `.github/workflows/code-style.yml` | The shared workflow that every repository calls. |

## How the check works

The workflow in each repository only calls the shared workflow of this repository. The shared workflow loads the templates from `main` and runs `check.sh`. The check:

1. Compares `.editorconfig`, `.gitattributes`, `lefthook.yml`, the files in `.claude/` and the workflow file with the templates. They must be exactly the same.
2. If the repository contains a `.csproj` file: compares `Directory.Build.targets` and checks that the CSharpier version in `.config/dotnet-tools.json` is at least the minimum version.
3. For every folder with a `package.json` (the root or, in a monorepo, for example `frontend/`): compares `.prettierrc`, checks that `.prettierignore` starts with the template, checks that Prettier has an exact version (without `^` or `~`) that is at least the minimum version, and checks that the plugins and Lefthook are installed.
4. Runs `csharpier check` and `prettier --check` on the whole repository.

Every error message says what is wrong and which command fixes it.

Because the check always uses the current templates, a change in this repository applies to all repositories at once. The next pull request in a repository fails until the repository has the new version of the files.

## New machine

Do this once on every new machine, before you work on a repository that uses code-style:

```powershell
winget install evilmartians.lefthook
```

Restart your IDE afterwards, so it finds the new command. Everything else is installed automatically:

- **.NET:** every restore or build runs `dotnet tool restore`, and `lefthook install` if the git hook is missing. If Lefthook is missing, the build stops and tells you to install it.
- **Node.js:** `npm install` installs Prettier, its plugins and Lefthook, and installs the git hook. Repositories with only Node.js do not need the global Lefthook.

## Add code-style to a repository

Do this on a separate branch. The formatting changes many files, so it should be its own pull request without other changes.

### 1. Set up your machine

Follow [New machine](#new-machine) if you have not done it yet.

### 2. Copy the templates

Copy all files from `templates/shared` into the root of the repository. Then copy the files of each technology the repository uses:

- .NET: `templates/dotnet`, into the root of the repository, also when the projects are in subfolders.
- Node.js: `templates/node`, into every folder with a `package.json`. In a monorepo this is for example `frontend/`, not the root.

Do not change the copied files. Only `.prettierignore` can get project specific entries at the end.

### 3. Install the formatters

For .NET, in the root of the repository (the tool manifest must be in the root, so the git hook finds CSharpier):

```powershell
dotnet new tool-manifest
dotnet tool install csharpier
```

For Node.js, in every folder with a `package.json`:

```powershell
npm install --save-dev --save-exact prettier prettier-plugin-organize-imports prettier-plugin-tailwindcss lefthook
```

If the repository already has a `dotnet-tools.json` in a subfolder (for example for `dotnet-ef`), move its tools into the new manifest in the root and delete the old file. A manifest with `"isRoot": true` in a subfolder hides the root manifest, and the git hook does not find CSharpier.

This installs the latest versions. Each repository keeps its exact version, so everybody who works on it formats the same way. Different repositories can use different versions, as long as they are not older than the minimum in `versions/`.

### 4. Format everything once

```powershell
git add --renormalize .
dotnet csharpier format .
cd <folder with package.json>
npx prettier --write .
```

`git add --renormalize .` converts the line endings of all files to the rules in `.gitattributes`. Commit the result as one commit, for example `Format code with code-style`.

### 5. Hide the formatting commit in git blame

Create a file `.git-blame-ignore-revs` in the root of the repository with the hash of the formatting commit:

```
# Format code with code-style
<commit hash>
```

GitHub uses this file automatically. For your local git, run once:

```powershell
git config blame.ignoreRevsFile .git-blame-ignore-revs
```

### 6. Open the pull request

The workflow runs for the first time in this pull request. Merge it with a merge commit, not with squash, otherwise the hash in `.git-blame-ignore-revs` is wrong.

### 7. Protect the branches

In the repository on GitHub, go to **Settings** > **Rules** > **Rulesets** > **New branch ruleset**:

- **Target branches:** `dev` and `main` (or the branches the repository uses).
- **Rules:** Restrict deletions, Block force pushes, Require a pull request before merging, Require status checks to pass.
- **Status check:** select `code-style / code-style` from the suggestions, with the source GitHub Actions. It only appears after the check has run once. Do not type the name by hand: a check with a wrong name never reports and blocks every pull request.
- **Bypass list:** only if people need to push directly for a while. Use a team with exactly these people, not a role like Repository admin, so nobody else can bypass the rules.

The check also runs on every push to `dev` and `main`, so a direct push that bypasses the rules still shows a red mark on the commit if something is not formatted.

## Change a rule or a version

- **A rule:** change the template in this repository. All repositories have to copy the new file, otherwise their next pull request fails. Tell the team before you merge.
- **A formatter version:** update the repository whenever you like, for example with `npm install --save-dev --save-exact prettier@latest`, and commit the formatting changes separately. Only raise the minimum in `versions/` when an old version must not be used anymore, because every repository below it fails its next check.

## Something does not work?

- **The build says Lefthook is missing:** install it as described in step 1 and restart your IDE. On a build server, set the environment variable `CI=true` or `LEFTHOOK=0`.
- **The commit changes files you did not touch:** they were not formatted before. Commit them together with your change, or format the whole repository once in a separate commit.
- **The check says a file is different, but it looks the same:** the line endings are probably different. Copy the file again from the template and run `git add --renormalize .`.
- **`Directory.Build.targets` differs after `dotnet csharpier format`:** CSharpier also formats MSBuild files. The template is already formatted the same way, so copy it again from the template.
- **The check fails after a change in this repository:** copy the changed templates into your repository, as described in the error message.
