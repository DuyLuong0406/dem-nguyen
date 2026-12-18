---
name: handoff
description: Save the current session state to docs/handoff.md before /clear or before stopping mid-task.
disable-model-invocation: true
---
Overwrite `docs/handoff.md` with at most 15 lines, no code:

- Goal:
- Done:
- Changed files:
- Decisions:
- Open problems / errors:
- Next step:

Then tell the user in one Vietnamese line: "Đã lưu. Gõ /clear, rồi mở phiên mới bằng: tiếp tục từ docs/handoff.md"
