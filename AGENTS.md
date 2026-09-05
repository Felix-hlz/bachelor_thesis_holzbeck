# Instructions for Codex

## Scope and orientation

- Follow these instructions throughout this folder and its subfolders, together with any applicable instructions in nested `AGENTS.md` files.
- Read `docs/PROJECT_CONTEXT.md` before making substantive changes. If it does not exist, read the existing root-level `project_context.md`; this is the current context file. Do not create a duplicate or move or rename it just to match the preferred path. If neither exists, ask the user where the context is maintained.
- Keep research questions, findings, data availability, decisions, and unresolved issues in the context file. Keep `AGENTS.md` limited to working instructions.
- Inspect the relevant files and existing workflow before editing. Treat earlier summaries as context, not as proof that data or results have been verified.

## Authorization and preservation

- Obtain explicit approval for proposed file changes before applying them. A specific user request to create or edit named files authorizes that work within the requested scope; do not ask again for the same approved changes. A general research question does not authorize unrelated file changes.
- Session-end context additions described below are explicitly authorized as routine maintenance. This permission does not extend to unrelated edits or destructive actions.
- Preserve existing user changes. Make focused edits; do not revert, replace, or clean up unrelated work.
- Do not commit, push, merge, or delete files without explicit permission.
- Before deleting any file, directory, existing documentation entry, or other stored content, explain exactly what would be removed and ask the user to confirm that deletion explicitly. A general cleanup request or session-end update is not sufficient. Do not use destructive resets or overwrites to bypass this rule.
- Do not remove historical context or change-log entries. Record corrections and superseded conclusions in dated additions instead.
- Do not send emails or other external messages without explicit authorization.

## Data integrity and definitions

- Never modify files under `data/raw/`, including through scripts or tools. Treat existing raw inputs elsewhere as immutable as well; write derived data to separate approved locations.
- Do not change outcome definitions silently. Explain and document any proposed change in concept, geography, sector coverage, price basis, scaling, denominator, or normalization before implementation.
- Clearly distinguish nominal, real, level, index, per-capita, and GDP-share variables in names, metadata, tables, and plots.
- Record source, retrieval date, release/revision, units, geographic coverage, and transformations. Label assumptions and unresolved comparability issues explicitly.
- Validate country codes and year ranges after every data transformation, including imports, filters, joins, reshaping, aggregation, and derived-variable construction. Check against the intended sample and document intended exclusions.
- Also check relevant keys for duplicates, unexpected row loss or multiplication, and missing values. Do not silently drop observations or coerce invalid identifiers.
- Keep data preparation separate from SCM estimation. Estimation scripts should consume documented prepared inputs rather than silently reconstructing or changing them.

## Reproducible implementation and validation

- Follow existing code style, directory conventions, and documented run commands. Prefer scripts to manual data edits.
- Use the project's R environment and `renv` where configured; document R package versions with `renv`. Record the Python environment when Python is used. Do not silently install or upgrade dependencies.
- Use explicit random seeds for stochastic procedures and record relevant configuration choices.
- Run affected R or Python scripts after changes, including downstream scripts whose inputs or behavior are affected.
- Before execution, inspect output paths and side effects. Script runs must respect raw-data protection, preservation rules, and the approved change scope. If a required run would violate these rules, resolve the output setup within the authorized scope or request the specific missing approval.
- Report the commands run and their results. If execution is blocked by missing data, dependencies, access, or permissions, state what was not run and why; do not claim successful validation.
- For documentation-only changes, verify content, references, paths, and consistency; unrelated R or Python runs are not required.

## Session-end context maintenance

- At the end of every work session, before the final handoff, extend the existing context file with new findings, decisions, completed work, validation results, unresolved questions, and next steps from that session.
- Do this while the session is active; do not rely on detecting an application close or on an unconfigured background task. For work spanning several turns, avoid repeating already-recorded updates.
- Add a dated entry to the context file's **Change log** and update its last-updated date. If no substantive research result changed, record that briefly alongside any workflow changes or checks; do not invent progress.
- Distinguish verified findings, user-reported information, earlier unverified claims, proposals, and unresolved contradictions. Include supporting source or file references where available.
- Preserve the evolution of outcomes and methods. Link corrections to the earlier claim or conflict identifier, and explicitly state what is superseded without deleting the original entry.
- Treat routine additions and the date update as authorized. Ask before removing existing content or making a broader restructuring.

## Final handoff

- Summarize all changes and validation results, identify the files changed, and state remaining limitations or required user decisions.
- Mention the context and change-log update. Do not present planned work as completed or exploratory results as established findings.

## Reference

- Structure informed by [OpenAI's AGENTS.md guidance](https://learn.chatgpt.com/docs/agent-configuration/agents-md); the concrete authorization, data, and research-workflow rules above are the user's requirements.
