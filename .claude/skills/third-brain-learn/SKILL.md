---
name: third-brain-learn
description: >
  Third Brain /learn mode. This skill should be used when the user types "/third-brain-learn"
  or asks for a video, transcript or article turned into new lessons for Third Brain for a Roblox game.
metadata:
  version: "0.1.0"
---

# Third Brain: /learn

1. Load the Third Brain playbook first: call the Skill tool with `third-brain-playbook`. If that fails, read `../third-brain-playbook/SKILL.md` next to this skill's folder.
2. Work out which game this is for: the argument after the command, or the game being discussed. Check memory for its details. If it is still unclear, ask one short question.
3. Run the mode:

Get the transcript or content (fetch the link; if YouTube blocks it, search for a transcript site). Pull out the lessons, add them as a new "Source N" and merge them into the matching sections of the playbook (create a new section only for a truly new topic). If the lessons call for a new mode, add a new command skill. Then rebuild and deliver the updated plugin with the cowork-plugin skill, keeping every existing file.

4. Apply every point to the user's actual game, never generic advice. Keep it phone-friendly: lead with the answer, use short lists, and put ready-to-paste prompts or code in code blocks.
5. End with one suggested next command, e.g. `/third-brain-review`.
