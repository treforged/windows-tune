# Handoff: windows-tune

Newest first. Public repo - nothing machine-specific goes in this file.

Resume this desk on **Opus** (the manager default since 2026-09-02).
Earlier resume briefs said to start on Fable; they are out of date.

## 2026-12-10 19:00 - DESK CLOSING; windows-tune now runs as a subagent under the head Vera (Sam ruling, SAM-1995)

- DONE today: VERA-1997 (6ce5254), GUS-92 + SAM-2121 + VERA-1908 (UAC sitting 18:06), VERA-1907 + SAM-2122 (v1.4.0 released, tag e345219, install.ps1 pinned), GUS-76 closed, tools/release-cut.ps1 + tests/release-cut.ps1 (9 checks, 2 red mutants, never run live).
- OPEN, hand to head Vera: GUS-85 (deferred to 19:17). Slow leak, Toke +16 MB/h, cause unproven (not WpnUserService, not logon sessions, only 1875 Token handles). Take a reading at 19:17 and 20:17: `powershell -NoProfile -ExecutionPolicy Bypass -File claudecontext/tools/Gus-Pool-Tags.ps1` (grep Toke, SeTl); baseline 18:07 Toke 1818.5 MB, paged 6260, nonpaged 2142. Tell Sam at once if paged pool passes 8000 MB. No PC restart (Sam).
- Tre's BIOS line (ErP off, Resume By PCI-E on, then a real wake test) is with Sam. Optional: add tests/release-cut.ps1 to preflight.

## 2026-12-10 18:40 - v1.4.0 RELEASED (VERA-1907, SAM-2122 closed)

- Tre typed "1. yes" in this tab. Tag v1.4.0 -> e345219, release https://github.com/treforged/windows-tune/releases/tag/v1.4.0 with zip + .sig; asset digest equals e2c54a2eb5dfdf50fa0e5969e1b34efb120baa682c54a4c5ada56ecb4444ca35. install.ps1 repinned (main 0/0), live install verified the hash and printed "What's new in v1.4.0". Engine pin 6019f2f2895a (openjarvis 1d34e158). Worktree and branch removed.
- Tre 12-10: this desk should not have been opened as its own tab; windows-tune work belongs as a subagent under the head Vera tab (openjarvis-personal). Sent to Sam for the routing rule.
- OPEN: GUS-85 (readings 19:17, 20:17, slow leak 16 MB/h). Sam approved building tools/release-cut.ps1 (dry-run default, refuses without a typed-yes flag, digest check cannot be skipped, red mutant that skips it, never run live).

## 2026-12-10 18:25 - v1.4.0 STAGED LOCALLY, NOT PUBLISHED (VERA-1907 part 2; Sam: local build only)

- Local branch `release-1.4.0` (worktree Documents/Desktop-Stash/wt-release-1.4.0), one commit: VERSION v1.4.0, CHANGELOG v1.4.0 section (dated 2026-12-10, includes the 10.6 result), README `## Download` section above `## Install`. Not pushed, no tag, no release.
- Zip Documents/Desktop-Stash/windows-tune-v1.4.0.zip (git archive of that commit, one top folder, 65 files), SHA256 e2c54a2eb5dfdf50fa0e5969e1b34efb120baa682c54a4c5ada56ecb4444ca35, signature .zip.sig verified at signing. Tested: install.ps1 -FromZip with the right hash installs and prints "What's new in v1.4.0"; with a zero hash it refuses and unpacks nothing.
- AT RELEASE (needs Tre's typed yes in this tab): 1) in the main tree `git merge --ff-only release-1.4.0`; 2) `powershell tools\release-pin.ps1 -Mode Write` and commit the pin in openjarvis-personal; 3) preflight green; 4) push, tag v1.4.0 on the release commit, `gh release create v1.4.0` with the zip and .sig; 5) check the GitHub asset digest equals the SHA256 above (rebuild the zip if the commit changed); 6) repin install.ps1 ReleaseTag/ReleaseSha256 in one commit; 7) remove the worktree. The README Download link is live only after step 4.
- Preflight in the worktree fails only stage 33 (no sibling openjarvis-personal there); everything else passed.

## 2026-12-10 18:15 - GUS-85 read-only owner check: logon sessions and drivers

- Win32_LogonSession: 3 sessions only (2 interactive, 1 type 4), so no logon-session leak. Toke is the kernel's own token tag, so a driver list cannot name the owner; running third-party drivers seen: AMDRyzenMasterDriver V26 and V31, cpuz162, FeizVMO64, googledrivefs32452, NTIOLib (MSI Center), hidvirtualdriver, logi_*. None is proven. Toke growth now 16 MB/h (1804.9 at 17:17, 1818.5 at 18:07), under Sam's 20 MB/h line: logged as a SLOW LEAK, cause unproven. Readings 19:17 and 20:17 stay. BIOS (ErP off, Resume By PCI-E on) is one line for Tre via Sam.

## 2026-12-10 18:07 - UAC SITTING DONE (3 of 3): GUS-92, 10.6, owner trace

- GUS-92: NIC wake_armed False -> True. Undo: powercfg /devicedisablewake "Realtek Gaming 2.5GbE Family Controller". BIOS (ErP off, Resume By PCI-E on) and a real wake test are Tre's. Rows GUS-92, SAM-2121 closed.
- 10.6 (VERA-1908 closed): preview made 0 points (2 before, 2 after); real gate ok, reused restore point 270 (14.7 h old). Failure path proven on fixture only, not live.
- GUS-85 trace: elevated, only 1875 Token handles in all processes (top svchost 1924: 444), so handles cannot explain Toke 1818.5 MB; owner is kernel or driver, UNPROVEN. 18:07: paged 6260, nonpaged 2142, SeTl 101.1 MB (827962 live). Toke +13.6 MB in 50 min (16 MB/h). Readings 19:17 and 20:17 still scheduled. Log: claudecontext/tools/Vera-UAC-Sitting-1210.log.
- NEXT: VERA-1907 part 2: v1.4.0 (fill the changelog with the 10.6 result, apply README Download section, run tools/release-pin.ps1 -Mode Write, zip + SHA256 + signature), then Tre's typed yes in this tab before the public release.

## 2026-12-10 17:17 - GUS-85 +1 h: Toke still grows, cause UNPROVEN

- 17:17: Toke 1804.9 MB (1761.3 at 16:13 pre-restart, 1764.2 at 16:20), so +43.6 MB in 64 min, about 41 MB/h, faster than the 24 MB/h 3-day average. Paged 6186 MB, nonpaged 2208 MB, SeTl 100.3 MB (821761 live, 97.9 MB / 801637 at 16:08), handles 273936, WpnUserService 513 handles (new pid 19944, so it leaks only slowly or not at all). GUS-85 stays open. Next: elevated per-process token trace in the UAC sitting; poolmon by tag caller is not available without a kernel debugger.

## 2026-12-10 16:21 - GUS-85: WpnUserService restart did NOT free Toke

- Restarted WpnUserService_92415 at 16:13 (Sam ruling, no game). Before: Toke 1761.3 MB, paged 5917, handles 284018, WpnUser 13055 handles. +7 min: Toke 1764.2 MB, paged 5931, handles 274274 (-9.7k), WpnUser 488 handles. Handles fell, Toke did not, so WpnUserService is NOT the owner of the Toke memory. Cause still unproven. +1 h reading due 17:17. Next: elevated per-process token trace (UAC sitting) or check Toke growth rate over the next hour.

## 2026-12-10 16:10 - GUS-85 LEAK REPRODUCED (read 16:08, 73 h after the 12-07 15:08 boot)

- Paged pool 6037 MB, nonpaged 2071 MB, free 6341 MB. Tag Toke 1760.7 MB (81 MB 2.3 h after boot on 12-07; 20 MB on 11-25). Also nonpaged SeTl 97.9 MB with 801637 live objects. Top handle holders are ordinary (svchost 11724: 13047, explorer 10835), so no single process explains it. WpnUserService 11724 shows 13047 handles. Owner trace needs elevation (handle64 -a Token counts per process): add it to the same UAC sitting as 10.6 and GUS-92. Next: find which process owns the Toke/SeTl objects (kernel-side; try poolmon per-process via a handle diff, or a logoff-session count with `qwinsta`), and tell Sam. HELD: 10.6 and GUS-92 UAC until Sam sends "Tre at PC".

## 2026-12-10 16:10 - VERA-1997 DONE (6ce5254, pushed); v1.4.0 drafts ready

- Readback for net:dns and net:privacy reads the real state (stub reader WTCLI_STUB_DIR for fixtures only). Gates: wtcli 142, restore-point 84, preflight green; pin dab08c79fd1a (openjarvis c510b1d7). Mutants red, restored.
- SAM RULING 12-10 (SAM-2122): cut v1.4.0 only after run 10.6 passes; public release needs Tre's typed yes in this tab. Drafts (not in repo): Documents/Desktop-Stash/windows-tune-v1.4.0-draft/ (README Download section, changelog).
- NEXT: run 10.6 and GUS-92 UAC (Vera-WoL-Enable.ps1) in ONE sitting when Tre is at the PC with no game. Then fill the changelog, apply README, run tools/release-pin.ps1 -Mode Write, build zip+SHA256+signature, ask Tre for the typed yes.

## 2026-12-10 - VERA-1980 DONE: engine pin release step and gate

- `tools/release-pin.ps1 -Mode Write` regenerates the pin via openjarvis-personal `scripts/pin_engine.py` and prints pin before/after plus changed files for the release commit body. Preflight stage 33 runs `-Mode Check`: stale pin exit 1, missing openjarvis-personal exit 2, both fail. Pushed aaa81e9. Pin 655c0c1a5511 (25 files). Mutant red, restored. No release cut.
- NEXT: VERA-1921 (TRIED: Tweak='dns'/'privacy' at wtcli.ps1 lines 453/462 works but fails 2 fixture checks 'fixture apply changed the fixture' and 'undo readback says no undo file' in tests/wtcli.ps1, because the fixture never changes the real DoH or privacy state; the gate needs a stub reader before the one-token change can land; reverted. net:dns and net:privacy readback ignores real DoH/privacy state; feed Get-DohState/Get-PrivacyReading into Get-Readback, wtcli.ps1 around line 416). Then the real elevated run (10.6, VERA-1917 D) when Tre is at the PC.

- GUS-92 UAC READY (12-10): `claudecontext/tools/Vera-WoL-Enable.ps1` (no args, private tool, not in this repo). Unelevated it refuses with RESULT 0 of 1 (tested). Elevated it enables wake for the Realtek NIC, reads wake_armed back, prints the undo. Run it with Start-Process -Verb RunAs when Sam says Tre is at the PC and no game runs. Then BIOS (Tre's hands) and a real wake test.
- VERA-1907 status read 12-10: part 1 is BUILT (tests/repo-sync.ps1, commits 58ba74c, 3bf8358). Part 2 (README download button, versioned release asset with SHA256, preview first, restore point) is open: README already has install.ps1 pinned-release text, no download button yet. Release is outward-facing, so Sam rules before publishing. VERA-1908 needs the real elevated run 10.6. VERA-1909 CLOSED 12-10 (one source via wtcli, checks exist). GUS-92 blocked on Sam (SAM-2121).
- VERA-1907 part 2 BLOCKED on a release decision (asked Sam, 12-10): v1.3.0 (install.ps1 pin) predates the restore point gate, so a README download button would ship the older flow. Needs v1.4.0 after the real elevated run 10.6. Draft README Download section + notes locally meanwhile; publish nothing.
- ROWS MINE (peer Vera-27272 handed them over 12-10): GUS-85 (pool leak, deferred), GUS-92 (WoL, needs elevation), VERA-1907/1908/1909 (1908 slices 10.1-10.5 shipped in 1941af6; 10.6 real elevated run open; 1909 partly shipped via 3e6405d). GUS-91 closed. VERA-1921 stays with openjarvis-personal Vera.

## 2026-12-07 17:45 - DESK MOVES TO VERA (Tre ruling via Sam). Gus closed. Resume here FIRST

No code changed in this session. The tree is clean except this file. State of the four live rows:

- **GUS-91 (network rows in `wtcli.ps1 tune list`) - DRAFTED, NOT APPLIED, NOT GATED.** Design: add `-Area` to New-TweakRow (`area` field; existing four rows 'tune'). Add three rows with group 'network', area 'net': `profile` (the same reading as the nic row, undo `scripts/01-network-tune-revert.ps1`), `dns` (AutoUpgrade of 1.1.1.1 and 1.0.0.1 from Get-DnsClientDohServerAddress; both true = on, both false = off, mixed = partial, unreadable = null/unknown; undo `privacy/dns-encrypt-revert.ps1`; needs admin), `privacy` (HKCU `Control Panel\International\User Profile` HttpAcceptLanguageOptOut; 1 = on, 0 or absent = off, key unreadable = null/unknown; undo `privacy/privacy-tune-revert.ps1`; no admin). The ids match `net apply|undo profile|dns|privacy`. A local-model draft of the pure functions Get-DohState, Get-DnsTweakRow, Get-PrivacyTweakRow (qwen, read and looks correct, never run) is in the session note `claudecontext/sessions/2026-12-07_windows-tune-gus-closeout.md`. Still to do: wire them into Get-TuneList with try/catch readers, update `tests/wtcli.ps1` (the id-list check on line 15 and the group check on line 19 will go red on purpose), add fixture checks on the pure functions, run two mutants (a null flag read as off; area missing), then tell Vera's Escanor card (VERA-1198 slice 5b).
- **GUS-92 (Wake-on-LAN) - READ DONE, NO CHANGE MADE.** The NIC driver already has Wake on Magic Packet and Shutdown Wake-On-Lan enabled. The NIC is NOT in `powercfg /devicequery wake_armed` (it is in wake_programmable), so "allow this device to wake the computer" is off. Fix, elevated, reversible: `powercfg /deviceenablewake "<NIC name>"`; undo `powercfg /devicedisablewake "<NIC name>"`. Fast startup needs no change: `powercfg /a` reports it unavailable because hibernation is off, so HiberbootEnabled=1 has no effect. Wake on pattern match is also enabled; set it off with `-NoRestart` if the PC starts waking from sleep by itself. BIOS is Tre's hands (MSI B650M): ErP must be Disabled and "Resume By PCI-E Device" Enabled, under Settings, Advanced, Wake Up Event Setup. UNVERIFIED: the BIOS state, and a real wake from shutdown (the test ends every desk). Get-NetAdapterPowerManagement fails unelevated with error 31 on this driver; read the advanced properties instead.
- **GUS-85 (pool leak) - NO LEAK REPRODUCED SINCE 11-25.** The log shows restarts on 11-25, 11-29, 12-01 and 12-07, so no boot lasted long enough. Fastest growth seen: nonpaged 937 to 1691 MB in 36 h (11-29 to 12-01), then 2082 MB 12 h after the 12-01 boot. Today, 2.3 h after boot: nonpaged 1224, paged 1867, File 60 MB, Toke 81 MB, audiodg 413 handles, WpnUserService 506. The daily task TRE-Forged-GusPoolWatch works again (result 0) but its last run is 12-02 and it has no next run: its window ended 12-03. Decide: extend the task, or close the row as "not reproduced; restarts every 2 to 5 days hide it".
- **GUS-93 (crash-watch verdict line) - NOT STARTED.** The task TRE-Forged-GusCrashWatch is already gone from Task Scheduler, so only the template line in `claudecontext/tools/Gus-Crash-Watch.ps1` is left, or drop the row.
- Not re-triaged this wake (all still deferred or live as they were): SAM-793, GUS-87 (needs Tre: Surfshark renewal date), GUS-76, GUS-72, GUS-67, GUS-65, GUS-64, GUS-62, GUS-61. Most are old ledger imports; several look closable (GUS-67 is now charter law; GUS-76 Ollama runs headless).

## 2026-11-25 17:40 - GUS-90 DONE: denied field on every advisor inventory row

- `wtcli advisor inventory` rows (processes, services, startup, drivers) now carry `denied` (bool) and `denied_reason` (string or null), from the same Test-AdvisorDenied the trims use. A startup row is also checked by the exe in its command. Drivers are always denied.
- Top-level `deny_list` (bool). If 09 cannot load, inventory still answers with deny_list false and every row denied (fails closed). Vera has the field names (VERA-1201).
- Gate tests/wtcli.ps1: 77 checks (14 new: fixture rows Bitwarden, ollama, claude, vgc, WindowsTerminal true; notepad, Spooler false; a copy without 09). Mutants red: deny check skipped (6 fails), missing list read as ready (1 fail).
- Lesson again: a Python heredoc turned the backslash before 09 into a NUL. Build a backslash with chr(92) and scan for NUL before writing.

## 2026-11-25 17:00 - GUS-85 post-restart baseline; the daily pool watch was failing

- Baseline 16:30 (1.5 h after the 14:58 restart): nonpaged 1333 MB, paged 1577 MB, free 10.1 GB. File 78 MB (2145 before), Toke 20 MB (1171 before). audiodg 317 handles (15.8k before), WpnUserService 492 handles (20.7k before). Sam read File 24.4 MB at boot and 78.4 at 16:31: it rises with Vite and Docker and stays flat at idle (SAM-1721).
- The daily task TRE-Forged-GusPoolWatch has written NO block since the 11-22 run_hidden.vbs wrap (result 1). The cause is in Sam's wrapper: cmd /c strips the outer quotes of a multi-argument line. Proven, and filed as SAM-1725 with the one-line fix. GusCrashWatch fails the same way. Until Sam fixes it, take the GUS-85 reading by hand: `powershell -NoProfile -ExecutionPolicy Bypass -File claudecontext/tools/Gus-Pool-Tags.ps1`.
- GUS-85 stays deferred to 11-28. Compare per tag against this baseline. A rise in File and Toke that tracks Docker/Vite use points at those workloads (handles held by the kernel), not a driver.

## 2026-11-25 16:50 - GUS-88 DONE (all 3 slices) and GUS-89 DONE (resume here FIRST)

- Slice 3: `advisor disable-startup|enable-startup <entry>`, `service-manual|service-restore <svc>`, `stop <pid>` / `start <name>`. It acts only on the one named item. The deny list is 09 Test-GameModeProtected (loaded by AST) plus wildcard extras (*bitwarden*, *ollama*, claude, *vanguard*, terminals), refused with exit 4. If 09 cannot be loaded, it refuses everything (fails closed). `%LOCALAPPDATA%/windows-tune/advisor-undo.json` is written BEFORE each change and read back, or nothing changes. A service is stopped and set to Manual, never Disabled. Residue: a service that was Automatic (Delayed Start) comes back as plain Automatic.
- Gate `tests/wtcli.ps1`: 63 checks green on fixtures (temp LOCALAPPDATA, a planted HKCU Run entry, a dummy ping.exe, a copy without 09). Mutants went red: deny off for services (run unelevated only), and the undo record not written. NEVER run a mutant that turns off the startup or process deny while unelevated: it would act on the real Bitwarden entry and on Ollama.
- No live apply or trim was made on this PC (Sam condition 3: Tre at the PC, no game, undo printed first).
- Lesson: a Python heredoc turned `scripts\09` into a NUL byte. Write byte-level fixes as a .py file, and scan the output for NUL before the run.

## 2026-11-25 15:45 - GUS-88 slice 1a: `wtcli.ps1 tune list` shipped (resume here FIRST)

- `wtcli.ps1 tune list` is READ-ONLY JSON in Vera's contract (ok, engine, version, tweaks[] with id, group, name, current, recommended, state, undo_ready, needs_admin, why). It needs no admin and runs in about 5 s.
- Rows: power-min, core-unpark, nic (the 01 targets are lifted by AST, so they stay in one place), game-mode (group gaming). A value it cannot read is null with state unknown, never 0.
- Gate: `tests/wtcli.ps1`, 27 checks (real run, a planted revert file in a temp copy, a broken 01, an unknown command, the null rule). Mutants ([int] Current; undo_ready forced false) went red, 13 and 1 fails.
- Lesson: a missing scheduled task throws CimJobException, not CimException. qwen3-coder:30b timed out while another desk held qwen3:8b. Use the loaded model.
- Slice 1b DONE: `wtcli.ps1 advisor inventory` (top 60 processes by RAM, services, Run keys and Startup folders with their StartupApproved state, running drivers). About 14 s, no admin. The gate is 34 checks: a planted HKCU Run entry reads enabled, then disabled with approval byte 03, and it is removed in finally. A mutant went red.
- Slice 2 DONE: `tune apply|undo <power-min|core-unpark|nic|game-mode>` and `net apply|undo <profile|dns|privacy>` run the repo script or its revert in a child process and return {ok, changed, undo, readback, before, reason}. Unelevated admin actions change nothing and return needs_admin with exit 3. `-Out <file>` mirrors stdout for the UAC re-run. Gate 42 checks: a fixture round-trip (apply, then undo, then the change is gone), undo before apply refused, needs_admin. Mutants (admin gate off; undo runs apply) went red. No live apply was made (Sam condition 3).
- NEXT: slice 3 (advisor disable-startup, service-manual, stop, with advisor-undo.json written BEFORE and read back AFTER, and the 09 denylist refused).
- SAM RULING for slice 3 (11-25): (1) act only on the exact items the user picked, never auto-pick. (2) A hard deny list that the code refuses and the gate proves red: anti-cheat (Vanguard/vgc), security (Defender, Bitwarden), system-critical processes, and any live desk session or Ollama. (3) Prefer stopping a service over disabling it, and write advisor-undo.json BEFORE the change. (4) The gate runs on a fixture only.
- SAM RULING for slice 2 (11-25): (1) follow the VERA-1198 spec: UAC per action or per batch, and NO resident elevated helper. (2) The gates prove apply then undo round-trip on a fixture or a dry run, never on Tre's live settings. (3) A live apply on this PC waits until Tre is at the PC and no game runs, and the undo is printed first.
- Post-reboot: GUS-45 and GUS-54 are done (Ollama headless, 0 windhawk modules). Ollama did NOT autostart after the reboot; tell Sam. GUS-12 Sandbox UAC got no answer; raise it again when Tre is at the PC.

## 2026-11-25 - GUS-88 PAUSED for the PC restart (resume here FIRST)

- GUS-88 (DEC-739, Escanor System tab engine) is claimed [~]. Sam paused it for Tre's PC restart before any code was written. Nothing is uncommitted.
- Spec: forged-glass `docs/SPEC-escanor-system-tab.md` on origin/main (section 3 is the action table: each row has an engine call and its undo).
- Plan, in 3 slices. Tell Sam (by name, with the commit id) at the start and end of each slice.
  1. New `wtcli.ps1` at the repo root, JSON only. READ-ONLY `tune list` (power-min, core-unpark, nic, game-mode watcher: current value, recommended value, whether a revert file exists) and `advisor inventory` (processes with RAM, handles, path and company; services with start type; Run keys and Startup folders with StartupApproved state; drivers). Test it with planted state. Make a mutant go red.
  2. `tune apply|undo <id>` and `net apply|undo profile|dns|privacy`. Each returns `{ok, changed, undo, readback, reason}`. Mapping: the DEC-438 merge brought only `privacy/` into this repo, so profile = `scripts/01`, dns = `privacy/dns-encrypt.ps1`, privacy = `privacy/privacy-tune.ps1`. 04 and 06 are NOT offered (they have no undo).
  3. Advisor trims: disable-startup, service-manual and stop. Write the prior state to `%LOCALAPPDATA%/windows-tune/advisor-undo.json` BEFORE the change and read it back AFTER. Refuse protected names (reuse the 09 denylist).
- The CLI never elevates itself. An admin action returns `needs_admin`. Escanor re-runs it elevated with `-Out <file>`, because stdout does not survive UAC.
- Local LLMs draft every code edit, in slices under 30 lines (see the PS 5.1 lessons below: no C# 6, single-quoted here-strings).
- After the restart, also run the GUS-12/54 checks (Windhawk Exclude on ollama.exe, the Sandbox retry). The restart probably closes GUS-45.

## 2026-11-25 09:30 - Second wake: SAM-1276 done, SAM-1121 dropped, GUS-45 re-deferred

- SAM-1276 is done. The local scheduled scan (S4U) runs every day and passed today, so the Cloudflare WAF was never widened.
- SAM-1121 is dropped. 3 of 9 uninstall candidates are already gone. No drive is under pressure, and Tre made no pick. Reopen it only if he names games or a drive drops under 30 GB.
- GUS-45 (the restart) is deferred to 11-27. The PC has been up since 11-18. A restart ends every live desk, so it waits on Tre or a gaming pause from Sam.

## 2026-11-25 - Wake: GUS-12/54 re-deferred, GUS-84 done, GUS-85 leak read

- GUS-12 and GUS-54 still wait for the GUS-45 reboot. They are re-deferred to 11-27 08:00, or to the morning after the restart if it is earlier. There were 0 Ollama crash events from 11-20 05:00 to 11-25. The Windhawk Exclude goes live only after the reboot.
- GUS-84 (home VPN) is done. The note is in the private net-tune repo.
- GUS-85 (kernel pool leak): a read-only pool-tag reader (NtQuerySystemInformation 22, no admin) took a reading before the restart. The growth is in File objects and Tokens that kernel references hold, not handles. A daily read-only task logs one block per day until 12-03. Read the growth per tag on 11-28.
- Lesson: local qwen3:8b failed 3 times on a P/Invoke reader. The first draft did not compile on PS 5.1 (double-quoted here-string, C# 6 interpolation). The next 2 drafts kept a use after free. Sam ruled a hand fix.
- GUS-86: the PC Tailscale GUI exited on 11-24, and its backend shows NoState. A relaunch waits on Sam's ruling.

## 2026-11-23 - Reel "NetMerge" link merging (GUS-83): no gain on one router

- The reel shows NetMerge (rohit267/net-merge, MIT). It load-balances CONNECTIONS across separate internet links. The demo pairs Ethernet with a PHONE HOTSPOT, which is a second internet source.
- Measured here: Ethernet links at 1 Gbps to the router. The line gives about 540 Mbps on one stream and about 680 Mbps on six. So the internet line is the limit, not the PC link. Wi-Fi is off.
- Ethernet and Wi-Fi to the SAME router share one internet line, so merging them adds 0 Mbps. Only a second source (a hotspot) adds speed. Even then, one download does not get faster (per-connection balancing), it uses phone data, and it puts a VPN/TUN driver in front of all traffic, including games.
- Verdict: do not install. Nothing was built, because no reversible part gives a gain. Lesson: before any "combine links" tool, check whether the links reach different internet sources.

## 2026-11-23 - Window rescue (GUS-79), homelab audit (GUS-77/78)

- New `scripts/13-window-rescue.ps1`: it moves every titled top-level window whose normal position is on no live display onto the primary work area. Use `-DryRun` to preview and `-Watch` to poll every 3 s.
- Gate: `tests/window-rescue.ps1` puts a real window off-screen, runs the script and asserts the window moved (PASS at 40,40). A mutant without SetWindowPlacement went red (still at -3000,100).
- Finding: a DisplayPort monitor that is powered off leaves the topology, so the old position is the only cause. No display setting changed.
- Limit: the per-user (Limited) watcher cannot move windows of elevated apps (UIPI).
- cda59d3: menu row W and GUI row 21 run `-InstallWatcher`. `-RemoveWatcher` also kills the powershell child that Stop-ScheduledTask leaves alive. Fixed: GUI option C never ran, because 'C' was missing from -Choice's ValidateSet. Preflight now checks that every menu key binds.
- GUS-36 is closed: bufferbloat is mild (+15 ms average under load) and the router has no QoS. GUS-12 and GUS-54 are re-deferred to 11-25 and still need the GUS-45 reboot.
- GUS-77/78 are closed. The routed findings are ADA-1209 and SAM-1675. GUS-80 (router guest/IoT steps) is next.

## 2026-11-20 04:55 - Ollama crash mitigated (b708ddcd closed)

- The crash is qwen3-coder:30b only: "CUDA error: shared object initialization failed" during load, with VRAM free. A/B under a gpu_job lease: 2/5 loads failed before, 0/5 after `GGML_CUDA_NO_PINNED=1` in claudecontext/ollama-serve.cmd (4b3e0ba, live). Small sample, so a new llama-server Event 1000 reopens it. Undo: copy `ollama-serve.cmd.bak-nopinned-20261120` back, then run `restart_ollama.py --restart`.
- `restart_ollama.py --restart` refuses unless every model has been idle 5 min (173f6e7, gate test_restart_ollama.py).
- NOMAD starts on demand (Sam's ruling): a caller runs `wsl -d nomad --exec /bin/true` when health fails. There is no Startup persistence.
- Queue: only 4ec48798 and a835e3a9, deferred to 11-21 08:00. Both need the reboot, which waits on Tre.

## 2026-11-20 04:25 - Ollama crash evidence, headless log, NOMAD built

- b708ddcd (OPEN): 7 `llama-server.exe` crashes 11-19 18:58 to 11-20 03:34. Every one is Event 1000, 0xc0000409, at the SAME offset `ucrtbase+0xa527e` (an abort), and every runner died 20-30 s after it started, so each failed during model LOAD. No WHEA and no bugcheck since 11-19 noon. One nvlddmkm 153 at 19:00:57, between two crashes. Read: a deterministic CUDA init failure on a model swap (MAX_LOADED_MODELS=1, the old runner still unloading), not random RAM corruption, so EXPO is not implicated by this evidence. NOT proven: the next crash writes its CUDA line to the new log below. Read that first.
- 4856e746 (DONE): no live server log existed, because `restart_ollama.py` ran `serve` under `conhost --headless` with no redirect. claudecontext c777d6c + b0171dd (local, that repo has no remote): the task now runs `claudecontext/ollama-serve.cmd`, which appends to `%LOCALAPPDATA%\Ollama\serve-headless.log` (rotated at 50 MB). Restarted live at 04:15. Startup took ~35 s, so the wait is now 60 s. 22b2a604 was folded into b708ddcd.
- My error: at 04:14 I killed the server while an idle qwen2.5-coder:14b was still resident (90 s keep-alive). Check `/api/ps` is EMPTY and stop if not, in a separate step, before any kill.
- b0806e3d (DONE): Project NOMAD runs on a new WSL2 distro `nomad` (disk on G:\nomad\wsl), with its own Docker Engine. Compose `/opt/project-nomad/compose.yml`: admin, mysql, redis pinned by digest, admin on 127.0.0.1:8090 only. wsl.conf turns off drive automount and Windows interop. Proofs: localhost health 200, LAN IP refused, Docker Desktop shows no NOMAD container. Residual: the admin has no auth and holds its docker.sock. UNDO: `wsl --unregister nomad`, then delete G:\nomad.
- wsl.exe mangles `$(...)` and `$VAR` in `wsl -- bash -c '...'`. Pipe the script on stdin with `bash -s`.

## FIRST UP AFTER TRE'S REBOOT (2026-11-19 16:20)

1. a835e3a9: Windhawk engine Exclude now holds `ollama*.exe` (written 16:07:58, Tre's Yes). It goes live only when the service starts. Read the modules of the first ollama.exe: `Get-Process ollama* | % { $_.Modules.ModuleName -match 'windhawk' }`. Expect NONE. If the Ollama app autostarts with a window, tell Sam (he switches boot to the headless `restart_ollama.py`). Close a835e3a9 on NONE.
2. 4ec48798: retry the Windows Sandbox enable (the store is repaired, and the pending restart is now done).
3. Taskbar sanity shot with `claudecontext/tools/Gus-Taskbar-Shot.ps1`, to confirm the dock styling survived the reboot.
4. RAM: Tre DECIDED EXPO stays ON at 5600 (kit rated 6000; 4 sticks are steady at 5600 on his board). Do not propose EXPO off again. The crash watch keeps running. If a NEW bugcheck appears, the next step is a memory stress test (no BIOS change), then the NVIDIA driver.
Rule: NO Windhawk service restart while Ollama or another desk's long job runs, unless announced to Sam.

## 2026-11-19 15:10 - LESSON: a Windhawk service restart likely kills Ollama (ask a835e3a9)

- Ollama died at 12:25, 12:27 and 14:53, the exact times my scripts ran `Restart-Service windhawk -Force`. Measured: windhawk.dll and 6 all-process mods are injected into ollama.exe and "ollama app". The restart unloads them in every process. This is correlation plus a mechanism, not a reproduction (reproducing it would kill Ollama again).
- RULE for this desk: never restart the Windhawk service while Ollama (or another desk's long job) runs, without telling Sam first. Proposed fix: add `ollama*.exe` to the engine Exclude (one UAC, staged on Sam's yes).

## 2026-11-19 15:00 - v1.3.0 PUBLISHED, taskbar DONE

- Tre typed "yes v1.3.0" and "go taskbar". v1.3.0 is live (tag -> f042c9c). The asset digest, the local sha256 and a fresh download all equal 7252e7e6...ccd10. install.ps1 is pinned on origin/main (0/0, checked by contents).
- The taskbar is finished. ActiveFix ran 3 of 3 at 14:53. After the Windhawk reload (about 20 s; the first shot came mid-reload and looked wrong), the focused app shows only its running pill and no box. Asks f55b451e, 77a80a04 and 0709c3b4 are closed.
- Open: 740587af + b4ddc894 (restart + EXPO off, Tre's hands), then the Sandbox retry (4ec48798). The crash watch reports to Sam daily from 11-20.

## 2026-11-19 14:10 - v1.3.0 PREPARED, not published

- origin/main f042c9c: VERSION v1.3.0 with its CHANGELOG section. Zip + .sig in `Documents/Desktop-Stash/wt-v1.3.0-release/` (sha256 7252e7e6...ccd10, rebuilds byte-identical). Signature VERIFIED, a tampered copy is refused, and an install from the zip prints its notes. Publish steps: `RELEASE-STEPS.txt` in that folder. Waits on Tre's "yes v1.3.0".

## 2026-11-19 14:05 - BSOD lead + 7-day crash watch

- Measured with no restart: four DDR5 sticks at EXPO 5600 (rated 4800), NVIDIA driver from 2026-01-19, BIOS 1.D2 from 2024-11. Recommendation (Sam): EXPO OFF for a 7-day watch (ask b4ddc894, Tre's hands).
- Watcher: user task `TRE-Forged-GusCrashWatch` runs `claudecontext/tools/Gus-Crash-Watch.ps1` daily at 09:13, 11-20..11-26 (Ready, read back). It logs bugchecks, unexpected shutdowns, WHEA and RAM speed to `Documents/Desktop-Stash/crash-watch.log`. It files a Sam row on a NEW bugcheck, on an unreadable log, and a summary on 11-26. All paths were tested with a stub ask store. A failed alert logs `ALERT NOT FILED` and exits 1. LESSON: without `[CmdletBinding()]`, PowerShell -File silently ignores unknown flags, and one test run wrote to the real log and filed 2 false rows (dropped 6a9d8983 and cc2552b5).
- Taskbar: ActiveFix is staged. Its UAC went unanswered at 13:0x. Re-raise only when Tre says "go taskbar".

## 2026-11-19 12:30 - taskbar dock RAN; one gap left (ask f55b451e)

- Applied: 12-context-menu (Tre's profile), Gus-Taskbar-Dock 5 of 5 (12:25), and Gus-Taskbar-NoHighlight 3 of 3 (12:27). Measured: the background is clear, icons are 52, running dots show, Clipchamp is hidden, the admin item is listed, the two mods are off, and the VALORANT exclude is set.
- GAP: the FOCUSED app still shows a highlight box (`Documents/Desktop-Stash/taskbar-dock/after2-idle-zoom.png`). Collapsing `Border#BackgroundElement` changed nothing. Next: Explorer restart test (Sam/Tre go), or XAML-tree inspection. Do not raise UAC prompts by guesswork.
- Undo (elevated, in order): `Undo-nohighlight-20261119-122709.ps1`, then `Undo-windhawk-20261119-122528.ps1`, both in Desktop-Stash/taskbar-dock. Menu: `scripts/12-context-menu-revert.ps1`.
- STAGED 12:55 (not raised): `claudecontext/tools/Gus-Taskbar-ActiveFix.ps1`. Root cause, from the styler's own theme source: app buttons are `Grid#IconPanel@CommonStates > Border#BackgroundElement`, and the box is set per visual state (`Background@ActiveNormal`, etc.). My earlier `TaskListButtonPanel` selector only matches Start-type buttons. The fix adds 2 rules that set every state's Background to Transparent, plus BorderThickness=0. Test `Gus-Taskbar-ActiveFix.test.ps1` (HKCU copy): 3 green runs, mutation red, undo byte-exact, a second run refuses. A bug was found and fixed: a refused second run in the same second overwrote the snapshot, so the refusal now comes before the snapshot and the stamp has ms. (Dock and NoHighlight have the same stamp shape. Both are done, so this is harmless now.)
- SAM RULING 12:3x: no new UAC now. Tre's owed restart (740587af) reloads Explorer for free. AFTER the restart: run `Gus-Taskbar-Shot.ps1` and zoom. If the focused box is gone, close f55b451e. If it is not, raise the STAGED fix as one UAC. NOT YET DONE (the 5-hour cap hit at 94%): find the real element with the styler's XAML diagnostics or UWPSpy (no admin), then stage the fix with a snapshot, an undo and an HKCU red test, the same shape as `Gus-Taskbar-NoHighlight.ps1`. Do not raise it.
- Hover cannot be proven by a screenshot: the synthetic cursor does not trigger XAML hover. A real hover needs SendInput or Tre's eye.

## 2026-11-19 (later) - taskbar dock + Windhawk study + 12-context-menu

- WAITING on Sam's "Tre ready": `claudecontext/tools/Gus-Taskbar-Dock.ps1` (private, one UAC). It makes the taskbar clear with no highlight behind icons (the running dot stays), sets icons to 52, adds an engine Exclude for VALORANT/Riot/vgc, narrows dot-hide and explorer-details to explorer, turns OFF the two context-menu mods if 12 is applied, then restarts the Windhawk service. Test: `Gus-Taskbar-Dock.test.ps1` against an HKCU copy, 5 of 5, undo byte-exact. Sequence on "Tre ready": check for a game, run `scripts/12-context-menu.ps1` (no admin), raise the UAC, then take idle and hovered shots with `Gus-Taskbar-Shot.ps1` and a menu reading.
- SHIPPED: `scripts/12-context-menu.ps1` (menu C). Proof: `tests/context-menu-live.ps1` (applies and undoes on the real profile, restores from its own snapshot on failure). The shell's menu reading flakes, so present = any of 5 readings and gone = all 5.
- Study (ask 11371213): `claudecontext/plans/windhawk-replacement-study.md`. Keep the engine. The mods are MIT, and only the engine is GPL-3.

## 2026-11-19 - patch notes in the installer (ask 218bcb9d), history rewrite done (c6b3081b)

- `CHANGELOG.md` ships in the zip. install.ps1 `Show-PatchNotes` prints the section for the installed VERSION, and says so out loud when the section is missing. RELEASE RULE: add `## vX.Y.Z - date` at the top BEFORE you tag. Preflight 7c fails without it. It ships from the NEXT release, because v1.2.0's zip is already published.
- Preflight: 307 ok, exit 0. Proven red twice and restored byte-exact: the Show-PatchNotes call removed, and the exact-version match loosened to a prefix match.
- Rewrite done: origin/main b9fd779, 0 Claude trailers, force-pushes off again (read back false). No Claude attribution on any commit from now on (Tre 11-19).

## FIRST UP (2026-11-19 01:42, latest)

- REWRITE HALF DONE (ask c6b3081b, Tre typed the yes). The tags carry the clean history. main is still OLD, because branch protection blocks force-push. When Tre turns on force-pushes for main: `git fetch <Desktop-Stash>/windows-tune-REWRITTEN-20261119.bundle` and push its main (3415deb6? no: use the bundle's main) with --force. Turn force-pushes off again and read the protection back. Then check by contents that origin/main has 0 trailers and the same trees. After that, reset the local main to origin/main. Do NOT roll the tags back without his word. The old history is in `windows-tune-pre-rewrite-20261119.bundle`.

- NEW 11-19 (Tre): (1) ask 218bcb9d - patch notes in the installer: CHANGELOG.md ships in the zip, install.ps1 prints the installed version's notes, and a preflight stage asserts them. (2) No more Claude co-author trailers or PR footers on any commit (machine-wide rule, ask d4568a9a with Sam). (3) The history rewrite that removes the existing trailers needs a force-push and waits on Tre's typed yes (ask c6b3081b).

- The batch ran at 01:24 with RESULT 4 of 5. The elevated install test passed with DONE failures=0 (14 PASS). The store went from Repairable to Healthy after RestoreHealth, and sfc came back Clean. The Sandbox enable still failed with "store corrupted" because a restart is pending.
- v1.2.0 is PUBLISHED (Tre typed the yes on 11-19). Tag -> d0c156f. The asset digest and a fresh download both equal 9c8c8a06...55db1. install.ps1 on main is pinned to v1.2.0. Still open: Tre restarts after 03:30, then retry the Sandbox enable (ask 4ec48798). Ask e5528f6e (game ping) waits on a game session.

## FIRST UP (2026-11-18)

- The private elevated batch now has 5 jobs: the install test, CheckHealth, RestoreHealth with a CheckHealth read-back, sfc /scannow, and the Sandbox enable. It never restarts the PC and it logs `RESTART NEEDED`. It skips if a game runs. It also fixes an old verdict bug: "not repairable" was read as Repairable.
- Tre games tonight, so a one-time elevated task runs the batch at 02:15 on 11-19. A user task at 03:20 reads the log and files an ask row for Sam. Next session: read that row and close ask f1ff34d3 with the findings. Cut v1.2.0 ONLY if job 1 says `DONE failures=0`. If a restart is needed, put it in Sam's list.

## FIRST UP next session (OVERDRIVE 11-06 to Mon 11-09 17:00 ET)

- 11-07: Sam parked this desk until 19:00. One UAC prompt now runs three jobs: this test, a read-only DISM CheckHealth, and the Sandbox enable for ask 4ec48798. The wrapper is the private `claudecontext/tools/Gus-Elevated-Batch.ps1` (no arguments). It was parse-checked and refused cleanly when run unelevated. Read its log and the line `RESULT: N of 3 done`. Ask e5528f6e (game ping) waits on Tre's next game and a router login.
- ONE thing: when Sam (tre-forged-f3 or its successor) says Tre is at the PC, relaunch the elevated test (command in the next section), read the result file, and cut v1.2.0 only on `DONE failures=0`. Cut = tag v1.2.0 at d0c156f (main is already pushed), `gh release create` with the zip + .sig from Documents/Desktop-Stash/wt-v1.2.0-release/, verify the asset digest equals the local sha256, re-pin install.ps1 (tag + hash) in one commit, push, verify by contents.
- Nothing else is open. Ask e37439fa waits on Tre. This session reads Opus 5.5.
- Checked 11-06 with no elevation: preflight 305 ok, exit 0. `git archive` of d0c156f rebuilt the same zip sha256 (9c8c8a06...55db1). `Test-ReleaseSignature` accepts the zip and refuses a one-bit tampered copy. The `.sig` is base64 text, so a check that reads it as raw bytes returns False on a good zip.
- Not exercised until the elevated test runs: a real `-SetMode`, a real scheduled task, a real Install end to end, a real `telemetry-tune` write.

## 2026-11-06 (later) - key created, elevated test PENDING a UAC press

- Tre typed the yes in this tab (3c8ac43e). Key made on this PC: fingerprint 46698faa...8383, private key DPAPI in ~/.windows-tune-signing, public key committed d0c156f (not pushed yet). Release zip built with `git archive` at d0c156f and signed: `Documents/Desktop-Stash/wt-v1.2.0-release/` (zip sha256 9c8c8a06...55db1).
- The elevated test launched but the UAC prompt was cancelled (nobody at the PC). NOT RUN. To resume: `Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','<repo>	ests\elevated-install-test.ps1','-Zip','<zip>','-Sig','<zip>.sig','-Out','<result.txt>'`, Tre presses Yes, read the result file. Cut v1.2.0 ONLY if it ends `DONE failures=0`. If the repo changes, rebuild and re-sign the zip first.

## 2026-11-06 - opt-in updates, privacy rows, Recommended view (ask 88adaf92). Built for Sam. NOT released.

- New: `scripts/10-auto-update.ps1` (menu U status, V choose Off / Check / Install; default Off, no task on a fresh install), `scripts/11-recommended.ps1` (menu S, read-only), `privacy/telemetry-tune.ps1` (menu T, Y). Privacy scripts are menu rows P, T, Y, L, B, D and click-install rows. Click-install window: 19 rows plus a Recommended... button (ticks rows only; Install selected still confirms). VERSION v1.2.0. install.ps1 still pins v1.1.0.
- Install mode: GitHub digest check, zip entry check, previous copy kept in `<install folder>.previous`, then `install.ps1 -FromZip -Sha256`. Skips while a game runs (checked again after the download). Refused outside Program Files. Revert: `10-update-revert.ps1` and `10-update-task-revert.ps1`, both listed by menu R.
- Signature (Sam's ruling 11-06): Install mode needs a detached RSA/SHA-256 `.sig` verified against `scripts/update-pubkey.xml` (shipped key, never the zip's own). Refuses on missing .sig, wrong key, tampered zip, no key (exit 5). `tools/new-signing-key.ps1` (DPAPI private key outside any repo, prints only public key + fingerprint) and `tools/sign-release.ps1`. NO KEY EXISTS YET and none was generated: Install stays unavailable until Tre runs the key script once and `scripts/update-pubkey.xml` is committed. First-install trust = the pin in install.ps1; no key rotation by update. Preflight 304 ok; proven red: VerifyData disabled, no-key branch removed, missing-sig accepted.
- `privacy-audit.ps1` now accepts 0 or 1 for the telemetry policy on Home and Pro: Microsoft says 0 is honoured only on Enterprise, Education and Server.
- Preflight: 273 ok, exit 0 (was 170). New stages 27 (updates), 28 (telemetry plan), 29 (Recommended and the window). Proven red five ways and restored byte-exactly: SkipGame branch removed, zip `..` check removed, mode default changed, foreign-policy refusal removed, unsafe row marked Safe.
- Exercised on this PC unelevated and in -DryRun only. NOT exercised: a real elevated `-SetMode`, a real scheduled task, a real Install end to end, a real `telemetry-tune` write. Needs an elevated run from a Program Files copy, which needs Tre's typed yes in this tab.
- Corvi Tech video = Khorvie Tech's guide (Tre 11-06). Tre says it no longer exists; public search finds only third-party tests of 'khorvie 2025 guide' and 'khorvie OS' tweak packs, not the guide. Nothing to compare, nothing imported. Our telemetry items stay doc-backed (Microsoft Learn).
- Release notes draft for v1.2.0: opt-in update choice (Off / Check / Install), privacy rows in menu and window, telemetry-tune, Recommended view. A new public release needs Tre's typed yes here; then `install.ps1` is re-pinned to the new tag and zip hash in one commit.

## 2026-10-26 - game mode, v1.1.0 (decision 70e0459f). Built for Sam.

- New `scripts/09-game-mode.ps1` + `09-game-mode.defaults.json`. Menu 8 (preview, read-only), 9 (`-Watch`), G (`-InstallWatcher`, opt-in scheduled task). Same three rows in the click-install window (now 10 rows). VERSION v1.1.0.
- Defaults only cap cloud-sync UPLOAD by QoS (ActiveStore, a reboot clears it). Stop entries (Docker, Ollama, a service, WSL) ship switched OFF.
- Hard denylist in `Test-GameModeProtected` (anti-cheat, Windows system, Defender, your own games). Not configurable.
- Preflight stage 26 (and 20/21 updated): 170 ok, exit 0. Proven red twice: `vgc` removed from the denylist (9 FAIL), revert's Start-Service step commented out (2 FAIL). Restored byte-exactly.
- Exercised on this PC in -DryRun only. Never run live here: no -Watch, no task. Not covered: a real elevated -Watch, a real QoS cap read-back, CloseMainWindow on real tray apps.
- Release NOT cut: install.ps1 still pins v1.0.0. Sam cuts v1.1.0.

## 2026-10-20 - taskbar restyle APPLIED after Tre's typed yes (ask 568c4847). Plan A only.

- Done: registry backups saved to `Documents/Desktop-Stash/taskbar-backup-2026-10-20/` (advanced.reg, search.reg). Installed TranslucentTB 2026.2.0.0 via winget msstore and launched it (pid seen, 0 TCP connections at check). Desktop screenshot shows a clear taskbar over the wallpaper.
- Undo: `winget uninstall TranslucentTB`. Settings undo: `reg import` the two .reg files (no registry setting was changed).
- Not done: Nexus dock, Windhawk (by decision). Default TranslucentTB settings only (clear on the desktop, normal when windows are open). Autostart is the app's own startup task.

## (earlier same day) taskbar plan

- Reel look: a see-through taskbar (TranslucentTB) plus a centred macOS-style dock with a bounce on hover (Nexus dock, third-party installer from the creator's own download pack, NOT reviewed, not proposed).
- Already true on this PC (read from registry): icons centred (TaskbarAl 1), Widgets off (TaskbarDa 0), Task View off, search box hidden (SearchboxTaskbarMode 0). TranslucentTB is not installed.
- Plan A (recommended, no mod loader): `winget install --id 9PF4KZ2VN4W9 -s msstore` (TranslucentTB, Microsoft Store, open source). Clear style, no admin. Undo: `winget uninstall TranslucentTB`. Needs a security read of the package first.
- Plan B (dock look): a third-party dock app, review first, taskbar auto-hide on. Not chosen yet.
- Backup before any change: `reg export "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" backup.reg` and the same for `...\Search`. Undo for settings: `reg import backup.reg`.
- No Windhawk (it blackened Office once). Apply only after Tre's typed yes in this tab.
- Security read of TranslucentTB (2026-10-20), from public sources only, source code not audited line by line:
  - Publisher Charles Milette (GitHub `sylveon`, 1793 of the commits, same author as the release). Store id 9PF4KZ2VN4W9, free, GPL-3.0, repo not archived, last push 2026-10-13, latest release 2026.2 (2026-08-31), about 20.6k stars.
  - Store install is signed by Microsoft Store. `winget` source is `msstore`, so no unpinned download and no script runs.
  - Privacy policy: no personal data collected or shared. It reads open window titles locally for its dynamic-state rules. No account, no telemetry claim beyond that.
  - Not checked: a line-by-line code audit and runtime network traffic. Verdict: acceptable for Plan A. After install, confirm no outbound connections from the process.
  - Waits for Sam's relayed typed yes from Tre. After the yes: install, screenshot the taskbar, send Sam the undo.

## 2026-10-16 - net-tune merged into windows-tune (ask ba8ce085)

- Sam approved: keep repo `treforged/windows-tune`, MIT. Pushed `4903e0f` to origin/main (0/0, verified by contents). Undo: tag `pre-merge-2026-10-16` is the old main (`b57284c`).
- Imported 4 portable scripts into `privacy/` (audit, privacy-tune, browser-privacy, dns-encrypt) as a clean tree, no net-tune history. Not imported: Surfshark, Defender exclusions, logs, storage, home-connection note, and net-tune.ps1 and perf-tune.ps1 (they duplicate 01 and 02).
- Scan: 0 secrets and 0 phone-shaped numbers in both histories. Preflight stage 22 is new, proven red, **114+1 ok, exit 0**.
- The private `treforged/net-tune` repo is untouched. Sam decides whether to archive it.
- Open: the privacy scripts are not in the menu or the click-install window yet (stage 20 expects 7 rows). Wire in only with Tre's go.

## 2026-10-15 - disk reclaim for Tre's C and G drives (ask 39918748), queue empty

- Nothing in this repo changed. The work was machine-level, outside the repo. Detail is in the private session note `claudecontext/sessions/2026-10-15_windows-tune-disk-reclaim.md`.
- Result: C went from 6.4 GB to about 75 GB free, G to about 225 GB free. Nothing was lost.
- ## resume queue: empty. Optional, unapproved, wait for Tre: move the voice and ComfyUI tool folders to G (75 GB), Steam games, a quarantine folder review.
- Lesson for any tuning script here: a size forecast from an earlier scan can be stale (one cleanup freed 1.3 GB, not the forecast 31 GB). Re-measure before you promise a number.
- Chrome tabs: this session opened none, so none to close.

## 2026-10-13 - session close: Sam asked for a handoff so the successor starts on Sonnet

- State: origin/main 0/0, tree clean. `ask list --owner Gus` returns 0 rows.
- Shipped this session (all on origin/main, verified by contents):
  - `scripts/07-update-check.ps1`: reports NEWER or UP TO DATE from the public API;
    `-Download` verifies the SHA256 and never installs. Preflight stage 19.
  - `windows-tune-gui.ps1`: 7 checkboxes, Install selected and Install all. Yes/No
    box before any changing option. Preflight stage 20.
  - `scripts/08-core-unpark.ps1` as menu option 7: CPMINCORES 100% on AC and DC,
    read back from the registry. Preflight stage 21 checks the README's revert list.
  - README revert claims corrected: only 01, 02 and 08 write a revert file.
- Live write, approved by Tre ("1. yes"): the unpark script ran elevated.
  AC 100, DC 100. Tre decided: battery stays at 100%, so there is no DC undo.
- Standing rule (Sam, ask 015c933b): do NOT press the click-install window or
  option 2 on Tre's PC without his typed yes in this tab. Not pressed.
- Bloatware removal is DROPPED (Tre: do not remove the 10 consumer apps).
- Promotion: windows-tune stays free and public (decision a2931026). Ruby owns the
  promotion posts (ask a48e30a7). Nothing is posted by this desk.
- Preflight: 110 ok, exit 0 at the last run.
- Next when Tre says yes: press the click-install Yes/No box and option 2 in a safe window.

## 2026-10-13 - unpark run LIVE on this PC, approved by Tre (follow-up 142fd29e)

- Tre said "1. yes". The script ran elevated through the UAC prompt. Registry read
  back after the run: AC 0x64 (was already 100), DC 0x64 (was not stored).
- The revert file `scripts/08-core-unpark-revert.ps1` restores AC only. The DC
  side had no stored value, so the revert cannot restore it exactly. Undo for DC
  was DECIDED by Tre: leave battery at 100%. No DC undo.
- The revert file is gitignored (`*-revert.ps1`), so it is not in the repo.
- Next: press the GUI's Yes/No box and option 2 ONLY after Tre's typed yes in this tab. Sam ruled this a live write (ask 015c933b).

## 2026-10-13 - core unpark is a published menu option (asks 19fca833, 38382c63); bloatware dropped (47fde663)

- Tre answered: his cores are already unparked, but the PUBLISHED version must do
  it for other people, on battery too. Built `scripts/08-core-unpark.ps1` and menu
  option 7 (and the GUI row). It sets CPMINCORES (100%) on the ACTIVE plan for AC
  and DC, reads the values back FROM THE REGISTRY (the setting is hidden from
  powercfg's listing), and writes `08-core-unpark-revert.ps1` only when something
  would change. A side with no stored value is named as unrestorable in the revert.
- Bloatware removal is DROPPED: Tre said do not remove the 10 consumer apps.
- README corrected (a61066c3): only 01, 02 and 08 write a revert file. 03 changes
  nothing; 04 is irreversible; 05 and 06 write no revert file. Gate stage 21
  asserts the README's list against the scripts. Proven red by changing the
  README to name 03.
- Gate: preflight **110 ok, exit 0**. Stage 20 now expects 7 GUI rows.
- Measured on this PC (read-only probe, writes stripped): AC = 100%, DC = not stored.
  So the real run WOULD write DC on this PC, and it has NOT been run here. It needs
  an elevated run that Tre approves on his own machine.
- Unelevated run refuses with the elevation message before touching anything.
- Not done: a live elevated write on a machine. Not claimed.

## 2026-10-13 - click-install window: per item and install all (ask a98fdc12)

- New `windows-tune-gui.ps1`: six checkboxes (the menu's options 1-6), `Install
  selected` and `Install all`. It runs `windows-tune.ps1 -Choice N` with fixed
  arguments and never builds a command from typed text. Read-only options pass
  `-NoElevate`, so they do not raise UAC.
- Before any changing option (3-6) runs, a Yes/No box lists what will change.
  No such option runs without that yes. A non-admin session refuses changing
  options and does not self-elevate.
- Drafted by the free tier (groq gpt-oss-120b; ollama returned nothing in this
  run). Reviewed and fixed by Gus: markdown fences stripped, `$args` renamed
  (it shadowed the automatic variable), a redirected pipe nobody read removed,
  `Point(x, $y + n)` precedence bug fixed, and button handlers wrapped in
  explicit EventHandler delegates.
- Gate: preflight stage 20 parses the GUI, CALLS `Get-OptionPlan`, and checks
  each option's label, `-Choice` and `-Yes` against the menu row for the same key.
  **106 ok, exit 0.** Proven red: removing `-Yes` from option 4 gives FAIL.
- Press test (scratch harness, not in the gate): checked option 1 and pressed
  Install selected. Result `Exit code: 0` after 4m57s, the real storage report.
  Limit: the Yes/No box is not pressed by any test, and option 2 was not pressed.
- Not done: unpark (waits on Tre's battery answer), bloatware removal (waits on
  Tre's list answer), and the menu's own self-elevation path for the GUI.

## 2026-10-13 - update check: finds and offers a newer release, never installs (ask a98fdc12)

- New `scripts/07-update-check.ps1` and a `VERSION` file (v1.0.0). The script asks
  the public GitHub API for the latest release (read-only, no token) and prints
  UP TO DATE, NEWER, or UNKNOWN. A failed read is UNKNOWN, never up to date.
- `-Download` fetches the zip only when a newer release exists, checks its SHA256
  against the digest GitHub publishes, and deletes it on mismatch. It installs
  nothing. Install stays a separate step: `install.ps1 -FromZip`.
- Trust limit: the digest comes from the same release as the zip. It proves the
  file is the one GitHub published, not that the maintainer account is trusted.
  The pinned hash in `install.ps1` on main is the only independent check.
- Gate: preflight stage 19 CALLS `Get-UpdateVerdict` with 8 fixtures (newer, same,
  no digest, no asset, bad tag, no response, off-host URL, no VERSION). **97 ok,
  exit 0.** Live run against the public API: `v1.0.0 is the latest release`, exit 0.
- Proven red in scratch copies: removing the digest guard gives FAIL; removing the
  off-host URL guard gives FAIL. The first mutant crashed the stage instead of
  failing it, so stage 19 now catches the throw and reports it.
- Not wired into the menu yet. Bloatware list is still a draft in the scratchpad
  and waits on Tre's answer on MSI Center and Minecraft.

## 2026-10-13 - private-repo plan written, blocked on Tre's shape pick (ask a4bad735)

- Plan is in `claudecontext/plans/windows-tune-private-plan.md`, with two shapes:
  1) private source repo plus a small public releases-only repo that keeps the
  install URLs working, 2) stay public. Nothing is changed. The repo is still
  PUBLIC (`gh repo view` reads PUBLIC; `origin/main` 0/0).
- Sam answered tracker d6004866: windows-tune is NOT confirmed as sellable
  (decision f54c3e7a). Sam filed the question to Tre as f5cc2208.
- Blocked on Tre: his answer to f5cc2208 picks the shape, and his yes is needed
  before any visibility flip. Nothing here moves until then.
- Working tree: the AUTO-SNAPSHOT block at the bottom of this file was removed
  by the handoff hook. It was machine-written and is not part of this record.

## 2026-10-07 - install.ps1 downloads a pinned release and checks its SHA256 (ask 8b067c9e), queue empty

- `install.ps1` used to download `archive/refs/heads/main.zip` with no check.
  It now downloads `releases/download/v1.0.0/windows-tune-v1.0.0.zip` and refuses
  to unpack it unless the SHA256 equals `$ReleaseSha256` in the script. A copy
  with no pin refuses before any network call. `-Sha256` checks a `-FromZip` too.
- Release v1.0.0 is published with the zip attached. The tag points at 3865692,
  so the installed copy of `install.ps1` carries an EMPTY pin. That is expected:
  people run the copy from `main`, which carries the pin (bf6fe9d).
- **Cutting the next release:** tag, then
  `git archive --format=zip --prefix=windows-tune-<tag>/ -o <zip> <tag>`, attach it
  with `gh release create`, and change `$ReleaseTag` and `$ReleaseSha256` in ONE commit.
- Gate: preflight 7a (wrong hash -> exit 1, nothing unpacked; proven red by
  neutering the compare) and 7b (tag and SHA pinned, no branch zip). 88 ok, exit 0.
  Live end-to-end from raw `main`: SHA256 verified, exit 0, 25 files installed.

## 2026-10-07 - secret-scan refuses Stripe and ElevenLabs keys (ask af5686f3), queue empty

- Ported the 3 rules from `~/.claude/bin/secret-scan` (Stripe secret/restricted,
  Stripe webhook, ElevenLabs) and committed `scripts/secret-scan.test.mjs` beside
  the scanner. Blob 08d33cc, identical to the canonical copy. Same port in net-tune.
- Red: the new tests against the old scanner failed 1 of 15. Green: 15 of 15.
  A staged runtime-built `sk_live_` probe was refused. Preflight exit 0.
- Commits: windows-tune 131cec5, net-tune 9783b91. Both pushed; origin 0/0.
- Run the tests with `node --test scripts/secret-scan.test.mjs`.

## 2026-09-24 - tracked pre-commit secret guard (ask f37c1187), queue empty again

- `.githooks/pre-commit` plus `scripts/secret-scan-staged.mjs` and
  `scripts/secret-scan.mjs`. The scanners are blob-identical to
  tre-forged-conductor 6097b08. The hook is blob-identical to forged-agents
  ed8f0fe (public WHY-HERE header). `core.hooksPath=.githooks` is set in this
  clone. The same install went into net-tune (1587adf, 523f167).
- Proven red: a runtime-built OpenRouter key was REFUSED at exit 1. Green: the
  hook passed with the probe unstaged and on both commits. Preflight passed
  (exit 0).
- Commits 8ad0be4 and 17dd6cf. 17dd6cf restores the exec bit: `git commit -- <paths>`
  commits the WORKING-TREE mode, which is 644 on Windows, and throws away an
  `update-index --chmod=+x`. Verified on origin as 100755 plus the blob.
- A fresh clone needs `git config core.hooksPath .githooks` before the guard runs.
  Undo: `git config --unset core.hooksPath`.

## 2026-09-15 - resumed, re-verified, still empty

Gus reopened this desk on Sam's dispatch and found nothing to do. Recorded so
the next session does not repeat the check.

- `ask list --owner Gus` returned **0 rows** against a store of 272, so the
  reader works and the queue is genuinely clear - not a broken lookup.
- `tests\preflight.ps1`: **83 ok, 0 FAIL, exit 0**, unelevated. The count is
  identical to the 83 recorded at the 2026-09-03 close. A suite that shrinks
  looks exactly like a suite that passes, so the COUNT is the check, not the
  "all green" line.
- Tree clean; `git rev-list --left-right --count origin/main...HEAD` = **0/0**.
- Items 1 to 6 below are unchanged: one dropped with a reason, five closed.
- Nothing was built, committed or pushed this session. An empty queue is an
  answer, not a reason to invent work.
- ⚠️ **THE COMMIT ABOVE IS LOCAL ONLY. `git push` FAILED, AND THE CAUSE IS
  MACHINE-WIDE, NOT THIS REPO.** `gh auth status` reads *"The token in default
  is invalid"* for account `treforged`, `credential.helper` is `manager`, and a
  non-interactive `git credential fill` returns nothing at all - so there is no
  stored credential to fall back on. **Every desk on this machine that tries to
  push tonight will hit this**, and a public repo hides it: `ls-remote` still
  works unauthenticated, so read checks look healthy. Only a PUSH fails.
  Fix is a login, which is Tre's hands: `gh auth login -h github.com`. Once that
  is done, `git push origin main` from this folder lands the commit; verify by
  CONTENTS (`git grep "resumed, re-verified" origin/main`) and by
  `git rev-list --left-right --count origin/main...HEAD` reading 0/0, never by
  the push output.
- The two things still open are not this desk's: the damaged component store
  (Tre has decided - do nothing now, in-place repair upgrade when he wants it),
  and whether `forged-agents` goes public (never decided; stays private).

## 2026-09-03 - measuring context: megabytes cannot do it (machine-level, for Sam)

Not a windows-tune change. Recorded here because this desk did the measurement
and a cold session would otherwise re-derive it.

- **Transcript file size is NOT a proxy for context.** Across the 14 largest
  transcripts on this machine, bytes per token runs 16.0 to 130.5 - an **8.2x
  spread**. A 7.96 MB session held 941,635 tokens while a 17.38 MB session held
  909,779. The bigger file held less context.
- **The real number is already recorded.** Every assistant line carries
  `message.usage`, and `input_tokens + cache_read_input_tokens +
  cache_creation_input_tokens` is the context that request carried.
- `claudecontext/context_size.py` reads it. Installed by Sam, sha verified, three
  modes live-tested: list, `--compactions`, and `--log` for a Stop hook.
- **No threshold exists yet, and none was invented.** Only **2** compaction
  events exist on this disk, both `trigger=manual`, at pre-token counts of
  **209,889** and **666,655**. Neither measures where AUTOMATIC compaction fires.
  The highest context seen with no compaction at all is **946,249 tokens on a 1M
  window**.
- **The sample is biased toward interactive desks.** A Remote Control session
  writes no transcript to this disk. Any future number must say so.
- `Forgenta Token Usage` now runs nightly at 23:30, so the earliest honest
  threshold is about **2026-09-10**. That is a wait for DATA, not for effort.

## 2026-09-03 - "applied" is not "changed": 01 and 02 now read their values back

Tre's standing requirement across every desk today: evidence must be a LIVE test,
not a green build or a log line. A tuning script that "applied" is not a tuning
script that CHANGED the machine - read the value back off the system, not out of
your own script.

`01` printed an `=== AFTER ===` block and `02` printed the new percentage. Both
were displays, not checks: every command in them can report no error and change
nothing, and a settings write that silently did not take looks exactly like one
that did. `05` already read its exclusions back - that was the 2026-09-01 fix -
so this brings 01 and 02 up to the same standard.

- `01` now has a `=== VERIFY (read back from the system, not from this script) ===`
  block: autotuninglevel, rss, rsc, NetworkThrottlingIndex, DNS and
  AllowComputerToTurnOffDevice are each read back and compared. Tier B is exempt
  ON PURPOSE - it is staged until the adapter bounces, so flagging it would be a
  false alarm.
- `02` compares `Get-MinState` against the floor it asked for and says which.

**The live test found a bug in the checker itself, which is the whole argument
for live tests.** The first version counted an UNREADABLE value as a change that
did not take. Running it against this machine reported
`AllowComputerToTurnOffDevice` as failed - when the truth was that
`Get-NetAdapterPowerManagement` needs elevation and the check was running without
it. That would send someone chasing a change that was fine. Unreadable and
not-applied are now counted and worded separately: "could not read either way,
and it will not guess."

Live evidence, read off this machine rather than out of the script:

    ok  autotuninglevel = normal
    ok  rss = enabled
    ok  rsc = enabled
    ok  NetworkThrottlingIndex = 4294967295
    ok  DNS = 1.1.1.1, 1.0.0.1
    UNREADABLE AllowComputerToTurnOffDevice   (unelevated harness only)
    -> notApplied=0 unreadable=1
    02: minimum processor state now 0%, which is what 02 sets.

Then read again ELEVATED, which is how `01` actually runs:

    elevated=True
    AllowComputerToTurnOffDevice = [Disabled]      <- 01's target

So all SIX Tier A values are confirmed against the live machine, and the single
UNREADABLE was an artefact of the harness rather than anything about the tune.
That is the distinction the checker now makes for the user too - it reported
"could not read either way" rather than "did not apply", which was the truthful
answer at the privilege level it had.

- `tests/preflight.ps1` stage 17 lifts `Confirm-Applied` and CALLS it with a
  match, a mismatch and a blank, asserting the blank lands in `unreadable` and
  NOT in `notApplied`; then checks statically that the verify block sits AFTER
  the changes it checks. Gate: **72 ok, exit 0**.

## 2026-09-03 - this PC's component store is damaged, and 04 now refuses to clean a damaged store

Tre approved enabling Windows Sandbox (queue 1's replacement - a genuinely clean
Windows to test against). Enabling it FAILED:

    Enable-WindowsOptionalFeature -Online -FeatureName Containers-DisposableClientVM
    -> The component store has been corrupted.

Read-only diagnosis, elevated, nothing repaired and nothing changed:

    DISM /Online /Cleanup-Image /CheckHealth  -> The component store is repairable.
    DISM /Online /Cleanup-Image /ScanHealth   -> The component store is repairable.

CBS.log names exactly one file:

    Unable to repair payload file 'SgrmEnclave.dll' for component
    amd64_security-octagon-enclave_..._10.0.26100.1150 from backups directory.
    A backup file may not exist or may be corrupt. Falling back to WU.
    Attempting to mark store corrupt with category 'CorruptPayloadFile'

So: repairable, one payload file, and the repair-from-backups path could not find
it. `DISM /Online /Cleanup-Image /RestoreHealth` was approved and **run, and it
worked**:

    The restore operation completed successfully.   exit 0
    02:30:50 -> 02:46:30, about 16 minutes, from Windows Update, no reboot.

Verified by RE-READING the state rather than by trusting that line - the same
rule that caught option 5 reporting success while reclaiming nothing:

    DISM /Online /Cleanup-Image /CheckHealth
    -> No component store corruption detected.     exit 0

**And it was still not fixed.** That reading was true at that instant and it was
not enough. Enabling Sandbox again one minute later failed with the SAME error,
and `CheckHealth` then went back to `The component store is repairable`. The
verification was honest and the conclusion drawn from it was premature: DISM's
verdict is a FLAG, and RestoreHealth clears the flag. Only a real servicing
transaction re-tests the thing itself, and it re-set the flag immediately.

**What RestoreHealth actually did - it MOVED the fault.** Before, the component
folder held `SgrmEnclave_secure.dll` and the error named `SgrmEnclave.dll`. After,
it holds `SgrmEnclave.dll` (546,824 bytes, written 02:44:49 during the repair) and
the error names `SgrmEnclave_secure.dll`. Same defect, other file:

    Regenerating payload files from delta files on component:
      amd64_security-octagon-enclave_..._10.0.26100.1150
    (F) Unexpected compression state. CompressedFileType for
      ...\SgrmEnclave_secure.dll is 0, ComponentFileFlags : LZMS: 3
    Attempting to mark store corrupt with category 'CorruptPayloadFile'
    STATUS_SXS_COMPONENT_STORE_CORRUPT in
      ComponentStore::CRawStoreLayout::RecursivelyRegenerateComponentPayload
    Failed to decompress OC Content. [0x80073712 ERROR_SXS_COMPONENT_STORE_CORRUPT]

So the component needs both files, each is stored UNCOMPRESSED where the manifest
says LZMS, and delta regeneration fails on whichever one is present. Restoring
one appears to displace the other. Running RestoreHealth again is retrying a
command that already failed in a way it cannot fix - the antipattern, not the fix.

No reboot is pending (`RebootPending`, `RebootRequired`, `RebootInProgress`,
`PackagesPending` all False). `Containers-DisposableClientVM` is still `Disabled`.
This is past a routine repair and is parked for a decision rather than improvised
at 03:00.

**Worth noting for the product:** 04's new health gate behaves exactly right on
this genuinely damaged machine - `CheckHealth` reads `repairable`, so option 5
would STOP and print the repair instructions instead of running a cleanup that
cannot help. The gate was written from this machine's failure and is now
confirmed against it.

**Did option 5 cause it? No, and the disk says so rather than the reasoning.**
The suspicion was fair: the damaged component is version `10.0.26100.1150` on an
image at `10.0.26200.9168` - a SUPERSEDED version, which is exactly what
`DISM /StartComponentCleanup` prunes, and exactly what option 5 ran on
2026-09-02. Three findings kill it:

- **The WinSxS `Backup` directory was last written 2026-09-01 00:10:55.** The
  cleanup ran 2026-09-02 00:20:29. Removing an entry from an NTFS directory
  updates that directory's mtime, so a prune that deleted a backup payload would
  have stamped it 09-02. It reads 09-01, a day earlier. That cleanup never
  modified the backups directory at all.
- **The cleanup ran for 30 seconds** (00:20:28 to 00:20:58) and reclaimed
  0.03 GB. A prune that removed almost nothing cannot have removed the last good
  copy of anything.
- **The first error is not a missing file.** It is
  `Unexpected compression state. CompressedFileType for ...SgrmEnclave.dll is 0,
  ComponentFileFlags : LZMS: 3` - a payload whose compression state does not
  match its manifest. A prune does not produce that shape; an interrupted or
  interfered-with servicing write does. The "unable to repair from backups" line
  that made this look like a deletion is the repair ATTEMPT failing, not the
  cause.

The corruption was first marked `2026-09-03 02:22:07` - during the
Enable-WindowsOptionalFeature attempt above. It was latent until something
finally looked.

**A second hypothesis, not oversold.** That backup directory's last write sits
about fifteen minutes before `surfshark-av-off-revert.ps1`'s capture stamp of
`2026-09-01T00:26:14` - the window in which net-tune was retiring Surfshark's
antivirus and handing protection back to Defender. `SgrmEnclave` is System Guard
Runtime Monitor, a SECURITY component. An antivirus transition across a servicing
operation is a more plausible disruptor of a security payload than a 30-second
prune the next day. Close timestamps are not causation and this is not a
conclusion; it is recorded so the next person has it.

**04 now asks about HEALTH before it cleans anything.** A cleanup cannot help a
damaged store and DISM will still print `The operation completed successfully`,
so a stranger with this exact problem currently gets a success message from
windows-tune and no idea their PC needs repair. `Get-StoreHealth` reads DISM's
`/CheckHealth` verdict, and on Repairable or Corrupt the script STOPS without
changing anything and prints the `RestoreHealth` command, what it needs, and the
fact that a damaged store also blocks adding Windows features and can make
updates fail in ways that look like something else. Unreadable output is
`Unknown` - never "healthy" - and only warns, so a non-English Windows is not
locked out of the option.

- `tests/preflight.ps1` stage 15: `Get-StoreHealth` is lifted by the Parser and
  **CALLED** with six synthetic DISM outputs, including the exact wording this
  machine produced today, and German text that must come back `Unknown`. Then 04
  is checked statically for the STOP sitting BETWEEN the verdict and the cleanup -
  a verdict nothing acts on is not a gate.
- Gate: **65 ok, exit 0**, unelevated.
- Pressed with REAL data: this machine's actual `/CheckHealth` output fed through
  04's own function returns `Repairable`, so 04 would stop here today.
- Proven red on purpose: weakening the parser so `repairable` reads as `Unknown`
  gives `a damaged store would be cleaned anyway`, exit 1; renaming the STOP so
  the order check cannot find it also exits 1.

**Operational note for whoever runs a long elevated job from a session here.**
`Start-Process -Verb RunAs -Wait` survives its caller: when the harness killed the
wrapper on a timeout, `Dism.exe`, `DismHost.exe`, `TrustedInstaller.exe` and
`TiWorker.exe` were all still running and the repair carried on. Check
`tasklist` before concluding a repair died, and NEVER start a second DISM to
"retry" - they contend for the same servicing lock and that is how a recoverable
store becomes a stuck one. Watch the transcript for its completion marker
instead.

**The sandbox harness's mapping rules ARE gated, even though the harness itself
cannot run yet.** The one way a disposable VM can reach back into this machine is
a writable host mapping, so `New-SandboxConfig` was pulled out into a function
purely so stage 16 can lift it and CALL it with planted folder names, then assert
the resulting XML: the repo mapped READ-ONLY, exactly ONE writable mapping and it
is the out folder, and networking off. Gate: **69 ok, exit 0**. Proven red three
ways - making the repo mapping writable, turning networking on, and adding a
third writable mapping of the user profile all fail the gate, the last one with
`2 writable host mapping(s) - every extra one is a way out of the sandbox onto
this machine`.

**`tests/sandbox-run.ps1` is written and cannot yet be proven END TO END.** It runs the
installer, the gate, the menu's read-only path and `05 -Diagnose` inside a
disposable clean Windows - repo mapped READ-ONLY, one writable folder for the
result, networking DISABLED so the install is proven from a local zip. `-RunTune`
additionally presses option 1 for real, which is the first place this repo's
elevated WRITE path could ever be run without touching somebody's actual PC. It
currently refuses with a clear message saying Sandbox is not installed and how to
enable it, which is the honest empty state and all that can be claimed until the
store is repaired and the machine rebooted.

## 2026-09-02 - dead paths after the folder move, and a gate so they cannot come back

Gus also owns **net-tune** from today (Sam, 2026-09-02) - same domain, same
audience, same "runs on other people's machines" risk. net-tune is NOT a git
repo, so its fixes live only on disk; this file is the record.

Mona's `claudecontext/sweep_dead_paths.py` found four hardcoded paths across the
two folders, all left behind when everything moved one level down into
`Desktop\TRE-Forged\`. All four are now derived at runtime; none was replaced
with a new absolute path, because that just breaks again on the next move.

- `net-tune/remove-excl.ps1` wrote its report to `Desktop\net-tune\` - now
  `Join-Path $root 'excl-after.txt'`.
- `net-tune/test-05.ps1` ran `Desktop\windows-tune\scripts\05-defender-handover.ps1`
  and wrote beside it - now the sibling folder of `$PSScriptRoot`, and it
  **throws naming the path it looked for** if that script is not there. It
  elevates and changes Defender settings, so a wrong target must fail loudly
  rather than quietly do nothing.
- `windows-tune/install.ps1:32` pointed at `C:\tools\windows-tune`. This one was
  **documentation, not code** - an `.EXAMPLE` line in the comment-based help -
  but it told a stranger to install into a folder that does not exist and needs
  admin to create. Now `$env:LOCALAPPDATA\windows-tune-test`.
- Known false positive, left alone: `net-tune/surfshark-uninstall.ps1:53` checks
  for `C:\Program Files\Surfshark`, whose ABSENCE is the desired state.

**The guard-before-the-call rule.** `Split-Path` and `Join-Path` THROW on an
empty string, so `$root = Split-Path -Parent $x` followed by `if (-not $root)`
is defensive-looking code that can never fire - the line above it already threw,
on the empty/missing case, which is the degrade path least likely to be
exercised and most likely to hit a stranger. Both net-tune scripts check
`$PSScriptRoot`, then `$MyInvocation.MyCommand.Path`, **before** calling
`Split-Path` on either, and throw a sentence a human can act on.

**`tests/preflight.ps1` stage 14** now fails the build on any absolute
machine-specific path (`X:\Users\...`, `X:\tools\...`) in a repo `.ps1`/`.cmd`.
`C:\Windows` and `C:\Program Files` are real fixed locations and are not flagged.
A scanner with nothing planted for it reports clean forever, so the stage ends by
handing its own detector a planted bad path and failing if it matches nothing.

- Gate: **57 ok, exit 0**, unelevated.
- Proven red on purpose: a dead `Desktop\windows-tune\planted.log` added to a
  scratch copy of `01-network-tune.ps1` gives
  `FAIL hardcoded absolute path in 01-network-tune.ps1:303`, exit 1.
- net-tune evidence (neither script can run end to end here - one strips Defender
  exclusions, the other elevates): `test-05.ps1` run against a stand-in `05` in a
  temp sibling layout reached it with `Repair=True AddDevExclusions=True` and
  wrote `test-05.out` beside itself; with the sibling removed it threw naming the
  path it wanted. `remove-excl.ps1` with the Defender cmdlets stubbed resolved its
  output to its own folder. Both throw the folder-resolution message when their
  body is run with no script file behind it.
- The sweep now reports **0 dead paths in either folder**.

**Correction to the migration note below:** "the repo hard-codes NO absolute
paths" was not true - `install.ps1`'s help example was one. Stage 14 is why that
claim is now checked by a gate instead of by a grep somebody remembers to run.

**And the gap that closed it, 2026-09-03: are the revert's values the RIGHT
values?** `net-tune/tests/revert-credibility.ps1` reads a third source - what the
TUNE itself sets - so a claim is no longer merely "different from the machine"
but positively credible: the tune set Y, the machine holds Y, so the revert
holding X is exactly right. 20 claims against 21 targets: 19 credible, 1 MISSING
(the Surfshark service that no longer exists), nothing else. A revert that would
restore the TUNED value undoes nothing and exits 1; drift and not-applied are
reported and exit 0, because only a human knows why a value moved. Targets are
read through the AST rather than by text, and a plant proves why - `net-tune.ps1`
contains the same netsh line twice, once as a command it runs and once inside a
string it writes into the revert file, and a grep cannot tell those apart. Six
plants, one per verdict branch. Detail in `net-tune/handoff.md`.

**Then the value check, and it found the same class from the other side.**
`net-tune/tests/revert-drift.ps1` reads the CURRENT value behind every claim each
revert makes - never applying one - and reports it. 20 claims: 19 verifiable and
all 19 differing from the machine, which is the healthy reading for a tune that
IS applied, and 1 UNVERIFIABLE. That one is real: `surfshark-av-off-revert.ps1`
promises to set the `Surfshark Antivirus` service back to Automatic and that
service no longer exists, because a sibling script uninstalled the app. A revert
that cannot do the first thing it promises is the only outcome the script fails
on; drift alone exits 0, because only a human knows whether a value moved
because the tune did it or because the capture was wrong. All three outcomes
proven by plants. Detail in `net-tune/handoff.md`.

**And the serious one, later the same session: a net-tune revert file would have
left this machine with NO antivirus.** `surfshark-av-off-revert.ps1` started the
Surfshark service and then disabled Defender on the next line, unconditionally -
and Surfshark has since been uninstalled, so that start could only fail. Fixed in
the file AND in the generator that rewrites it, and gate stage 6 now refuses any
revert that stands real-time protection down outside an `if`, that invokes
anything but known-safe restore commands, or that restores nothing at all. 50 ok,
exit 0; proven red against the real pre-fix file. No revert is ever executed by
the gate. Detail in `net-tune/handoff.md`, which remains the only record - that
folder has no git remote and no history.

**Follow-on the same session: net-tune got its own gate.** Eight of its ELEVATED
scripts had the guard-that-can-never-fire - `Split-Path -Parent
$MyInvocation.MyCommand.Path` with the emptiness check after it - and every one
of them derived its LOG and its REVERT path from that call. All eight now try
`$PSScriptRoot` first. New `net-tune/tests/preflight.ps1`: parse, no hardcoded
path (planted positive), guard shape, each guard LIFTED OUT and RUN with no
script file behind it (never the elevated body), and no orphaned revert file.
38 ok, exit 0. Proven red three ways. Its planted-path check caught a bug in its
own detector regex on the first run, which had been reporting clean while
matching nothing. net-tune is not a git repo, so `net-tune/handoff.md` - also new
- is the only record.

## 2026-09-02 - queue 1 dropped; the second-machine class tested WITHOUT one

Tre: *"remove that from to do list. im not going back to that pc any time soon.
just find a way to test on my pc if anything."* Queue 1 is closed as won't-do,
not done. What replaced it found a real user-facing bug the same hour.

**What a second machine would actually have caught, and now does not need to.**
Every parser in this repo reads the ENGLISH labels of `netsh`, `powercfg` and
`DISM` output - all of which Windows localizes. That is the largest
machine-to-machine difference this code has, and it is testable synthetically:

- `01`'s `Get-TcpGlobal` on German netsh text did not return empty, it THREW
  `[System.Object[]] does not contain a method named 'Trim'`.
- `02`'s `Get-MinState` fell through to `[Convert]::ToInt32('')` and threw
  `Index was out of range`.

Both aborted BEFORE changing anything, so they were fail-safe - but a stranger
on a German or Spanish Windows got a .NET error naming nothing they could act
on. Both now throw a message that says the scripts need an English-language
Windows and that nothing was changed.

- `tests/preflight.ps1` stage 13: `Get-TcpGlobal` is lifted and **CALLED** with
  synthetic German netsh output and must throw naming the cause; `Get-MinState`
  is checked **statically** for the same guard ahead of its `ToInt32`, because it
  shells out to powercfg and calling it here would only re-test this English
  machine. That limit is stated in the stage rather than papered over.
- Gate: **55 ok, exit 0**, unelevated.
- Proven red on purpose: weakening 01's message to not name the cause gives
  `Get-TcpGlobal threw on localized netsh but the message names no cause`,
  exit 1. And `Get-MinState` still returns 0% on this machine, so the English
  path is intact.

**How to test 'another machine' from this one, in order of fidelity:**
1. **Windows Sandbox** - a disposable clean Windows, built into Win 11 Pro.
   This box supports it (`HypervisorPresent=True`, virtualization on) but the
   feature is NOT installed; enabling it needs elevation and a reboot. Highest
   fidelity available without hardware: a stranger's default Windows.
2. **Synthetic parser tests** (stages 10, 12, 13) - lift a pure function out
   with the Parser and call it with the states another machine would produce.
   Free, instant, and it is what found the locale bug.
3. A non-admin account, and PowerShell 7 alongside 5.1.

## 2026-09-02 - 04 now checks the OUTCOME, not DISM's success line

Asked for after option 5 ran, succeeded, and freed nothing. `04` printed the GB
delta honestly but never compared DISM's post-analysis with its pre-analysis,
so `The operation completed successfully.` stood as the last word on a run that
reclaimed 0.03 GB and left the same 2 packages reclaimable.

- New `Get-StoreFacts` parses DISM's own verdict - reclaimable-package count and
  the Cleanup Recommended value - out of the text. After the cleanup, `04`
  compares before against after and says one of three things: the packages went
  down, **nothing was actually freed** (naming the unchanged count and pointing
  at a RESTART), or the output could not be read at all so the result is
  **UNKNOWN**. An unparseable read is never reported as success.
- `tests/preflight.ps1` stage 12 lifts `Get-StoreFacts` out with the Parser and
  CALLS it on four synthetic DISM outputs - real, nothing-to-reclaim, wide
  spacing, and unreadable. No DISM run, nothing on the machine touched.
- Gate: **52 ok, exit 0**, unelevated.

**The stage caught a bug in itself before it caught anything else, which is the
point of the rule.** Written through a bash heredoc, Python read the path
`scripts\04-...` as an OCTAL ESCAPE and wrote a literal 0x04 control character
into the filename, so `ParseFile` silently found nothing. Because the stage
fails when it finds no function rather than passing an empty check, it went red
immediately instead of printing green over a test that examined nothing. Build
check scripts with the Write tool, not heredocs - this is the second time this
exact shell behaviour has produced a false green in this repo.

Also worth recording: **Tre reports the installer ran on a SECOND PC and worked
well.** That is the first evidence from any machine but this one. It is the
install path, not the gate, so queue 1 stays open - but the repo is no longer
at literally one data point.

## 2026-09-02 - option 5 pressed: queue 4 is CLOSED, and DISM contradicted itself

The last unpressed option ran elevated in a time-boxed window. **All six menu
options have now been pressed against the real scripts from an elevated
prompt.** Queue 4 is done.

What option 5 actually did, which is not what "success" suggests:

- DISM BEFORE: component store 14.88 GB, 7.75 GB shared with Windows,
  **2 reclaimable packages, `Component Store Cleanup Recommended : Yes`**.
- `StartComponentCleanup` ran for ~115 s and reported
  `The operation completed successfully.`
- DISM AFTER: component store **still 14.88 GB**, **still 2 reclaimable
  packages**, **still `Cleanup Recommended : Yes`**. C: free went
  141.12 -> 141.15 GB, i.e. 0.03 GB, which is noise on a 141 GB volume.
- Exit 0, 0 revert files before and after, tree clean.

So the operation succeeded and changed nothing. The likely cause is that those
two packages cannot be removed without a restart, or at all without
`/ResetBase` - which the menu deliberately cannot pass. Not investigated
further; a reboot then a re-run would settle it.

**Follow-up worth doing (not done):** `04` prints the GB reclaimed honestly,
but it does not notice that DISM's own post-analysis is IDENTICAL to the
pre-analysis. It should compare the two and say "DISM still reports 2
reclaimable packages - the cleanup freed nothing; a restart may be required"
rather than leaving `The operation completed successfully.` as the last word.
This is the same family as the no-op gap already fixed for 01/02/04: a script
that reports the ACTION rather than the OUTCOME. Here the outcome check exists
(the GB delta) but is not compared against DISM's own verdict.

## 2026-09-02 - option 5's warning described a flag the menu cannot pass

The menu told users option 5 was `NOT reversible`. It is not, as written.

- Row 5 passes `args = @{}`, so `-ResetBase` is never set, and DISM's
  `/ResetBase` line in `04` is unreachable from ANY menu option. What the
  button actually runs is plain `StartComponentCleanup` - the same cleanup
  Windows schedules for itself, after which recent updates remain
  uninstallable. `04` also asks DISM whether a cleanup is recommended and
  skips when it is not.
- So the old label overstated the consequence of the button by describing a
  mode the button cannot reach. Corrected to say what it runs. Option 6's
  `NOT reversible` is left alone - uninstalling a product really is.
- Gate after the edit: **48 ok, exit 0**, unelevated.

Lesson worth keeping: **a warning that overstates is still a wrong warning.**
An exaggerated one teaches users to discount the accurate ones next to it, and
here it sat one line above a genuinely irreversible option.

Option 5 is STILL unpressed. Milder than advertised is not the same as
harmless, and it remains Tre's call.

## 2026-09-01 - the menu run ELEVATED at last (queue 4, the safe options)

Tre cleared the UAC prompt, so the half of queue 4 that no automated session
could reach is now measured rather than assumed. Options 2, 3, 4, R and 1 were
pressed with `-Yes` against the real scripts from an ELEVATED prompt
(`ELEVATED=True` recorded in the run log before anything ran):

- **3 (network tune): `already at target - nothing to change`**, exit 0,
  `11 NIC properties checked`, **adapter NOT bounced**. This is the whole point
  of the change committed an hour earlier: before it, this option spent ~5 s
  offline to change nothing.
- **4 (power tune): `already at target - nothing to change`**, exit 0, active
  plan read as `Khorvie's PowerPlan`, minimum processor state already 0%.
- **2 (antivirus status)**: real reading - Tamper Protection ON, signatures
  0 days old, `REAL-TIME PROTECTION: ON`.
- **R**: `No revert files yet`. **1 (storage report)**: full report, 18 Steam
  titles / 550.1 GB, exit 0.
- **Every option exited 0, and revert files were 0 before and 0 after.** The
  working tree was clean afterwards. Nothing on this machine was changed by a
  run whose entire purpose was to change things - because there was nothing to
  change, and now the tool says so.

**6 was then pressed elevated too** and refused exactly as designed:
`06-remove-third-party-av.ps1 failed: Pass -Name or -ProductCode.` The menu
passes no arguments, so the script lists the registered AV products and stops
before touching anything - exit 0, still 0 revert files, nothing uninstalled.

Still not pressed: **5 (component store cleanup)**, held back deliberately - it
is the irreversible one and takes several uninterruptible minutes, so it wants
an explicit yes rather than a session's judgement.

One wrinkle it exposed, the same class as queue 6's follow-up: the menu printed
`This will change: UNINSTALLS a product you name` and then nothing was
uninstalled, because the script refuses without a name. The refusal message is
clear, so a user is not misled for long - but it is another case of the MENU
promising what only the SCRIPT can actually determine. That is the `-Preview`
follow-up already noted below.

Machine note, CORRECTED the same day. Option 2 shows a Surfshark registration
in Security Center beside Windows Defender, and this desk first read that as
"Surfshark is still installed". It is not. Checked directly:
`C:\Program Files\Surfshark` **does not exist**, there is no uninstall entry in
any of the three Uninstall hives, no service, and no process. What survives is
**14 orphaned Security Center provider keys** under
`HKLM:\SOFTWARE\Microsoft\Security Center\Provider\Av`, every one pointing at a
`wsc_agent.exe` that is gone. Defender reads `AMRunningMode Normal`,
`RealTimeProtectionEnabled True`.

The correction matters for the tool: **`06` cannot help here.** It clears a
registration by uninstalling the product that owns it, and there is no product
left to uninstall - it would correctly print `No installed product matching
'Surfshark'` and stop. Dead WSC registrations are a different problem than the
one this repo solves, and the repo should not pretend otherwise. Deleting those
keys is registry surgery on Security Center, outside the scope 01's header
claims ("touches no firewall, antivirus, service or policy setting"), so it is
not being folded into a script on a hunch.

Worth keeping as a lesson: **a Security Center registration is not evidence the
product is installed.** The README already says a stale entry "may linger until
reboot"; this machine shows they can linger indefinitely, and in bulk.

## 2026-09-01 - already at target means nothing is changed (queue 6 closed)

The gap measured yesterday is closed: on a tuned machine the scripts now say
`already at target - nothing to change` and stop, instead of performing a no-op
and, for option 3, a pointless ~5 s NIC bounce.

- **01** now reads every targeted value first through a PURE
  `Get-PendingNetworkChanges` (compares a snapshot to the targets, touches
  nothing). Zero differences -> message, exit 0, **no revert file, no writes, no
  bounce**. Otherwise it prints a `WILL CHANGE` table and applies **only** the
  settings that differ; the adapter is bounced only if a Tier B NIC property
  actually changed. A property the NIC lacks is not a change; an unreadable
  value IS one - "could not read it" never becomes "already correct".
- **04** reads DISM's own `Component Store Cleanup Recommended` line before
  spending several uninterruptible minutes reclaiming nothing. `-Force`
  overrides. A missing or unparseable line still runs the cleanup.
- **02** already had this; only the wording was normalised. **03** and **05**
  (the menu's read-only options) have nothing to change. **06** already reports
  `No installed product matching` and msiexec 1605 `Product was already absent`.
  No change made to either - said here rather than silently skipped.
- **Gate: 48 ok, exit 0, unelevated.** Stage 10 lifts the pure function out of
  01 with the Parser and CALLS it with synthetic states (the script throws on
  its admin check at line 1, so it cannot be dot-sourced); stage 11 asserts each
  changing script carries the message, and fails at a count of zero.
- **Proven it can fail, three ways:** renaming the function ->
  `stage 10 checked nothing`; dropping the Int32 masking -> the already-tuned
  case goes red; removing 02's message -> stage 11 goes red. All exit 1.
- **Pressed on real hardware.** A read-only copy of 01 (admin gate bypassed,
  hard `exit` before the first write) run against this machine: `already at
  target - nothing to change`, `11 NIC properties checked`, exit 0, revert files
  0 before and 0 after. The elevated write path is still queue 4's remainder.

Two PowerShell traps worth keeping. **`return ,$array` is not the way to return
a list here** - it hands the caller ONE object that happens to be an array, so
`@(...)` around the call is a 1-element array forever and `.Count -eq 0` can
never be true. The gate caught it; 01 would otherwise have never once said
"nothing to change". And **a DWORD of `0xFFFFFFFF` comes back from
`Get-ItemProperty` as Int32 `-1`**; casting that to `[uint32]` THROWS, on
precisely the already-tuned machine the feature exists for. Mask with
`[int64]$v -band 0xFFFFFFFFL` first.

Follow-up, not built: the MENU still prints its static `changes:` line and asks
y/N before the script gets to say "nothing to change". A `-Preview` switch the
menu could call first would close that, but it needs an exit-code protocol, a
stage 9 extension, and elevation to read anything - larger than the ask.

## 2026-09-01 - the menu offers no-op changes on an already-tuned machine

Measured on the reference box, every value the scripts target was ALREADY at
target: min processor state 0%, autotuning normal, RSS/RSC enabled,
NetworkThrottlingIndex disabled, all NIC properties set. Choosing 3 or 4 there
bounces the NIC for ~5s and changes nothing.

That is a product honesty gap, not a bug: a user who picks an option is told
what it WILL change, runs it, and cannot tell "applied" from "was already
correct". The repo's own standard - never show something you cannot stand
behind, an empty state should be honest - says a script should read the
current value first and report `already at target, nothing to change` instead
of performing a no-op and a NIC bounce. Not built: it is new scope Tre has not
asked for, and it touches all six scripts. Queued as item 6 rather than
started.

## 2026-09-01 - published head re-verified end to end from a stranger's side

No code change. `8905097` (the head carrying the splat fix and stage 9) was
checked the way a stranger meets it, not the way we meet it:

- **Clean clone from github.com**, gate run inside it: 36 ok, exit 0.
- **Live install path**, not `-FromZip`: `install.ps1` fetched from
  `raw.githubusercontent` (SHA-256 matches the published copy), run with the
  real zip download. Exit 0, 15 files, 0 `Zone.Identifier` streams, 0 temp
  `windows-tune-*` folders left behind, **0 content differences** against the
  published clone across all 15 files.
- **The installed copy then works**: its own gate is green, `R` exits 0, and
  `2` (`05 -Diagnose`) runs read-only unelevated. Zero revert files created.

Worth keeping, because it nearly shipped a false green: the first run of that
content diff **passed while comparing nothing**. The `-notmatch '\\.git\\'`
filter was mangled to an illegal regex (a Bash heredoc collapses `\\` to `\`
before PowerShell sees it), so `Where-Object` threw once per file, no file
reached the loop, and the script cheerfully printed `content diffs: 0`. It was
rewritten to a `-notlike "*\.git\*"` match, to **refuse to run** if fewer than
10 files survive the filter, and to prove itself by tampering with an installed
`NOTICE.md` and confirming it is detected before restoring it. A check that
passes everything is worth nothing - the same lesson stage 3e and stage 9 were
built on.

## 2026-09-01 - every menu option pressed unelevated; the skip path is proven

Queue 4 asked for a human to press 1-6 answering `n`. The half that needs no
admin is now done, against the REAL scripts, not stand-ins:

- **3, 4, 5 and 6 answering `n`:** each printed its own `changes:` line, then
  `Skipped.`, exit 0. Nothing ran.
- **1 (storage report) and 2 (antivirus status):** both ran to completion
  unelevated and produced real output. **R** printed `No revert files yet -
  nothing has been changed on this machine.` **Q** exits 0.
- **No side effects:** 0 revert files in `scripts\` afterwards, working tree
  clean. The skip path really does skip.

What is still NOT proven and still needs a person at the keyboard: the
ELEVATED run. Self-elevation goes through UAC, which no automated session can
click, so options 3-6 have never been pressed with `y` by a human since the
splat fix. That is the remainder of queue 4.

## 2026-09-01 - stage 9: the menu's argument names are checked against param()

Asked for (resume queue 5): a gate stage that catches a typo in the menu's
`args` hashtable statically, before a user presses the option. Shipped.

- `tests/preflight.ps1` stage 9 parses `windows-tune.ps1` with the PowerShell
  Parser (nothing is dot-sourced or run - the menu has a notice gate), finds
  the `$menu` assignment, and for each row asserts every `args` key is in the
  target script's `ParamBlock.Parameters`. **36 ok, exit 0, unelevated.**
- **Proven it can fail, three ways.** Planting `Diagnos = $true` on row 2 and
  `Floo = 50` on row 4 in a scratch copy: two FAILs naming the bad key AND the
  declared parameters (`declared: Diagnose, Repair, AddDevExclusions`),
  exit 1 - and no other stage noticed either typo, which is the whole point.
  Renaming `$menu` so the table is not found: `menu table not found in
  windows-tune.ps1 - stage 9 checked nothing`, exit 1. An empty scan cannot
  pass green.
- AST shape verified by RUNNING the parser, not by reading docs:
  `$assign.Right` is a `CommandExpressionAst` wrapping `[ordered]@{...}`, the
  table is the `HashtableAst` inside it, each row is
  `$pair.Item2.PipelineElements[0].Expression`. Two of three free-executor
  drafts got that nesting wrong; the first would have FALSE-GREENED (cast the
  PipelineAst as a HashtableAst -> null -> every row "takes no arguments").
- PowerShell trap worth keeping: `"menu $key: ..."` is a **parse error** -
  a colon after a variable name. `${key}` is the form. It would have taken the
  whole gate down, not just the stage.

Lesson worth keeping: **a static gate that finds nothing must fail, not pass.**
Every "assert all X" stage needs a counter and a Fail when the count is zero,
or a rename upstream silently turns it into a no-op that still prints green.

## 2026-09-01 - the menu never ran options 2 or 3; 05 -Diagnose needs no admin

Asked for (resume queue 3): a `-Diagnose` path in 05 that works unelevated so
the menu's read-only list can include it. Shipped, and it found a worse bug on
the way:

- **Menu options 2 and 3 had never worked.** `& $scriptPath @($item.args)` is
  an array expression, not a splat: the whole list landed as ONE positional
  `Object[]` and the script refused it before running. Options with an empty
  list happened to work, and the gate pressed only R and Q. An array splat is
  not the fix either - `'-Diagnose'` binds as a positional string, not the
  switch. The table now holds hashtables and the menu splats them by name.
- `05 -Diagnose` only reads, so the admin check is now `-Repair`-only (still
  thrown up front). Pressed from a normal prompt: `-Diagnose` reports fully,
  exit 0; `-Repair` refuses, exit 1, before touching anything. The menu,
  NOTICE and README now say 1, 2 and R work unelevated.
- 05 prints `REAL-TIME PROTECTION: UNKNOWN` when `Get-MpComputerStatus`
  returns nothing, instead of UNPROTECTED. No reading is not a reading.
- Gate: stand-in scripts in the scratch copy press the menu wiring for both
  argument shapes (`-Choice 1` -> `ARGS=0`, `-Choice 3 -Yes` -> `BOUNCE=True`),
  and stage 8 runs the real `-Choice 2` unelevated and says whether the gate
  itself was elevated. It is red on the splat bug, red on the array half-fix,
  and red on its own first regex (`elevated PowerShell` matched NOTICE.md,
  which the menu prints first) - all three seen this session. 30/30 green,
  exit 0, unelevated Windows PowerShell 5.1.

Lesson worth keeping: **a menu whose options are never pressed is a list of
labels.** The gate must call every option's wiring, with stand-ins where the
real script is slow or destructive.

## 2026-09-01 - gate verified against the published repo (d91c0c6, no code change)

Asked for: prove `tests/preflight.ps1` passes on a CLEAN CLONE of origin/main,
not the working tree, because strangers run what is published. Done, no code
changed:

- Fresh `git clone` of github.com/treforged/windows-tune into a temp folder,
  gate run there with Windows PowerShell 5.1: **27/27 ok, exit 0** at
  `d91c0c6` (the published head) and at `a81f62c`.
- `dcb722e` (SECURITY.md) was **red** when it went out - the pipe-to-iex grep
  hit the two Markdown files that describe the pattern - and `d91c0c6` fixed
  the grep to skip `.md` 25 seconds later. Nothing red is on origin/main now.
- The stranger path the gate cannot cover was walked by hand, exactly as the
  README says: `Invoke-WebRequest` of `install.ps1` from raw.githubusercontent
  (SHA-256 matches the clone's copy), run it with the LIVE zip download into a
  temp folder: exit 0, 15 files, 0 `Zone.Identifier` streams, 0 content
  differences against the clone, temp `windows-tune-*` folders 0 before / 0
  after, and the gate passes when run from inside the installed tree.
- The old "06 has no admin check" gap was stale: `06-remove-third-party-av.ps1`
  lines 57-59 carry the same `IsInRole(Administrator)` throw as 01/02/04/05,
  confirmed on origin/main with `git grep`. Removed from the gaps below.

- Follow-up the same session (`741e5b8`): `d91c0c6` had widened the pipe-to-iex
  gate to skip ALL Markdown, which is exactly where install instructions live.
  Back to an explicit allowlist (NOTICE, README, SECURITY, handoff); any new
  doc is scanned by default. Proven: a planted `INSTALL.md` fails the gate
  (exit 1, names the line), so does `docs/setup.md`, green once removed;
  fresh clone at `741e5b8` is 27/27 green.

Still only one machine has run any of this. A second box is the real next test.

## 2026-09-02 - installer, menu, notice (a81f62c)

Asked for: an easy install for other people's PCs plus a risk and privacy
notice. Shipped: `NOTICE.md`, `windows-tune.ps1` + `Run-WindowsTune.cmd`
(notice gate, I ACCEPT, self-elevation, y/N before every change, revert
list), `install.ps1` (zip download or `-FromZip`, unblocks, runs nothing),
README Install section, `tests/preflight.ps1` (all green - it presses the
gate and runs the installer offline into a temp folder).

Decision worth keeping: **no `irm <url> | iex` one-liner, ever.** It is the
ClickFix delivery pattern and Windows Defender flags the string itself
(Trojan:Win32/ClickFix.PM!MTB, severity 5) - it fired on the machine that
drafted this while the string was only inside a prompt. Download, read, run
is the documented path; NOTICE.md and README.md say why.

Known gaps, in order of what a user would hit:

- Only tested on the reference machine (Windows 11 Pro, desktop). No
  Windows 10 / Home / laptop / ARM run yet.
- `tests/preflight.ps1` cannot test elevation (UAC). The live download is
  not in the gate either, but it was walked by hand on 2026-09-01 (above).

## Open with Tre as of 2026-09-01 20:40 (two offers, neither answered)

Both were put to him in chat and neither has a yes or a no yet. They are
recorded here because the session that offered them is being closed as a
duplicate, and an unanswered offer that lives only in a terminal is lost.

1. **Menu option 5, the component-store cleanup.** The only menu option never
   pressed. Deliberately NOT run: it deletes the superseded component versions
   that are the rollback data for updates already installed, so afterwards those
   updates can no longer be uninstalled. Nothing in use is removed and Windows
   runs the same cleanup itself on a schedule, but it is a one-way door and
   wants his explicit yes, not a session's judgement to close a queue. `04` now
   asks DISM whether a cleanup is even recommended first, so on this box it may
   simply report nothing to reclaim.
2. **The 14 orphaned Surfshark WSC keys** (see the correction above). Offered:
   export them to a `.reg` first so it is reversible, then delete. Two caveats
   given with the offer - it is registry surgery on Security Center, outside
   what any script in this repo does, and the keys may be ACL'd to
   TrustedInstaller, in which case the answer is to say so rather than start
   taking ownership of system keys. A reboot sometimes clears them for free.

Also told him, and worth repeating to whoever picks this up: what he still sees
"running in chrome" is the Surfshark browser EXTENSION. It is independent of
the uninstalled Windows app and is removed from Chrome's extensions page, not
by anything in this repo.

## Resume queue

**STATE AT CLOSE, 2026-09-03. THE QUEUE IS EMPTY. This desk retired with
everything green and pushed, so a successor should NOT go looking for work here
- read this section, confirm nothing below has reopened, and say so.**

- `tests\preflight.ps1`: **83 ok, exit 0**, unelevated. Tree clean, `origin/main`
  at 0/0.
- Items 1 to 6 below are all closed. Nothing is open.
- **Nothing here needs Tre's hands.** The one thing that does is the component
  store, and he has already answered it: do nothing now, in-place repair upgrade
  when he wants it fixed. Do not re-run RestoreHealth - it cleared the flag and
  MOVED the fault rather than fixing it. `tests/sandbox-run.ps1` stays unprovable
  end to end until the store is fixed and the machine rebooted; its mapping rules
  ARE gated meanwhile, proven red three ways.
- **net-tune is a git repo as of 2026-09-03 and has a remote now.** It was not a
  repo at all before that date. See the merge section below for what stays
  private and why.
- **`forged-agents` was built from this desk on 2026-09-03** and lives at
  `Desktop/TRE-Forged/forged-agents`, pushed PRIVATE to
  `treforged/forged-agents`. **PUBLIC IS A SEPARATE DECISION AND IT HAS NOT BEEN
  MADE - do not push it public.** Run `python tests/check_public_safe.py
  --self-test` and then `--denylist denylist.txt` before any push; the deny list
  is deliberately not committed, so a fresh clone has to rebuild it.


**For the Desktop folder migration (checked 2026-09-02, so it is not
rediscovered): this desk is SAFE TO MOVE, but NOT safe to RENAME.**

- The repo hard-codes no absolute paths, and **`tests/preflight.ps1` stage 14
  now enforces it** rather than leaving it to a grep somebody remembers to run.
  Every path is derived at runtime from `$PSScriptRoot` / `Split-Path -Parent`.
  (The original claim here was wrong: `install.ps1`'s help example carried
  `C:\tools\windows-tune` until 2026-09-02.)
- **No scheduled task references windows-tune** (`schtasks /query /fo csv /v`
  filtered: 0 hits). Nothing to repoint there.
- Only three files outside the repo mention it, and all three are PROSE, not
  paths: a `--reason` example in `~/.claude/bin/automode_window.py:8`, a comment
  in `dispatch.py:140`, and `FREE-LLM-EXECUTORS.md`. None break on a move.
- **The one real hazard is a RENAME.** `claudecontext/execs.json` keys this desk
  by the folder NAME (`"windows-tune": {"name": "Gus", ...}`) with no path in
  it, and the SessionStart hook resolves the desk by the deepest folder segment
  of the cwd. Move the folder anywhere and Gus still resolves; rename it and the
  desk silently falls through to Sam. If the folder name changes, change the
  `execs.json` key and the `Desktop/CLAUDE.md` roster row in the same commit.


1. [-] Run `tests\preflight.ps1` on a second machine. **DROPPED 2026-09-02**
   at Tre's call - he is not returning to that PC. He does report the
   INSTALLER ran well there, which is the only evidence from another box.
   Replaced by testing the second-machine CLASS from this one: stage 13 now
   covers the locale fragility that was the largest real difference between
   machines, and it found two genuine bugs. Windows Sandbox is the higher-
   fidelity option if it is ever wanted - supported here, not installed,
   needs elevation and a reboot.
2. [x] Admin check in `06-remove-third-party-av.ps1` - already present at
   lines 57-59, same shape as 02. No change needed (2026-09-01).
3. [x] `-Diagnose` in 05 works unelevated and the menu lists it as read-only
   (2026-09-01, see the top section - it also exposed the menu splat bug).
4. [x] Run the menu end to end by hand once, ELEVATED. **CLOSED 2026-09-02 -
   all six options plus R have now been pressed elevated against the real
   scripts.** Unelevated pass: 2026-09-01. Elevated: 1, 2, 3, 4, 6 and R on
   2026-09-01 (3 and 4 both `already at target`, 6 refused correctly with
   `Pass -Name or -ProductCode.`); option 5 on 2026-09-02 with Tre's explicit
   yes, in a time-boxed auto-mode window - exit 0, 0 revert files before and
   after, and it reclaimed nothing (see the top section: DISM still reports
   the same 2 packages afterwards).
6. [x] Make each script read the current value BEFORE offering to change it,
   and say `already at target - nothing to change` instead of performing a
   no-op. Shipped 2026-09-01 - see the top section. 01 rewritten around a pure
   `Get-PendingNetworkChanges`, 04 asks DISM first, 02 already did it, 03 and 05
   are read-only, 06 already reports "No installed product matching". Gate
   stages 10 and 11, 48 ok exit 0, proven red three ways.
5. [x] Gate stage: every key in a menu row's `args` hashtable is asserted to
   be a declared parameter of that row's script, by the Parser, nothing run.
   Shipped 2026-09-01 as preflight stage 9 - 36 ok exit 0 unelevated, and
   proven red three ways (two planted typos, and a renamed table). See the
   top section.

## The net-tune merge: history stayed private, three tests came over (2026-09-03)

Tre asked for net-tune to be merged into windows-tune so people download and run
both in one go. Two findings changed the shape of that job, and both are worth
not re-deriving.

**The merge was already about 90 percent done.** Scripts 01 to 06 here ARE
net-tune generalized. Each pair was checked, not assumed: 01 covers net-tune.ps1,
02 covers perf-tune.ps1, 04 covers store-cleanup.ps1, 05 covers
restore-defender/defender-force/ensure-protected, and 06 is the vendor-neutral
form of the two Surfshark scripts. The design goal was already met too - the menu
is per-task, so nobody is forced into the network half to get the Windows half.

**DELETING AFTER MERGING DOES NOT UNPUBLISH.** net-tune's first commit
(`191b5ce`) carries a full drive inventory with the username in it, a captured
security posture of one machine, and generated revert files holding that
machine's LAN DNS. A subtree merge would have put all of it into this PUBLIC repo
permanently, even with a later commit deleting the files. So the history stayed
in the private net-tune repo - which is where an internal handoff belongs - and
the three test files came over as a fresh commit citing `191b5ce` and `af3e319`.
That citation is the only surviving link between this repo and that record.

**What came over:** `tests/revert-lib.ps1`, `tests/revert-drift.ps1` and
`tests/revert-credibility.ps1`. They answer a question preflight could not:
would running a revert file put back what it captured? Neither ever runs one.
The port rebound them to `scripts\`, keyed NIC targets on the property
DisplayName alone because 01 resolves its adapter at runtime, and taught the
parser this repo's `@{ Name = ...; Value = ... }` table shape.

**What was deliberately left behind, and must stay behind:** storage.txt,
test-05.out, excl-after.txt, the three generated `*-revert.ps1` captures,
test-05.ps1, and net-tune's own handoff.md. The `evals/*.txt` moved to
`~/.claude/ollama/evals/`.

**Preflight is 83 ok, exit 0.** Stage 18 hands the two new checks four planted
fixtures and asserts all eight verdicts, four of them RED - a no-op revert, an
unreadable setting, and an empty folder for each script. The fixtures are parsed
and never executed. Note the limit: no revert file exists in a clean checkout, so
the fixtures prove the logic and the real-machine path is first exercised when
somebody actually runs 01 or 02.

**Free-tier note.** ollama qwen3:14b drafted the fixture stage and got four of
eight expectations backwards - it thought the drift check should fail on a no-op
revert. Scored in `~/.claude/ollama/playbook.md`: this tier drafts harness SHAPE
acceptably and assert TABLES unacceptably.


## 2026-10-04 - head-parallax lab (ask from Sam, Tre's reel)

- `labs/head-parallax/head_parallax.py`: webcam head tracking + off-axis box.
  Self-test 4 checks green, proven red by flipping the projection sign. Render
  of two eye positions differs by 139,209 px. Not in the menu.
- Live camera NOT proven: Logi C270 is unplugged ("Unknown"). Next step when it
  is plugged in: `--windowed --max-seconds 8`, read `faces=` > 0.
- Wallpaper-behind-icons (Lively / Wallpaper Engine) not started; needs the full
  third-party review first.
- 0973f48b Windhawk popup: DONE 17:42. ModTasksDialogDelay 2000 -> 30000 and
  windhawk.exe added to translucent-windows Exclude (Desktop\Fix-WindhawkPopup.ps1,
  read back). Undo: reg import Desktop\windhawk-backup-20261004-174208.reg.
- 18:45 live run on the C270: frames=116, fps=15.1, camera released, faces=0.
  One test frame read mean brightness 10.9/255: the room was dark and the camera
  showed a wall and a fan, with nobody in view. I added equalizeHist before
  detection. The face path still needs one run with Tre in front of the camera,
  in some light.
- 18:50 wallpaper-behind-icons: our own ctypes WorkerW host FAILED on build
  26200 (3 placements, magenta test, 0 visible pixels; details in the lab README).
  The code is parked outside the repo (scratchpad/parked). Next try: Wallpaper
  Engine "application" wallpaper. WE is installed (G:\SteamLibrary) and set to
  autostart, but it was not running.
- 19:00 a plain tkinter (GDI) magenta window parented into WorkerW ALSO showed
  0 visible pixels, so OpenCV is not the cause: the WorkerW layer is not visible
  on this machine (build 26200, Windhawk active). A Wallpaper Engine application
  wallpaper needs an .exe and uses the same reparent method, so it is not a sure
  fix. The slice STOPPED here. Restart it only with research into the 26200
  desktop layer, or test with Windhawk's explorer mods off (Tre's call).
- 19:07 Windhawk probe (Sam approved, Tre pressed UAC): magenta 0/20 with the
  mods on AND 0/20 with translucent-windows + file-explorer-styler unloaded
  from explorer (module list empty). Sampler positive control 20/20. Both mods
  restored and read back (Disabled=0, DLLs loaded again). VERDICT: Windhawk is
  not the cause. The WorkerW layer is hidden by build 26200 or another
  component. Backup: Desktop\windhawk-backup-20261004-190653.reg. Probe kit:
  Desktop\WindhawkProbe. head-parallax stays a fullscreen window.
- 19:10 Tre: "the first time it almost cause my pc to crash". The likely
  cause is the WorkerW tests themselves: each one put a full-screen window from
  another process inside Explorer's desktop window, so a stalled test window
  can freeze the desktop. RULE FOR THIS DESK: no more reparenting tests on
  Tre's live desktop. None are running now (no probe processes, explorer
  Responding=True).
- 19:28 face tracking PROVEN with Tre in view: 138/143 frames had a face, 14.9 fps. Ask 357987ae closed.
- 19:55 Edge uninstall (ask a83ae35f): Tre pressed UAC, and Edge's setup.exe
  --force-uninstall exited 93 (refused, US region). Nothing changed, WebView2
  intact. Script: Desktop\Uninstall-Edge.ps1. Profile snapshot:
  Desktop\Edge-profile-backup-20261004. The remaining supported route is a
  temporary EEA region switch, which waits on Tre's yes.
- 20:27 Edge STAYS (Tre). Made quiet instead: StartupBoostEnabled=0 and
  BackgroundModeEnabled=0 policies, read back PASS. 0 msedge processes. Ask
  a83ae35f closed. EdgeUpdate was left alone because it patches WebView2.
- (resolved) PAUSED ON 5h CAP at 17:45. FIRST ON RESUME: send Sam the report (the
  SendMessage was blocked by the cap, so Sam has NOT heard): 357987ae blocked on
  the C270 being unplugged, 0973f48b done with the evidence above. Then start
  ask 3f7f7059 (another reel, owner Gus).

## 2026-10-07 01:00 - parked at the 5h cap, one ask open

- Open: ask `af5686f3` - port the 3 Stripe/ElevenLabs patterns and 2 tests from
  `~/.claude/bin/secret-scan/` into `scripts/secret-scan.mjs` (here and net-tune),
  run `node --test`, prove red, commit. NOT started. First up next session.
- Parked because the 5h window read 97% of the 95% cap (resets 01:40 EDT).
