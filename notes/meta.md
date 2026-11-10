The primary goal of this flake is to configure machines (a.k.a. hosts). In pursuit of that goal, the flake must also configure itself. It must wire together helpers and libraries that enable machine configuration. It must provide a development shell with commands to format, build, deploy, etc.

From the Oxford English Dictionary:

> **_meta- (prefix)_**
>
> Prefixed to various terms to denote something of a second-order or more fundamental kind, esp. a construct, method, classification, etc., which is concerned with the underlying principles of a system, or applies to the whole of a system.

Thus, all configuration of the configuration is referred to as meta-configuration. _See [modules/meta](../modules/meta)._
