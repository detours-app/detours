# Prompt Application Quit

## Meta

- Status: Complete
- Branch: main

## Business

### Goal

Remove the unnecessary pause when quitting Detours.

### Proposal

Let connections and Get Info windows close without freezing Detours. Finish quitting as soon as cleanup completes, with a short limit for an unresponsive connection or Finder.

### Behaviors

- Quit and closing the last window save the current session and close Detours.
- Quitting contacts Finder only after Detours has opened a local Get Info window, and closes only the requested windows.
- Repeating Quit does not repeat cleanup.

### Acceptance Criteria

- [x] **A1** Quitting with a connected remote folder completes without the fixed two-second pause.
- [x] **A2** Cleanup can finish while the interface remains responsive, and stalled cleanup cannot hold quitting indefinitely.
- [x] **A3** Quitting without local Get Info windows makes no Finder cleanup request.

### Out of scope

Changes to file operations and the Get Info window layout.

## Technical

### Approach

Move asynchronous shutdown to applicationShouldTerminate in an AppDelegate termination extension. Return terminateLater and reply exactly once when remote and Finder cleanup finish or the existing two-second deadline expires. Keep session saving and event-monitor removal in applicationWillTerminate; remove its semaphore and synchronous Finder call.

Track local Get Info URLs after a successful open. Run Finder cleanup in an asynchronous osascript child only for those URLs. Terminate the cleanup child on cancellation or the quit deadline and log failures. Use internal injected cleanup and reply collaborators for deterministic AppDelegate tests, following the existing collaborator pattern in file-opening tests.

### Approach Validation

The installed app's two recent quits took 2.3 and 3.8 seconds. The current semaphore blocks the main actor, while RemoteConnectionRegistry.disconnectAll releases state through that actor. Apple's [applicationShouldTerminate documentation](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldterminate(_:)) specifies terminateLater and reply(toApplicationShouldTerminate:) for asynchronous cleanup. The existing Finder script executes synchronously on every normal quit.

### Risks

| Risk | Mitigation |
| --- | --- |
| A connection or Finder does not finish | Retain the two-second ceiling without blocking the main actor. |
| Repeated requests reply more than once | Keep one active cleanup and clear the reply before completion. |

### Implementation Plan

- [x] **C1** Replace blocking shutdown in AppDelegate with asynchronous termination, one reply and a bounded deadline.
- [x] **C2** Track successfully requested local Get Info windows and perform targeted, cancellable Finder cleanup outside the main thread.

## Testing

- [x] **T1** (C1, C2) Run ApplicationTerminationTests on Foundry for main-actor completion, repeated Quit, stalled cleanup, Finder request omission, script compilation and real-child cancellation.
- [x] **T2** (C1) Run RemoteConnectionTeardownTests on Foundry to retain connection and watcher cleanup behavior.
- [x] **T3** (C1, C2) Run RealRemoteFileOperationsUITests/testQuitWithRemoteConnectionCompletesWithoutTimeout through the guarded Foundry connection workflow, inspect the launch capture and confirm a native Quit completes under two seconds.

## Build Log

- **C1** Moved asynchronous cleanup to the termination decision, keeping the main actor available and replying once on completion or the two-second deadline; verification follows T1-T3.
- **C2** Recorded successful local Get Info requests and replaced the synchronous close-all Finder script with an asynchronous child targeting only those paths; the deadline kills a stalled child.
- **T1**, **A2**, **A3** Foundry at fd5df4d7 passed all five termination checks in 0.170s after a signed build and warning-free compilation. Main-actor cleanup completed in 0.002s; a real stalled child was stopped at the test deadline.
- **T2** Foundry at fd5df4d7 passed all five remote teardown checks in 0.002s.
- **T1** Foundry at 138f00e6 passed all six termination checks in 0.304s, including compiling the exact Finder script. The first installed check stopped at a test shortcut type mismatch before launching; the native shortcut call is corrected for T3.
- **T3**, **A1** Foundry at 5a9188e8 passed the guarded native Cmd-Q check with a populated, idle devtest listing in 0.317s. Inspected the capture; no loading overlay is present. The earlier 0.291s check covered quitting during refresh. Exact-run sentries and cleanup passed without prompts or runtime warnings.
