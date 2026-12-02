# Roles

A role is a named bundle of aspects describing what kind of machine a host is. The use of roles is generally preferred over hand-picking aspects for each host, as it encourages reuse and discourages code duplication.

`base` is the role that all hosts are expected to include (though not necessarily). Anything every host must have, with no opting out, belongs in `den.default` instead.
