# Dawarich without branding on the pages it shows people who aren't signed in;
# e.g., shared location links
{ dawarich }:
dawarich.overrideAttrs (prevAttrs: {
  patches = (prevAttrs.patches or [ ]) ++ [ ./unbranded-shares.patch ];
})
