# Lucky Helper

Sets up the extra pieces [Lucky](https://github.com/SwanUnderIce/Lucky-Public) uses, so you don't have to.

**Prowlarr** finds new episodes for Lucky. Lucky's setup offers to install it for you, or run this in PowerShell:

```powershell
irm https://raw.githubusercontent.com/SwanUnderIce/Lucky-Helper/v1.0.0/install.ps1 | iex
```

What it does: downloads the official portable Prowlarr from [Prowlarr's own releases](https://github.com/Prowlarr/Prowlarr/releases), checks it against GitHub's published SHA-256 checksum, unpacks it to `%LOCALAPPDATA%\Lucky-Helper`, starts it and adds it to Windows start-up. No admin rights needed. If Prowlarr is already installed it does nothing. Lucky then connects to it by itself.

It adds no indexers: add yours in Prowlarr at <http://localhost:9696> → Indexers.

To remove it: `uninstall.ps1` (`-KeepData` keeps Prowlarr's settings).

Prowlarr is free software (GPL-3.0) by the Prowlarr team; this helper only downloads and starts the official build.
