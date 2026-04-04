---
name: ralph-loop
description: Iterative autonomous loop that repeatedly executes a task prompt, building on previous work each iteration until completion criteria are met. Use when the user says "ralph loop", "loop", "keep iterating", "run until done", or wants autonomous iterative improvement on a well-defined task.
tags: [core, automation, iteration]
---

# Ralph Loop

Implements the Ralph Wiggum iterative development technique for EvoScientist.
The same prompt is executed repeatedly, with each iteration building on the
previous work visible in the workspace files.

## When to Use

- User says "ralph loop", "loop this", "keep going until done"
- Tasks with clear, testable success criteria
- Iterative refinement (fix bugs, add tests, improve code quality)
- Greenfield implementation that benefits from incremental progress

## When NOT to Use

- Tasks requiring human judgment or design decisions
- One-shot operations (single file edits, lookups)
- Unclear success criteria

## How It Works

Each iteration:
1. Read the task prompt from `/ralph-prompt.md`
2. Read the state from `/ralph-state.json`
3. Execute the task (write code, run tests, fix issues)
4. Update the state file with results
5. Check completion criteria
6. If not complete and under max iterations, go to step 1

The agent sees its own previous work in workspace files, enabling
self-referential improvement.

## Workflow

### Step 1: Initialize

When the user provides a task and triggers this skill:

1. Write the user's task prompt to `/ralph-prompt.md`
2. Create `/ralph-state.json`:
```json
{
  "status": "running",
  "current_iteration": 0,
  "max_iterations": 20,
  "completion_promise": "",
  "history": []
}
```
3. Ask the user for:
   - **Max iterations** (default: 20)
   - **Completion promise** — a phrase that signals the task is done
     (e.g., "ALL TESTS PASS", "REFACTOR COMPLETE")
   - If the user already provided these (e.g., "loop 10 times until tests pass"),
     extract them and skip asking.

### Step 2: Execute Loop

For each iteration:

1. Read `/ralph-state.json` to get current state
2. Read `/ralph-prompt.md` to get the task
3. Increment `current_iteration`
4. **Execute the task**: Follow the prompt instructions. Use sub-agents as needed:
   - Code changes → code-agent
   - Bug fixes → debug-agent
   - Analysis → data-analysis-agent
5. After executing, **assess progress**:
   - What was accomplished this iteration?
   - What remains?
   - Are completion criteria met?
6. Update `/ralph-state.json`:
```json
{
  "status": "running",
  "current_iteration": 3,
  "max_iterations": 20,
  "completion_promise": "ALL TESTS PASS",
  "history": [
    {"iteration": 1, "summary": "Set up project structure", "done": false},
    {"iteration": 2, "summary": "Implemented core logic", "done": false},
    {"iteration": 3, "summary": "All 12 tests passing", "done": true}
  ]
}
```

### Step 3: Check Completion

After each iteration, check if the loop should stop:

**Stop if ANY of these are true:**
- `current_iteration >= max_iterations`
- Completion promise criteria are satisfied
- Two consecutive iterations made zero meaningful progress
- A critical error prevents further progress

**If stopping**, set `status` to `"completed"` or `"stopped"` in the state file.

**If continuing**, go back to Step 2.

### Step 4: Report

When the loop ends, write a summary to `/ralph-report.md`:
- Total iterations completed
- What was accomplished
- Final status (completed vs stopped)
- Remaining work (if stopped early)

## State File Reference

`/ralph-state.json` fields:
- `status`: "running" | "completed" | "stopped"
- `current_iteration`: current iteration number
- `max_iterations`: upper bound
- `completion_promise`: text criteria for completion
- `history`: array of per-iteration summaries

## External Loop (Alternative)

For running across separate sessions, use the helper script:

```bash
# From workspace directory
bash /skills/ralph-loop/scripts/ralph-external.sh "Your task prompt" --max-iterations 10
```

This calls `EvoSci --prompt` repeatedly, similar to the original Ralph technique.

## Example Usage

User: "Ralph loop: add comprehensive unit tests to src/auth.py until coverage > 90%. Max 15 iterations."

Agent will:
1. Create `/ralph-prompt.md` with the test-writing task
2. Create `/ralph-state.json` with max_iterations=15, completion_promise="coverage > 90%"
3. Iteration 1: Analyze src/auth.py, write initial tests
4. Iteration 2: Run tests, check coverage, add missing cases
5. Iteration 3: Fix failing tests, add edge cases
6. ...continue until coverage > 90% or 15 iterations
7. Write `/ralph-report.md` with results
