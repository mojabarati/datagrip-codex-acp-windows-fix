# Root-cause analysis

## Summary

The visible DataGrip message suggested a corrupted ACP runtime, but the verified logs showed that the managed runtime itself was valid. The failure occurred later, during package installation and staging.

## Observed sequence

1. DataGrip selected the registry-based `npx` distribution for Codex.
2. DataGrip downloaded Node.js `24.13.0`.
3. `npx --version` returned `11.6.2`, and runtime validation passed.
4. DataGrip started:

   ```text
   npm.cmd install @agentclientprotocol/codex-acp@1.1.9
   ```

5. Approximately five minutes later, DataGrip attempted to clean the staging directory.
6. Windows reported that the directory was still in use by another process.
7. DataGrip returned:

   ```text
   Failed to resolve agent start configuration for 'Codex'.
   ```

8. A separate process inspection found a managed `node.exe` still running the npm install.
9. A controlled npm probe showed that npm's local prefix resolved to `%USERPROFILE%`, not the intended isolated staging directory.
10. The ACP launcher was consequently created under `%USERPROFILE%\node_modules\.bin`.

## Why npm selected the wrong location

npm local installation behavior is based on the closest parent containing `package.json` or `node_modules`. A home-level npm project can therefore cause a command launched from a descendant directory to use the home directory as the package root.

This behavior is valid npm behavior, but it conflicted with the DataGrip installer expectation that the package would appear inside the ACP staging directory.

## Why repeated cache clearing did not solve it

Clearing `.runtimes` addressed the managed Node/npm download, but the runtime had already passed validation. Repeated installation attempts reproduced the same path and process-lock behavior. The stale managed Node process also prevented DataGrip from deleting runtime or staging directories.

## Workaround strategy

The successful workaround:

1. closes DataGrip;
2. terminates only ACP-related managed processes;
3. preserves stale and existing installation directories;
4. creates an isolated package root;
5. invokes DataGrip's own managed npm with an explicit `--prefix`;
6. installs `@agentclientprotocol/codex-acp`;
7. verifies `codex-acp.cmd`;
8. verifies or explicitly installs the matching Windows x64 Codex binary;
9. runs both version checks;
10. promotes the verified directory to DataGrip's expected final path.

## What is proven vs inferred

### Proven by the incident logs

- The managed Node/npm runtime validated successfully.
- DataGrip attempted to install the expected Codex ACP package.
- Cleanup occurred after approximately five minutes.
- The staging directory was locked by another process.
- DataGrip failed to resolve the start configuration.
- npm selected `%USERPROFILE%` as the local prefix in the controlled probe.
- `codex-acp` worked when installed under that unintended prefix.
- The explicit-prefix native installation worked in DataGrip.

### Inference

The combined timeout, unintended npm prefix, and locked staging directory caused DataGrip to miss the package in its expected location. This is a high-confidence incident-specific conclusion, not a claim that every identical UI error has the same cause.
