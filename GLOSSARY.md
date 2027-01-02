# Garden

This Nix flake configures all my machines. It is built on [Den](https://den.denful.dev).

Terms used here are either Den's (defined as this repo uses them) or this repo's own. Where Den has a word for something, use Den's word.

## Language

### Hosts and users

**Host**: A machine that Den configures. Usually named after a plant. Each host has an **Aspect** of the same name. _Avoid_: system, node, box

**User**: A person with an account on one or more **Hosts**, configured through an **Aspect** of the same name. _Avoid_: account

**Class**: The kind of configuration a piece of an **Aspect** is written for, such as `darwin`, `nixos`, or `homeManager`. _Avoid_: platform, target

**Installer image**: The bootable `sapling` image used to install NixOS on a new machine. It's built outside Den, so it isn't a **Host**. _Avoid_: boot medium

### Aspects

**Aspect**: A named, reusable unit of configuration that can include other aspects. Every **Host** and **User** also has an aspect of the same name. _Avoid_: module, feature, profile

**Nested aspect**: An **Aspect** defined under another aspect's name, such as `apps.ai.opencode` under `apps.ai`. _Avoid_: sub-aspect, child aspect

**Default aspect**: The **Aspect** that every **Host** and **User** includes automatically, with no way to opt out. _Avoid_: default role, baseline

**Role**: An **Aspect** that bundles other aspects to describe what kind of machine a **Host** is. A host _opts into_ its roles, unlike the **Default aspect**. _Avoid_: profile, preset

**Base role**: The **Role** that nearly every host includes. It contains what most machines need, but some may leave out. _Avoid_: default role

**Integration**: An **Aspect** holding configuration that only applies when two other aspects are both present. e.g., what lets OpenCode read Gram's editor state. _Avoid_: glue, bridge, connector

**Battery**: A ready-made **Aspect** that ships with Den, such as `host-aspects` or `user-shell`. _Avoid_: built-in, provider

**Workaround**: Configuration that makes up for a bug or a missing feature upstream, and goes once upstream has its own fix. Where Nix can tell that it does, the workaround sets a warning that says what to remove. It sits beside what it fixes, or in a `workarounds.nix` if a **Host** or **Aspect** has several. _Avoid_: hack, quirk, patch

### Data flow

**Attribute value**: A piece of structured data that an **Aspect** emits under an **Attribute**, without knowing who will read it. _Avoid_: quirk

**Attribute**: A name registered in `den.attributes`, under which **Producers** emit **Attribute values** and **Consumers** read the aggregated result. Its `type`, if any, checks each **Attribute value**. _Avoid_: quirk key, quirk

**Producer**: An **Aspect** that emits **Attribute values** under an **Attribute**. _Avoid_: contributor, provider

**Consumer**: Configuration that reads every **Attribute value** under an **Attribute** and turns them into settings. _Avoid_: collector, aggregator

**Policy**: A rule that Den applies wherever its context matches, e.g., for every user, to add includes or to check and reshape **Attribute values**. _Avoid_: hook, constraint

**Pipe**: A step inside a **Policy** that routes, filters, transforms, or combines the **Attribute values** under an **Attribute**. _Avoid_: filter, transform

### State

**State**: Files on a **Host** that Nix didn't put there, such as a service's database. _Avoid_: data

**Persistent state**: **State** that can't be replaced, declared with `persist`. It's kept in `/persist`, and it's what a backup should cover.

**Cached state**: **State** that can be rebuilt, declared with `cache`. It's kept in `/cache`, so that it doesn't have to be.

**Ephemeral state**: **State** that's wiped on purpose, declared with `ephemeral`. **State** that nobody declared is wiped too, but by accident.

**Old root**: A **Host**'s root filesystem from an earlier boot. It's set aside while the **Host** is on trial, and otherwise deleted.

### Public and private

**Pleasance**: The private companion flake for files and config I'd rather not publish. It is laid out like this flake. Private is _not_ the same as secret: nothing in **Pleasance** is encrypted. _Avoid_: private repo, secrets repo

**Private aspect**: An **Aspect** defined in **Pleasance** that adds to the public aspect at the same path. _Avoid_: secret aspect

**Secret**: A value kept encrypted in the repo, such as a password or SSH key, so it's safe to publish. _Avoid_: private

**Checkout**: A repo that a **User** should have cloned in a fixed place, such as this flake or **Pleasance**. _Avoid_: clone

### The flake itself

**Meta-configuration**: Configuration of the flake itself (its helpers, dev shell, CI, and formatting), as opposed to configuration of **Hosts** and **Users**. _Avoid_: infra, tooling
