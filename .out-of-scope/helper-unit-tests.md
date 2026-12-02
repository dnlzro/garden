# Unit tests for small helpers

This flake doesn't have unit tests (e.g., with nix-unit) or negative flake checks for its small helpers and contracts, such as `toPrettyName`, `mkSymlink`'s throws, `file-handlers` validation or the `single-identity` policy.

## Why this is out of scope

These helpers are a few lines each, and each one fails loudly and clearly at evaluation time when it's misused. `checks.eval-configs` evaluates every host in `nix flake check`, so every helper that a host uses already runs on every check and every push.

A test suite would add a new input and test setup, plus fake hosts or users for the negative cases, to catch mostly someone deliberately editing the helper. When a helper's behaviour matters, it's checked once by hand during the change (e.g., with a temporary edit), and the result is recorded in the issue.

Testing Den's own behaviour is a separate concern (see [testing-den-behaviour.md](testing-den-behaviour.md)).

## Prior requests

- [verification/05: Optionally, add nix-unit tests for the helpers](../.scratch/verification/issues/05-nix-unit-helpers.md)
- [identity/01: Document and test the single-identity contract](../.scratch/identity/issues/01-document-single-identity-contract.md) (the test part)
- [verification/03: Validate `file-types` records, with flake checks](../.scratch/verification/issues/03-validate-file-handlers-records.md) (the flake checks part)
