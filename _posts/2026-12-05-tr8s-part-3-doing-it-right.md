---
title: "Reverse-engineering my TR-8S, part 3: doing it right, and the first dump"
date: 2026-12-05 18:00:00 +0100
categories: [reverse-engineering, tr-8s]
tags: [roland, tr-8s, firmware, clean-room, libre-tr8s, right-to-repair, open-source]
image:
  path: /assets/img/posts/tr8s-duck.jpeg
  alt: A rubber debugging duck on the laptop, TR-8S in the foreground showing its version screen.
mermaid: true
---

> Series: [Part 1: how I fell in]({% post_url 2026-10-15-tr8s-part-1-how-i-fell-in %}) · [Part 2: the breakthrough and the walls]({% post_url 2026-11-26-tr8s-part-2-breakthrough-and-walls %}) · [Part 3: doing it right, and the first dump]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}) · **Part 4: the agentic pipeline**
{: .prompt-info }

At the end of [part 2]({% post_url 2026-11-26-tr8s-part-2-breakthrough-and-walls %}) I had the thing I'd wanted (the firmware was readable) and a mess I hadn't expected. Findings scattered everywhere, half of them maybe wrong, and a fast-but-unreliable assistant generating more of them than I could check. I was moving fast and learning nothing I could trust.

So I stopped hacking and did the thing engineers do when the hacking gets out of hand: I built a system.

## libre-tr8s

[**libre-tr8s**](https://github.com/marekstodolny/libre-tr8s) is that system. It started as scaffolding for my own sanity and turned into something I actually want to share: an open, disciplined toolkit and knowledge base for keeping the TR-8S alive.

The core idea is simple. Every single thing I learn goes into one place, with the evidence attached, tagged as *observed*, *inferred*, or *unknown*. Nothing gets to be a "fact" just because an AI said it confidently. If it's not backed by something I can point at, it's a guess, and it's labelled as one. That one rule fixed the part-2 mess. I stopped re-deriving things I'd already figured out, and I stopped trusting things I hadn't actually checked.

Around that knowledge base there's a set of host-side tools I wrote from scratch: format readers, a function-level **emulator** so I can test a change offline before I ever risk the hardware, and a little pipeline for doing the boring analysis at scale without drowning.

```mermaid
flowchart LR
    Q["one bounded question"] --> WORK["cheap workers<br/>do the grunt analysis"]
    WORK --> STORE[("shared facts store<br/>evidence + tags")]
    STORE --> VERIFY["I verify against<br/>the emulator"]
    VERIFY -->|holds up| STORE
    VERIFY -->|wrong| Q
    STORE --> DOCS["clean-room docs<br/>in my own words"]
```

The emulator is the hero of this setup. It lets me prove a change is correct *in software*, byte for byte, before I hand it to a machine that has no undo button.

### The clean-room line (why this blog has no addresses in it)

Here's the part I care about most, and the reason these posts stay deliberately vague in places.

I'm doing this as the **owner** of the hardware. In the EU, if you own a piece of software you're allowed to study it, test it, and even decompile it to fix it and make it work with other things, and a licence can't take that right away. That's real, and it's the whole legal footing for this project.

But that right stops at **redistribution**. I can learn how my machine works and describe it *in my own words*. I cannot hand out the manufacturer's code, its sound samples, or (especially) anything whose job is to defeat a protection measure. So the rule I hold myself and the repo to is:

| ✅ Fair game | ❌ Never |
|---|---|
| my own tools and code | Roland firmware files (original *or* patched) |
| clean-room docs, in my words | decompiler / disassembler output |
| minimal, change-only byte patches | sound samples, DSP microcode |
| OSS components under their licences | keys or anything that bypasses protection |

That's why you won't find a single memory address, key, or dump in this series. Not because I'm being coy, but because publishing those would cross a line the whole project exists to respect. [The repo's publishing policy](https://github.com/marekstodolny/libre-tr8s/blob/main/PUBLISHING-POLICY.md) spells it out, and there's a pre-commit guard that scans every change and blocks violations before they can land.

## The villain was a 2mm piece of plastic

With the framework in place, I went after the thing I'd wanted all along: getting the machine to dump its own memory, so I could study the *live* system instead of only the static image.

It didn't work. Then it didn't work again. For the better part of a day, every attempt produced the same result: an empty file, or no file at all. I rebuilt everything. I second-guessed the whole approach. I assumed my code was wrong, because my code is usually wrong.

Then I noticed the tell: **even the stock, factory backup feature couldn't write to the card either.**

![The TR-8S after a successful update, with the SD adapter sitting on the desk](/assets/img/posts/tr8s-sd-slider.jpeg)
_"Update Finished." And there on the desk, the actual culprit: the little write-protect slider on the SD adapter._

The SD card's write-protect tab was flipped to locked. That's it. That's the whole villain. A two-millimetre plastic slider on the side of the card had been quietly refusing every write, from my code and Roland's alike, and I'd spent a day blaming everything *but* the one dumb physical thing. If debugging has a signature move, it's this: the bug is never where your ego wants it to be.

Flip the slider. And then:

![The dump files appearing on the SD card](/assets/img/posts/tr8s-sd-dump-files.png)
_Files. Actual files, written by the running machine, from the inside._

It worked. I got a capture of the machine's live memory, pulled straight off the unit while it was running: a picture of the TR-8S taken from the inside, which is exactly the thing I'd been chasing since the beginning.

## What this can and can't become

I want to be honest about the ceiling, because overpromising is how these projects lose trust.

The TR-8S splits the work between two brains: the main ARM processor (the part I can read and modify) and a separate DSP co-processor that does the actual sound synthesis, whose inner workings aren't in the image I can see.

```mermaid
flowchart LR
    subgraph reachable["reachable by an owner"]
      SEQ["sequencer"]
      UI["UI / pages"]
      MIDI["MIDI / SysEx"]
      IO["file I/O"]
      TRIG["how & when voices trigger"]
    end
    subgraph wall["behind the wall"]
      DSP["the drum-synthesis engine itself"]
    end
    reachable -.->|hard boundary| wall
```

So: owner mods can reach a *lot*. The sequencer, the interface, MIDI, file handling, how and with what parameters sounds get triggered. They can't replace the synthesis engine. Big playground, one hard wall. Every feature worth building lives inside that playground, and there's more than enough there to give this machine a serious second life.

## Why I'm doing this in the open, and an invite

I started this because I wanted to try reverse-engineering something real, build a proper framework for it, and give a machine I love more than its firmware allows. I still don't know if I want Roland's newer, bigger box. I just want to see how far *this* one goes, and learn a whole stack of things on the way.

But the best part of the detour was realizing it doesn't have to be a solo thing. The reason most of these efforts die is that everyone re-derives the same facts alone, in the dark, and then burns out. libre-tr8s is built the opposite way: evidence-cited, in the open, clean-room, so that what one owner learns the next owner can just *pick up*.

If any of this is your kind of fun (firmware, embedded, Roland gear, or just the Right-to-Repair spirit of keeping good hardware alive) **come work on it with me.**

- 🛠 The project: [github.com/marekstodolny/libre-tr8s](https://github.com/marekstodolny/libre-tr8s)
- 📚 The docs: [marekstodolny.github.io/libre-tr8s](https://marekstodolny.github.io/libre-tr8s/)
- 🤝 How to help: [CONTRIBUTING](https://github.com/marekstodolny/libre-tr8s/blob/main/CONTRIBUTING.md), bring your own firmware, cite your evidence, keep it clean-room
- 💬 Or just [open an issue](https://github.com/marekstodolny/libre-tr8s/issues) and say hi

Bring your own unit, bring your curiosity. Let's see how far this thing goes.

---

*Owner-side maintenance & interoperability project, done clean-room. Not affiliated with or endorsed by Roland. No firmware, code, samples, or keys here, just my own words. Flashing modified software can brick your hardware; everything here is at your own risk.*
