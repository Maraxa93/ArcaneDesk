local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

-- Reserved protocol metadata. Addon-message transport is not implemented yet;
-- validate the Forever client API and channel restrictions before enabling it.
ns.Protocol = { prefix = "MAGESVC", version = 1 }
