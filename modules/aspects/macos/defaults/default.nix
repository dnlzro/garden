# TIP: To find the domain and key behind a setting, change it in System
# Settings while watching with User Defaults Watcher
# (https://adamwulf.gumroad.com/l/user-defaults-watcher)
{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath { };
}
