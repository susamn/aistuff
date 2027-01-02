---
name: wizard
description: Generate a step-by-step interactive bash wizard that walks a human through manual steps only they can perform (browser dashboards, API keys, CI secrets, cutovers). Use when provisioning credentials, third-party setup, or one-off manual migrations.
version: 1.0.0
kind: system
intent:
  - generation
triggers:
  - "create a setup wizard"
  - "generate a wizard script"
  - "walk me through setting up secrets"
  - "manual migration wizard"
guardrails:
  - Never use a wizard for steps the agent can execute directly — only for human-only actions (browser auth, third-party dashboards, entering secrets).
  - Never read existing secret values into agent context; use ask_secret in the generated script so secrets stay strictly between the human and .env / gh secret.
  - Never hand-edit the library section above the STAGES marker in template.sh.
resources:
  - <SKILL_PATH>/scripts/template.sh
tools:
  - bash
  - gh
depends_on:
  - credential-realizer
created_at: 2027-01-02
updated_at: 2027-01-02
---

# Wizard

Generate an interactive bash script from `<SKILL_PATH>/scripts/template.sh` that guides a human stage-by-stage through manual procedures (opening URLs, capturing keys with hidden input, idempotent `0600` `.env` upserts, `gh secret`/`gh variable` writes, and confirmation gates).

*(Adapted from `mattpocock/skills` — `engineering/wizard`.)*

## Rules

- **Ephemeral by default**: save to `/tmp/` or a scratch path and delete when done; commit to the repo only when the user wants a repeatable onboarding path.
- **Library is read-only**: copy `<SKILL_PATH>/scripts/template.sh` verbatim and edit **only** below the `STAGES` marker inside `run_wizard()`.
- **Stage hygiene**: one focused task per `stage`, `open_url` before asking for a value, `ask_secret` for every secret, `write_env` for persisted local values, `set_secret` only for values CI actually uses, `confirm` before any irreversible step.
- **Never guess UI steps**: if you do not know a third-party dashboard's exact click path, check docs or ask the user instead of inventing menus.
- **Never execute end-to-end as the agent**: wizards open browsers and block on human input; verify statically instead.

## Actions

1. **Scope the procedure**
   - Read safe project metadata first (`.env.example`, `README`, `docker-compose*`, `.github/workflows/*` for `secrets.*`/`vars.*` — never read real credential files).
   - List ordered stages and every captured value: (a) where the human gets it, (b) where it is written (`.env`, GitHub secret/var, or action-only), (c) secret vs public.
   - Confirm the stage list with the user before writing.
2. **Map each stage**
   - Write concrete click/copy instructions per stage (`URL` → UI path → variable name).
3. **Author the wizard**
   - Copy `<SKILL_PATH>/scripts/template.sh` to the target path.
   - Set `TOTAL_STAGES` and author one `stage` block per step inside `run_wizard()` using `banner`, `stage`, `say`, `step`, `note`, `warn`, `open_url`, `ask`, `ask_secret`, `write_env`, `set_secret`, `set_var`, `pause`, `confirm`, `finish`.
4. **Verify & hand off**
   - Run `bash -n <script>` (and `shellcheck <script>` if installed) and `chmod +x <script>`.
   - Statically trace that every scoped value is captured, lands in the right target, and matches every `secrets.*` name in CI.
   - Hand the exact run command to the user.

## Validation

- `bash -n <script>` exits `0` and script is executable (`chmod +x`).
- Every scoped stage and CI `secrets.*` / `vars.*` reference is accounted for; all secrets use `ask_secret`.
- Library above the `STAGES` marker is untouched; zero secrets entered agent context.
