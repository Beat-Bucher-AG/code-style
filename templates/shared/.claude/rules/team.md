# Team rules

These rules apply to every repository of the team. They come from the code-style repository and must not be changed here. Rules for this project are in `CLAUDE.md`. If a project rule is different, the project rule applies.

## Language

- Code, commit messages and documentation are in English.
- Texts shown to end users are in German.

## Code

- Keep it simple: no interfaces without a real use, no business logic in controllers, no XML summaries, no unnecessary comments.
- Follow the patterns that already exist in the repository. Do not refactor code that is not part of the task, also not in old repositories.
- Formatting is done automatically by CSharpier and Prettier before every commit. Do not format by hand and do not change `.editorconfig`, `.prettierrc` or other files from code-style.

## Secrets

- Never write passwords, connection strings, API keys or tokens into files in the repository, also not in examples or tests.
- If you need a local setting, check `CLAUDE.md` or the README of the project for where it belongs. If nothing is written there, ask.

## Git

- Commit messages are short and start with a verb, for example `Add price check for drawers`.
- Commit messages never contain a Co-Authored-By line or hints about the tools that were used.
- Only commit, push, merge or delete branches when you are asked to. Never rewrite history that is already pushed.

## Documentation

- Use simple English, normal hyphens, repo-relative paths and dates in the format dd.MM.yyyy.
- If the repository has architecture decisions (ADRs), read them before you change code and follow them. If a change does not fit an ADR, point out the conflict and wait for a decision.

## When something is unclear

- Ask instead of guessing, especially before changes to the database, the deployment or shared code.
