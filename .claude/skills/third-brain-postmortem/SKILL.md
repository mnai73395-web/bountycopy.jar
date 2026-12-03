---
name: third-brain-postmortem
description: >
  Third Brain /postmortem mode. This skill should be used when the user types "/third-brain-postmortem"
  or asks for their stats analyzed (CCU, D1, D7, CTR, conversion) or why their game flopped for a Roblox game.
metadata:
  version: "0.1.0"
---

# Third Brain: /postmortem

1. Load the Third Brain playbook first: call the Skill tool with `third-brain-playbook`. If that fails, read `../third-brain-playbook/SKILL.md` next to this skill's folder.
2. Work out which game this is for: the argument after the command, or the game being discussed. Check memory for its details. If it is still unclear, ask one short question.
3. Run the mode:

Read CCU, session length, D1, D7, CTR and conversion against the benchmarks in the playbook (§7, §11). Diagnose the most likely cause and name the next single test to run. Ask for any missing stat that matters.

4. Apply every point to the user's actual game, never generic advice. Keep it phone-friendly: lead with the answer, use short lists, and put ready-to-paste prompts or code in code blocks.
5. End with one suggested next command, e.g. `/third-brain-review`.
