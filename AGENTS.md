# Releases

Channel: alpha.

On a push that changes what users run, publish the next alpha before you finish. Set `manifest.json` `version` to `0.1.0-alpha.N` and tag `v0.1.0-alpha.N`. Create the GitHub Release with `--prerelease`. Do not mark it latest.

Move to beta (`vX.Y.Z-beta.N`), then rc (`vX.Y.Z-rc.N`), then stable (`vX.Y.Z`) only when asked. Beta and rc stay prereleases. Stable drops `--prerelease`.

The same ladder for every repository is in `~/.agents/skills/github-releases/SKILL.md`.
