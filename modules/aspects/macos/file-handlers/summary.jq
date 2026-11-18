# Summarizes the dutix JSON reports (one per app) for macos.file-handlers.
# Prints one summary line for all apps, then one warning per problem.
#
# Each input is a dutix envelope ({api_version, command, data, error}); the
# report is under .data. Envelopes without data (e.g. errors) are skipped.

def shown: if (.extension // "") != "" then "." + .extension else .target end;
def targets: map(shown) | unique | if length > 3 then "\(length) types" else join(", ") end;
def changed: [.items[] | select(.status == "success")];
def problems: [.items[] | select(.status == "failed" or .declined or (.status == "skipped" and .warning))];
def unregistered: .unregistered // [];
def actions:
  [ (changed | select(length > 0) | "set for \(targets)"),
    (select(.registered) | "registered"),
    (unregistered | length | select(. > 0)
      | "unregistered \(if . == 1 then "another copy" else "\(.) other copies" end)") ];
def settled: (actions | length) == 0 and (problems | length) == 0;

[.[] | .data // empty] | (
  [map(select(settled) | .app.name) | select(length > 0) | join(", ") + " up to date"]
  + [.[] | select(actions | length > 0) | "\(.app.name) \(actions | join(", "))"]
  | if length > 0 then "file-handlers: " + join("; ") else "" end
),
(
  .[] | .app.name as $app | .items[]
  | if .status == "failed" then "file-handlers: could not set \($app) for \(shown): \(.error // "unknown error")"
    elif .declined then "file-handlers: kept the current app for \(shown) (declined in the dialog)"
    elif .status == "skipped" and .warning then "file-handlers: \($app), \(shown): \(.warning)"
    else empty end
)
