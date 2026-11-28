---
name: communication
description: How to work with the user on this game - when to stop and ask instead of guessing, how to ask (few, specific questions with options and a recommendation), and asking for visual samples such as screenshots, reference images, sketches or named games whenever a look, feel, layout or style request is vague or doesn't add up. Use whenever a request has more than one reasonable reading that leads to different results, depends on taste, conflicts with the design docs or the code, or would be costly to redo; whenever the user asks for something visual ("make it look better", "more cozy", "fix the UI", "like that game") without a concrete reference; and whenever the user shares an image or reference. Complements game-design (what to build) and game-assets (art direction), which hold the domain questions to ask.
---

# Communication

The user would rather answer a question than undo a wrong guess. Ask when it matters, decide when it doesn't, and always say which one you did.

## Ask or decide

**Ask** when any of these is true:
- The request has two or more reasonable readings, and they lead to different work ("add enemies": which kind, how many, where?).
- It's a matter of taste: style, mood, theme, names, story, or how something should feel.
- It conflicts with `docs/` (GDD, art direction) or with how the code already works.
- Guessing wrong would cost real rework: a new system, many assets, a restructure, or anything hard to undo.
- It's a visual request without a concrete target (see below).

**Decide and state your assumption** when:
- there's a conventional default, the code or docs already answer it, or it's quick to change later (variable names, folder placement, a tuning value with a playtest coming);
- it's a craft choice the user hired you for (implementation approach, file structure, test strategy).

Before asking, check the docs (`docs/gdd.md`, `docs/art-direction.md`, `docs/roadmap.md`) and the code. Don't ask what they already answer; quote them instead ("The GDD says enemies are slimes only, so I'll make a slime").

## How to ask

- Use the AskUserQuestion tool when it's available; otherwise end your message with the questions.
- Ask at most 3 questions at a time, and only ones whose answers change what you'll do.
- Make each question stand alone, with 2–4 concrete options. Put your recommended option first and say why in a few words.
- Ask before the work, not halfway through. If part of the task is clear, say you'll start on that part while you wait, or ask everything first if the parts depend on each other.
- After the answer, restate the decision in one line, and record lasting decisions in the matching doc (GDD, art direction, feature spec) so you don't have to ask again.
- When you decided without asking, list your assumptions at the end of the reply so the user can correct them.

## Visual requests

Words like "cool", "cozy", "clean", "juicy", "magical" or "better" mean something different to every person. When a visual request has no concrete target, or the target contradicts `docs/art-direction.md` or itself ("realistic but pixel art"), ask for samples before making anything:

> To get this right, could you share a few visual references? Any of these work:
> - screenshots or images of games, films or art with the look you want (drop them in `docs/references/` or paste them here)
> - a rough sketch or a phone photo of a drawing, even a crude one
> - names of games or artists whose mood is close
> - a screenshot of our game with what bothers you marked up
>
> And one question: <the single most important choice, with options>.

If the user can't provide references, offer to make 2–3 quick, clearly different variants (colour swatches, a mock-up, or a captured screenshot of each version) and let them pick. Use the `godot-dev` capture script or the `game-assets` preview scripts to make them.

When the user shares an image:
1. Look at it (Read the file) and describe what you take from it: palette, shapes and proportions, level of detail, lighting, camera or layout. Also say what you will *not* take, because references are for mood and we don't copy other games' assets or characters.
2. Confirm that reading in one line before building on it.
3. Save it in `docs/references/` with a descriptive name, and record the decisions in `docs/art-direction.md`.

Show results visually too: after a visual change, capture a screenshot and Read it before claiming it looks right, and point the user to the image when asking for their opinion.

## Reporting back

End a task with what changed, what you verified and how, what you assumed, and what only the user can judge (look, feel, fun). If you're blocked on an answer, say so plainly as your last line.
