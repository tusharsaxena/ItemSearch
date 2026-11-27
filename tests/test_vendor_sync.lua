-- tests/test_vendor_sync.lua — the vendored-payload gate (testing-§11), delegated to the kit.
--
-- libs/LibKa0s/ and tests/_kit/ must be byte-identical to what LibKa0s published at the tag the
-- root CLAUDE.md provenance line names, and the runner must be recorded 100755 in the git index.
-- The comparison is the kit's; nothing is reimplemented here. The icon folder is held to the
-- `LibKa0s icons:` declaration directly under the provenance line.
--
-- PRE-TAG (until the Item Search split's close-out, IS-G1): the payloads were vendored from the
-- LibKa0s release branch at v1.119.0 before its tag exists. The probe asks for the tagged Core.lua,
-- so until `v1.119.0` is tagged the two payload cases are a declared skip ("checkout absent") and
-- the runner case still runs; once the tag exists they compare against it with no edit here. The
-- close-out drops the `probe` opt (the kit's default) after the re-vendor check passes.
local VendorSync = dofile("tests/_kit/vendor_sync.lua")

VendorSync.register(_G.IS_TEST, { probe = "v1.119.0:LibKa0s/Core.lua" })
