---
title: "Reverse-engineering my TR-8S, part 4: the agentic pipeline (and what never leaves my disk)"
date: 2026-12-06 11:00:00 +0100
categories: [reverse-engineering, tr-8s]
tags: [roland, tr-8s, agents, ai, deepseek, clean-room, tooling, libre-tr8s]
image:
  path: /assets/img/posts/tr8s-flash-sdram.jpeg
  alt: Close-up of the TR-8S firmware flash and SDRAM chips.
mermaid: true
---

> Series: [Part 1: how I fell in]({% post_url 2026-10-15-tr8s-part-1-how-i-fell-in %}) · [Part 2: the breakthrough and the walls]({% post_url 2026-11-26-tr8s-part-2-breakthrough-and-walls %}) · [Part 3: doing it right, and the first dump]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}) · **Part 4: the agentic pipeline**
{: .prompt-info }

In [part 2]({% post_url 2026-11-26-tr8s-part-2-breakthrough-and-walls %}) I hit a wall that wasn't technical: a cheap AI assistant that would happily do the boring analysis work *and* be confidently wrong about half of it. In [part 3]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}) I said the fix was to build a system. This post is that system, in detail, because the pipeline turned out to be the most interesting thing I built, more interesting than any single firmware finding.

Think of it as a little factory that reverse-engineers firmware, staffed by cheap, forgetful, occasionally-lying robots, run by a strict foreman, where every claim has to show its receipts. Here's how it holds together.

## The swarm: one manager, many cheap workers

The shape is deliberately boring: one smart, expensive brain directing a crowd of cheap, replaceable ones.

```mermaid
flowchart TD
    MGR["manager (me + a capable model)<br/>picks the next question, triages results"]
    MGR -->|dispatches bounded tasks| POOL
    subgraph POOL["sandboxed workers (cheap DeepSeek models)"]
      E["explorer"]
      A["analyst"]
      X["crosscheck"]
    end
    POOL -->|evidence-backed claims| STORE[("facts store")]
    STORE -->|triage + verify| MGR
```

Each worker is a sandboxed agent running a cheap model. The grunts run on a fast, cheap DeepSeek tier; a slightly smarter DeepSeek does cross-checking. They come in **roles**, and every role has a hard budget: so many turns, so many minutes, so many tokens, a daily spend cap, and a pre-flight that refuses to start new work if the real account balance is too low. A worker is cheap and disposable *on purpose*: if one wanders off or burns its budget, it dies and the next one picks up from its notes.

The manager (me, plus a capable model doing the orchestration) never does the grind. It decides what question to ask next, hands out one bounded task at a time, and judges what comes back. That division is the whole trick: the expensive brain is rare and careful; the cheap brains are many and cautious.

## The facts store: a shared brain that demands receipts

The real heart of it isn't the agents, it's the thing they write into. Every worker reads from and writes to one **append-only facts store** (SQLite with full-text search), and it runs on one unforgiving rule:

> No claim exists unless it can re-run.

Every fact carries its receipts: the exact command, the tool, the input file *and that file's checksum*, a digest of the output (literally a SHA-256 of the command's stdout, so a verifier reproduces it by re-running and re-hashing), and a short excerpt **in the worker's own words**. No pasted firmware bytes, ever.

```mermaid
flowchart LR
    CLAIM["a worker's claim"] --> EV{"has re-runnable<br/>evidence?"}
    EV -->|yes| HIGH["can be 'high' confidence"]
    EV -->|"no, just reasoning"| MED["capped at 'medium' + states its logic"]
    EV -->|"neither"| DROP["not recorded, a bare guess"]
    HIGH --> VERIFY["a different agent verifies<br/>(never yourself)"]
```

A few rules fall out of that, and they're the ones that actually killed the part-2 problem:

- **No evidence, no "high."** A reading-based judgement is a *hypothesis*, capped at medium, and it has to say what test would confirm it. A claim with neither evidence nor reasoning doesn't get written down at all.
- **You never confirm your own fact.** Verification is a different agent's job. A confident worker doesn't get to grade its own homework.
- **Addresses are observations, not overwrites.** When a worker pins down what some address *is*, it records that as one observation among many. Disagreements are kept on purpose; the "answer" is the consensus of all observations, and a name that lots of agents agree on but *nobody* backed with evidence is flagged as exactly that: a shared guess.
- **Nothing is learned twice.** Leads go in a queue, dead-ends get recorded so nobody retries them, and a worker about to run out of budget writes a handoff so the next one continues instead of restarting.

It's a lot of bureaucracy for a hobby project. It's also the only reason I now trust what the robots tell me.

## Two shelves of tools

Tooling flows one direction, from a scratch drawer up into a committed toolbox:

| Shelf | Where | What lives there |
|---|---|---|
| **Scratch drawer** | `local/agents/tools/` (private) | one-off tools a worker writes mid-task, registered with a test against a known output |
| **Committed toolbox** | `src/analysis/` (public) | the tools that earned their place: static-analysis helpers, cross-version comparers, format readers |

The rule for workers is *reuse before you build*: check the toolbox and the scratch registry first, and only build the missing piece. A scratch tool that gets reused by two or more tasks, with a passing test, becomes a **graduation candidate**, and promoting it into the public toolbox is the manager's call, never the worker's. Tools have to earn their way up.

## The sandbox: how I keep the robots on a leash

Letting a swarm of cheap agents loose near firmware is a good way to make a mess, or a security problem. So the workers are boxed in hard:

- they run through a sandbox wrapper that contains them;
- **no network** beyond their model provider, so they can't phone home or fetch anything;
- **no hardware access**, so nothing in the pipeline touches the actual drum machine;
- **no git**: they can't commit, push, or change branches; they leave edits in a scratch worktree and the runner collects them;
- telemetry and tracking are forced off on every call.

The flashing and the hardware dumps, the parts with real risk, stay firmly in my own hands. The robots only ever read and reason.

## The line: what's public, and what never leaves my disk

This is the part I most want to get right, because it's the whole ethic of the project. [libre-tr8s](https://github.com/marekstodolny/libre-tr8s) is a public repo. The raw reverse-engineering lives on my disk and *stays there*. The boundary isn't vibes, it's enforced by construction.

| 🌍 Public (in the repo) | 🔒 Local-only (`local/`, git-ignored, never published) |
|---|---|
| my own tools and format readers | the firmware images themselves (Bring Your Own Firmware) |
| the function-level emulator | the decryption key and anything derived from it |
| the agent pipeline's *code* | decrypted payloads, carved regions |
| clean-room docs, behaviour in my words | the live memory dumps off the unit |
| the knowledge base's *clean* facts | raw disassembly / decompiler output |
| `artifacts/MANIFEST`, checksums only | the live agent runtime (facts DB, configs, scratch tools) |
| the publishing policy + the guard | the crypto-research work, raw photos, working notes |

And it's enforced three ways, so a tired-at-midnight me can't fumble it:

1. **`.gitignore` blocks the dangerous file types by construction**: firmware blobs, images, decrypted and extracted directories, the whole `local/` tree. You'd have to fight the repo to commit a firmware file.
2. **A publishing-guard hook** scans every staged change before it can land and *blocks* hard violations (firmware, keys, samples, decompiler dumps) while flagging gray-zone stuff for me to look at.
3. **The workers themselves** mark sensitive findings `local_only` and are forbidden, in their rulebook, from ever pasting a byte of firmware, a key, or a line of disassembly into a fact.

So when I tell you in [part 3]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}) that these posts contain no addresses and no keys, that's not me being careful by hand each time. It's a property the whole system is built to guarantee.

## Why build all this for one drum machine?

Honestly? Because the pipeline is reusable and the drum machine isn't the point.

I set out to reverse-engineer something *and* to build a proper framework for doing it, and the framework is the part I'll carry to the next thing, whatever that is. A disciplined, evidence-cited, clean-room way to point a swarm of cheap models at a hard problem without drowning in their mistakes is useful far beyond one Roland box. The TR-8S just happened to be the hard problem I loved enough to build it for.

If that's your kind of fun (the agents, the evidence discipline, the clean-room line, or just the firmware itself) the whole thing is open:

- 🛠 [github.com/marekstodolny/libre-tr8s](https://github.com/marekstodolny/libre-tr8s)
- 📚 [marekstodolny.github.io/libre-tr8s](https://marekstodolny.github.io/libre-tr8s/)
- 🤝 [CONTRIBUTING](https://github.com/marekstodolny/libre-tr8s/blob/main/CONTRIBUTING.md): bring your own firmware, cite your evidence, keep it clean-room

Come build the factory with me. The robots could use the supervision.

---

*Owner-side maintenance & interoperability project, done clean-room. Not affiliated with or endorsed by Roland. No firmware, code, samples, or keys here, just my own words.*
