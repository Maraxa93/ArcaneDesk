local addonName, ns = ...
ns = ns or _G.MageServices or {}
_G.MageServices = ns

-- Protocol metadata only. Cross-player messages are intentionally disabled
-- until the current Forever build's addon-message API and channel policy are tested.
ns.Protocol = {
    prefix = "MAGESVC",
    version = 1,
    enabled = false,
}
