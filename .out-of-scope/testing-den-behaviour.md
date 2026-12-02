# Testing Den's own behaviour

This flake doesn't have checks that test what Den itself guarantees, such as strict schemas rejecting undeclared attributes.

## Why this is out of scope

Den has its own test suite for its features (e.g., `templates/ci/modules/public/c4-den-surface/strict.nix` covers strict mode). Repeating those tests here would only catch Den changing its behaviour, and a breaking change like that is Den's to make visible (in its changelog or as an evaluation error), not ours to detect.

Our checks cover this flake's own code and configuration instead. For example, `checks.eval-configs` evaluates every host, which already fails on an undeclared host or user attribute while strict mode is on.

This doesn't rule out checking this flake's own helpers and contracts that happen to sit on top of Den (e.g., the `single-identity` quirk policy in `modules/den/quirks/identity.nix`).

## Prior requests

- [verification/04: Add a flake check for the strict schema](../.scratch/verification/issues/04-strict-schema-check.md)
