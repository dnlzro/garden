# Garden

The flake that configures all my machines, built on Den. Terms here are either Den's, defined as this repo uses them, or this repo's own. Where Den has a word for something, use Den's word.

## Language

### Hosts and users

**Host**: A machine that Den configures, named after a plant. Each host has an **Aspect** of the same name. _Avoid_: system, node, box

**User**: A person with an account on one or more **Hosts**, configured through an **Aspect** of the same name. _Avoid_: account

**Class**: The kind of configuration a piece of an **Aspect** is written for, such as `darwin`, `nixos` or `homeManager`. `homeDarwin` is Home Manager config that only applies on darwin hosts; macOS-only config (all of `macos.*`, and the macOS parts of other aspects) goes in it, so it's a no-op elsewhere. It isn't the same as host vs user. _Avoid_: platform, target

**Installer image**: The bootable `sapling` image used to install NixOS on a new machine. It's built outside Den, so it isn't a **Host**. _Avoid_: boot medium

### Aspects

**Aspect**: A named, reusable unit of configuration that can include other aspects. Every **Host** and **User** also has an aspect of the same name. _Avoid_: module, feature, profile

**Nested aspect**: An **Aspect** defined under another aspect's name, such as `apps.ai.opencode` under `apps.ai`. _Avoid_: sub-aspect, child aspect

**Default aspect**: The **Aspect** that every **Host** and **User** includes automatically, with no way to opt out. _Avoid_: default role, baseline

**Role**: An **Aspect** that bundles other aspects to describe what kind of machine a **Host** is. A host opts into its roles, unlike the **Default aspect**. _Avoid_: profile, preset

**Base role**: The **Role** that nearly every host includes, holding what most machines need but some may leave out. _Avoid_: default role

**Integration**: An **Aspect** holding configuration that only matters when two other aspects are both present, such as what lets OpenCode read Gram's editor state. _Avoid_: glue, bridge, connector

**Battery**: A ready-made **Aspect** that ships with Den, such as `host-aspects` or `user-shell`. _Avoid_: built-in, provider

### Data flow

**Quirk**: A piece of structured data that an **Aspect** emits under a **Quirk key**, without knowing who will read it. _Avoid_: quirk value

**Quirk key**: A registered name, such as `identity`, under which **Producers** emit **Quirks** and **Consumers** read them all together. _Avoid_: quirk (for the name itself), quirk name, data route

**Producer**: An **Aspect** that emits **Quirks** under a **Quirk key**. _Avoid_: contributor, provider

**Consumer**: Configuration that reads every **Quirk** under a **Quirk key** and turns them into settings. _Avoid_: collector, aggregator

**Policy**: A rule that Den applies wherever its context matches, for example for every user, to add includes or to check and reshape **Quirks**. _Avoid_: hook, constraint

**Pipe**: A step inside a **Policy** that routes, filters, transforms or combines the **Quirks** under a **Quirk key**. _Avoid_: filter, transform

### Public and private

**Pleasance**: The private companion flake for files and config I'd rather not publish, laid out like this one. Private isn't secret: nothing in it is encrypted. _Avoid_: private repo, secrets repo

**Private aspect**: An **Aspect** defined in **Pleasance** that adds to the public aspect at the same path. _Avoid_: secret aspect

**Secret**: A value kept encrypted in the repo, such as a password or SSH key, so it's safe to publish. _Avoid_: private (for encrypted values)

**Checkout**: A repo that a **User** should have cloned in a fixed place, such as this flake or **Pleasance**. _Avoid_: clone

### The flake itself

**Meta-configuration**: Configuration of the flake itself (its helpers, dev shell, CI and formatting), as opposed to configuration of **Hosts** and **Users**. _Avoid_: infra, tooling
