# Release key

`werm-release.public` is the public half of the WPM key that signs WERM
packages. It is the owner's release key, also used for WFC and WCRT packages
(`release_keys/wfc-release.public` in the WFC repository).

Trust it once, and `wpm install werm` needs no `--allow-unsigned`:

```powershell
Invoke-WebRequest https://github.com/Thewafflication/WERM/releases/latest/download/werm-release.public -OutFile werm-release.public
wpm trust add werm-release.public
```

Each release carries a copy of this file.

The private half is the repository secret `WPM_RELEASE_PRIVATE_KEY`; it is
never committed or printed. A tagged build signs its package with it, and
`tools/Test-WermPackageSignature.ps1` checks the result against the public key
here. A Build and Test run started by hand signs too, to test the key without
publishing anything.
