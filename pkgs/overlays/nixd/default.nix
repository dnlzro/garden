# nixpkgs' nixd 2.9.4 fails to build against LLVM 23, which inserted a
# `vfs::FileSystem *VFS` parameter before `EnvVar` in
# `llvm::cl::ParseCommandLineOptions`.
final: prev: {
  nixd = prev.nixd.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./llvm-23.patch ];
  });
}
