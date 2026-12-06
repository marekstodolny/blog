---
title: "Reverse-engineering my TR-8S, part 2: the breakthrough and the walls"
date: 2026-11-26 20:00:00 +0100
categories: [reverse-engineering, tr-8s]
tags: [roland, tr-8s, firmware, ai, deepseek, clean-room]
image:
  path: /assets/img/posts/tr8s-updating.jpeg
  alt: The TR-8S mid firmware update, display reading "Updating...".
mermaid: true
---

> Series: [Part 1: how I fell in]({% post_url 2026-10-15-tr8s-part-1-how-i-fell-in %}) · **Part 2: the breakthrough and the walls** · [Part 3: doing it right, and the first dump]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}) · [Part 4: the agentic pipeline]({% post_url 2026-12-06-tr8s-part-4-agentic-pipeline %})
{: .prompt-info }

[Last time]({% post_url 2026-10-15-tr8s-part-1-how-i-fell-in %}) I'd opened up my TR-8S, found the firmware sitting on an external flash chip, and realized the code was encrypted. That's where most of the fun stops. The machine can read its own code; you can't.

This is the part where it started to open up, and then immediately started fighting back.

## Getting past the wall

The encryption was the thing standing between me and *everything*. With it in place, the firmware is just noise. Get past it and suddenly the whole machine is readable: the structure, the behaviour, how the pieces fit.

I'm going to be deliberately vague about *how* I got past it, and I want to be upfront about why.

This is a maintenance-and-interoperability project on a machine I own. Under EU law, the lawful owner of software is allowed to study, test, and even decompile it to fix it and make it work with other things, and a licence can't sign that right away. That's the ground I'm standing on. But that same body of law draws a hard line at **redistributing the manufacturer's protected material**: their code, their samples, and especially anything whose purpose is to defeat a protection measure. Keys live on the wrong side of that line.

So here's the honest, policy-safe version: **the lock on my machine was the same lock already opened, in the open, on a sibling product in the same silicon family.** Once I understood how that family worked, my unit stopped being a special case. The breakthrough wasn't a clever crack of my own. It was realizing I wasn't actually the first one at this door.

What I'll describe from here on is *behaviour and structure in my own words*. Never the key, never the method, never a byte of Roland's code. (Much more on where that line sits in [part 3]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}).)

With the code finally readable, the shape of the thing came into view:

```mermaid
flowchart TD
    UPD["official update file"] --> TAR["plain archive"]
    TAR --> APP["application code<br/>(encrypted)"]
    TAR --> PRESETS["factory presets<br/>(compressed, not encrypted)"]
    APP -->|past the lock| READABLE["readable firmware<br/>structure + behaviour"]
```

The presets, interestingly, were never the hard part: they're just compressed, not locked. All the protection is around the *code*. Which tells you what Roland actually cared about keeping shut.

## The second wall: my own tools

Now I had a mountain of firmware to actually understand, and this is where I ran into a wall I did *not* expect: the tools I reached for kept refusing to help.

Modern AI coding assistants are good at exactly this kind of grind: read a blob, explain a function, spot a pattern. But point one at firmware and ask "what does this do," and a lot of them get nervous. Reverse-engineering *looks* like piracy to a safety filter, even when it's a person repairing hardware they own, which the law explicitly allows. I'd hit a refusal, rephrase, hit another. It's a strange feeling to be told you're not allowed to understand your own drum machine.

I don't even fully blame the filters: they can't see my intent, only the shape of the request. But it meant my obvious helpers were sometimes useless right when I needed them most.

## DeepSeek, and a hidden menu

So I switched tools. I started leaning on **DeepSeek**, which was far more willing to just do the analysis work with me. For a while it was great: it would chew through the boring parts and let me move fast.

And it got me my first real *win on the hardware*: I managed to coax a **hidden debug menu** out of the TR-8S. It's in there, shipped in the firmware, just not shown to you, tucked away behind the utility pages. A tiny, surgical change and suddenly the machine was showing me a screen Roland never meant me to see.

![The TR-8S applying a firmware update](/assets/img/posts/tr8s-updating.jpeg)
_Flashing a change to my own unit. The scary part is always the progress bar: there's no undo button on a drum machine._

That was the moment it stopped being theory. The machine was running something I'd changed, and showing me the result on its own screen. First blood.

## The wall after the win

Then the shine came off.

The more I leaned on DeepSeek for the heavy analysis, the more I noticed it was *confidently wrong*. It would hand me a clean, plausible-sounding answer that turned out to be nonsense: a function that didn't do what it said, a layout that wasn't real. One or two of those is fine. At the scale I needed, it was poison: every "finding" now had to be re-checked by hand, which defeated the point of having help at all.

I'd traded a tool that wouldn't help for a tool I couldn't trust. And I was generating findings faster than I could keep them straight: notes everywhere, half of them maybe wrong, no way to tell which half.

That was the real wall. Not the encryption, that had fallen. The wall was **process**. I needed a way to do this that didn't collapse under its own mess, and that I could actually stand behind, legally and ethically.

So I stopped hacking and started building a system. [That's part 3]({% post_url 2026-12-05-tr8s-part-3-doing-it-right %}), and it's where the dumb, perfect villain of this whole story finally shows up.

---

*Owner-side, clean-room, interoperability-only. No firmware, code, samples or keys here, just my own account of what happened.*
