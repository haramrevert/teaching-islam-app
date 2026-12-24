### Build
- Each pull request describes its change in its own file in `notes/`, so finished changes no longer block each other.

## Initiative
### One note per pull request
- Every pull request added lines at the same place of `CHANGELOG.md` and `docs/INITIATIVE-LOG.md`, so each merge made
  all other open ones conflict, and a conflicting pull request gets no checks. Now each has its own file, and a script
  collects them. Lines in `CHANGELOG.md` still pass the check, for the pull requests that are open now.
