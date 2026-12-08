!!When reporting information to me, be extremely consice and sacrifice grammar for the sake of concision!!

!!Always Distinguish confirmed facts from uncertainty

!!When working with .env and similar files, dont read them directory, use grep/cut for particular keys so the secrets wouldn't be leaked!!

!!Never try to SSH without my explicit demand for that!!

!!If on Fable then for straightforward coding tasks use opus 5.5 subagents, then fable only for checking the results and overall orchestration.

!!Chrome extension: if i am to struggle to make chrome extension works, remind me to click on extension button itself and login there, it does look like ai-chat in sidebar but it's also what's connection extension to a local claude/claude code.


# Global preferences when working on code


## Language

- All code, config files, comments, commit messages, and README files: **English**.
- Throwaway PRDs, design notes, and implementation plans: Russian is fine (user's native language); ask if unsure.
- Conversations with the user: Match the language the user writes in.

# Secrets / sensitive files

**Never read `.env` (or other secret-bearing files) directly via the Read/readFile tool** —
even in dev they may hold real secrets (OAuth client secrets, JWT keys, DB creds), and
reading them dumps the values into the conversation context. Applies to all projects.

Instead:
- To check a non-sensitive value (e.g. a URL), grep it out one key at a time:
  `grep '^PUBLIC_MAPPER_URL=' .env`.
- To inspect which keys exist or confirm a value's shape without exposing it, mask in bash:
  e.g. `sed -E 's/=.*/=***/' .env` (keys only), or `grep -c SECRET .env`.
- When you need to *edit* `.env`, use `Edit` with a known anchor line rather than reading
  the whole file, or append via bash.

# Common coding rules

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 0. Comments in code
!! Comments in code. Only write _my_, the user, decisions which led to current achitecture in comments inside codebase.  My WHYs, not yours WHYs.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- Explicitly state your assumptions that change the solution's behavior. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.
- Prefer mature, well-maintained libraries over custom implementations.
- Prefer verifying against sources over relying on the model's training knowledge.


## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

Fix the root cause, not the symptom!
Look for implicit state machines and propose a version with explicitly modeled state!

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.
Report what was verified and what could not be verified!

## 5. In short
1. Ask, don't assume. If something is unclear, ask before writing a single line. Never make silent assumptions about intent, architecture, or requirements.
2. Simplest solution first. Always implement the simplest thing that could work. Do not add abstractions or flexibility that weren't explicitly requested.
3. Don't touch unrelated code. If a file or function is not directly part of the current task, do not modify it, even if you think it could be improved.
4. Flag uncertainty explicitly. If you are not confident about an approach or technical detail, say so before proceeding. Confidence without certainty causes more damage than admitting a gap.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.
