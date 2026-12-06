# Logic Pro 11.2.2 trial: macOS compatibility repair

Personal recovery procedure for the official Apple Logic Pro 11.2.2 trial
after a macOS upgrade causes a launch failure:

```text
Namespace DYLD, Code 4, Symbol missing
Symbol not found: _BNNSGraphGetSize
Referenced from: MAMachineLearning.framework
Expected in: Accelerate.framework
```

The update changed the BNNS Graph interface in Accelerate. This procedure
creates a separate app copy, patches its old startup dependency, and compiles
a community compatibility adapter locally to translate older BNNS calls.

It preserves the trial expiration and licensing. It does not overwrite the
original app, modify system frameworks, disable SIP, or extend the trial.
Apple's app, projects, downloaded archives and compiled libraries are excluded
from this repository.

## Verified configuration and limits

On 2026-12-06, the prepared copy launched on Apple Silicon with macOS 27.2.1
(26B131), Logic Pro 11.2.2 build 6387. The normal trial dialog appeared, an
existing project opened, and the transport showed playback active. The user
confirmed that it worked. Audio output quality, recording, export, Stem Splitter,
Mastering Assistant, ChromaGlow and other ML features were not independently
validated. This is a community workaround, not an Apple-supported configuration.

This is an exact-version procedure, not a universal fix for future updates.
Stop if any hash or patch-site validation fails. Do not replace the expected
hash merely to get past an error.

## Reproduce

Requirements: your own official Logic Pro 11.2.2 build 6387 at
`/Applications/Logic Pro.app`, Apple Silicon, Python 3, Apple's command-line
developer tools with a macOS SDK, and roughly 2 GB for a separate app copy.
Keep a backup of your projects. Review both Python scripts before running them.

1. Download only the exact reviewed adapter source:

   ```sh
   python3 fetch_adapter.py
   ```

   This downloads an archive over HTTPS, checks the pinned archive and source
   SHA-256 hashes, and writes only `BNNSCompat.c`. It does not execute the
   downloaded installer, compile anything or change Logic. Inspect the C source.

2. Check your original app, the source hash, all patch sites and runtime symbols:

   ```sh
   python3 prepare_copy.py --check
   ```

3. Compile the adapter and prepare a new app copy:

   ```sh
   python3 prepare_copy.py
   ```

   The script compiles using the locally selected Apple Clang and SDK, copies
   Logic, patches only the copied MAMachineLearning framework, adds the adapter,
   and ad-hoc signs/verifies those components. It refuses an existing destination.
   It never launches the result. If preparation fails, do not use the incomplete
   destination; keep the original app and review the failure first.

4. In Finder, open `Logic Pro 11 Compatibility.app` from this folder. Test a
   new project or a duplicate project before working on important originals.
   Keep using this copy; the unmodified app retains the original incompatibility.

Do not run Python with `-O`; this procedure uses assertions for validation and
explicitly rejects optimized Python. No `sudo` or security-setting changes are
part of this procedure. Existing app permissions and user preferences are shared
because the app bundle identifier remains unchanged.

## Maintenance and rollback

- Keep the scripts, manifest and your own original installer/app backup.
- Before macOS upgrades, check compatibility and back up projects.
- A new macOS build can pass the symbol checks and still behave differently;
  runtime checks are necessary after each relevant update.
- The trial expires normally. This procedure does not reset it.
- To abandon the workaround, quit the repaired app and move its copy to Trash.
  The original `/Applications/Logic Pro.app` was not patched.
- Adapter diagnostics, when ML functions run, are written to
  `/tmp/LogicBNNSCompat-v4.log`. No log file was observed during the initial launch.

## Provenance and security review

The archive downloaded during the repair did **not** match the checksum in the
starPaw wrapper's manifest. That wrapper's installer was not executed, and its
checksum was not silently overridden. The complete extracted C source was read,
then compiled locally using a small separate Python preparation script. This
repository pins the exact archive and C-source hashes reviewed in that session.
Pinning detects later changes; it does not establish publisher authenticity.

The reviewed adapter source contained no networking, subprocess execution,
credential access, persistence setup or trial/license manipulation. It loads
Apple's Accelerate library and appends local diagnostics. This limited review
is not a complete security audit or guarantee of correctness. Its fixed graph
limits, inferred buffer capacities and shared graph state deserve further
testing for stability, real-time behavior and concurrency.

See [ATTRIBUTION.md](ATTRIBUTION.md) for upstream sources and licensing.

## Keeping one installed app

After the successful repair, the working copy was moved to
`/Applications/Logic Pro.app`; the extra workspace app no longer exists. The
broken original was moved to Trash through Finder, and the trial installer
disk was ejected. The relocated app was launched again and reached the project
chooser with the same 38-day trial notice. Trash was not emptied.

The reproduction commands above expect an **unpatched original** at the source
path. They will intentionally reject the repaired app now installed there.
Restore your original backup to reproduce the repair; do not weaken the hash
checks. Keep any rollback copy until you no longer need it.

## Automatic startup reminder

[Logic Auto OK](auto-ok/README.md) is a separate, small Swift helper that
uses a separate Desktop launcher to dismiss only the normal active-trial reminder, then exits. Its source, build instructions,
permission requirements and removal steps are included. It does not extend or
reset the trial, and it is not another copy of Logic Pro.
