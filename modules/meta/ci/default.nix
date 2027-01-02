# Renders each job to a GitHub Actions workflow in .github/workflows, which
# `nix run .#write-files` writes. To move to another CI service, add a renderer
# for it beside `githubWorkflow`.
{
  config,
  lib,
  self,
  ...
}:
let
  cfg = config.garden.ci;

  onlyPaths = job: lib.optionalAttrs (job.paths != [ ]) { inherit (job) paths; };

  # Renovate bumps these and the pins in .github/workflows together, so the two
  # stay in sync (see /renovate.json).
  actions = {
    checkout = "actions/checkout@v7";
    install-nix = "cachix/install-nix-action@v32";
    ssh-agent = "webfactory/ssh-agent@v0.10.0";
  };

  githubWorkflow = name: job: {
    inherit name;
    on = {
      workflow_dispatch = { };
    }
    // lib.optionalAttrs (job.schedule != null) {
      schedule = [
        ({ cron = job.schedule; } // lib.optionalAttrs (job.timezone != null) { inherit (job) timezone; })
      ];
    }
    // lib.optionalAttrs (job.pushBranches != [ ]) {
      push = {
        branches = job.pushBranches;
      }
      // onlyPaths job;
    }
    // lib.optionalAttrs job.pullRequests {
      pull_request = onlyPaths job;
    };
    permissions.contents = if job.pushes then "write" else "read";
    concurrency =
      if job.pushes then
        # Never run two at once, and never cancel one that may be pushing
        {
          group = name;
          cancel-in-progress = false;
        }
      else
        # Only the newest run on each branch matters
        {
          group = "${name}-\${{ github.ref }}";
          cancel-in-progress = true;
        };
    jobs.${name} = {
      runs-on = "ubuntu-latest";
      timeout-minutes = job.timeout;
      steps = [
        { uses = actions.checkout; }
      ]
      ++ lib.optional (cfg.sshKeySecret != null) {
        uses = actions.ssh-agent;
        "with".ssh-private-key = "\${{ secrets.${cfg.sshKeySecret} }}";
      }
      ++ [
        {
          uses = actions.install-nix;
          "with".extra_nix_config = "access-tokens = github.com=\${{ secrets.GITHUB_TOKEN }}";
        }
        {
          name = job.description;
          inherit (job) run;
          env = {
            GITHUB_TOKEN = "\${{ secrets.GITHUB_TOKEN }}";
          }
          // lib.optionalAttrs job.pushes {
            GIT_AUTHOR_NAME = "github-actions[bot]";
            GIT_AUTHOR_EMAIL = "41898282+github-actions[bot]@users.noreply.github.com";
            GIT_COMMITTER_NAME = "github-actions[bot]";
            GIT_COMMITTER_EMAIL = "41898282+github-actions[bot]@users.noreply.github.com";
          };
        }
      ];
    };
  };
in
{
  options.garden.ci.sshKeySecret = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "DEPLOY_KEY";
    description = ''
      Name of a CI secret holding an SSH private key, so it can be loaded into
      an SSH agent before each job.
    '';
  };

  options.garden.ci.jobs = lib.mkOption {
    description = ''
      CI jobs, declared independently of any CI service that might run them.
      Each is little more than a shell command, run on a schedule, on a push,
      or on a pull request. Keep the work in a flake package, so you can run it
      locally with `nix run .#<package>`.
    '';
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          description = lib.mkOption {
            type = lib.types.str;
            description = "Name of the workflow step that runs `run`.";
          };
          run = lib.mkOption {
            type = lib.types.lines;
            description = "Shell commands to run from the root of a fresh checkout, with Nix installed.";
          };
          schedule = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Cron expression, in `timezone`. You can always start the job by hand too.";
          };
          timezone = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "America/Toronto";
            description = "IANA time zone for `schedule` (UTC if null).";
          };
          pushBranches = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "main" ];
            description = "Branches that start the job whenever they're pushed to.";
          };
          pullRequests = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Whether opening or updating a pull request starts the job.";
          };
          paths = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "modules/aspects/core/login-screen/**" ];
            description = ''
              Files that a push or pull request must change to start the job (any
              file if empty).
            '';
          };
          pushes = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = ''
              Whether the job commits and pushes. This gives it write access to
              the repo, and commits as github-actions[bot].
            '';
          };
          timeout = lib.mkOption {
            type = lib.types.ints.positive;
            default = 60;
            description = "Minutes before the job times out and is killed.";
          };
        };
      }
    );
  };

  config = {
    perSystem =
      { pkgs, ... }:
      let
        drvPaths = lib.mapAttrs (
          _: host: builtins.unsafeDiscardStringContext host.config.system.build.toplevel.drvPath
        );

        withHeader =
          name: source:
          pkgs.runCommand name { } ''
            {
              echo "# DO-NOT-EDIT. This file was generated from Nix (see modules/meta/ci)."
              echo "# Use \`nix run .#write-files\` to regenerate it."
              cat ${source}
            } > $out
          '';
      in
      {
        files.file = lib.mapAttrs' (
          name: job:
          lib.nameValuePair ".github/workflows/${name}.yml" {
            yaml = githubWorkflow name job;
            format = withHeader;
          }
        ) cfg.jobs;

        # `nix flake check` doesn't evaluate darwinConfigurations by itself, so
        # this forces it.
        #
        # NOTE: It's evaluation only; Linux runners can still check a darwin
        # host (even if they can't build one).
        checks.eval-configs = pkgs.writeText "eval-configs.json" (
          builtins.toJSON {
            darwin = drvPaths (self.darwinConfigurations or { });
            nixos = drvPaths (self.nixosConfigurations or { });
          }
        );
      };
  };
}
