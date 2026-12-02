# Standalone Home Manager configurations

This flake doesn't define standalone Home Manager configurations (`den.homes`). Users' Home Manager config is only applied through a host that Den manages, with nix-darwin or NixOS.

## Why this is out of scope

A standalone home is only useful on a machine this flake doesn't manage, such as a work Mac without nix-darwin, and there's no such machine. Supporting one would mean keeping every user aspect working without a host: no `osConfig`, no host-level secrets (agenix installs user keys through the host), and no `homeDarwin` routing, which depends on the host's class.

## Prior requests

- [standalone-home/01: Add a standalone `homes` entry for `daniel`](../.scratch/standalone-home/issues/01-standalone-home-for-daniel.md)
