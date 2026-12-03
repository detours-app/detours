# Domain Context

## File management

| Term | Definition | Translations | Aliases to avoid | Appears in |
| --- | --- | --- | --- | --- |
| **Tab** | A browsing workspace with its own destination, navigation history, listing and Undo history. | - | Pane | src/Detours/Panes/PaneTab.swift |
| **Tab destination** | The local folder, iCloud listing or remote host and path belonging to a tab, including a remote destination awaiting connection. | - | Local fallback URL | src/Detours/Panes/PaneTab.swift |
| **Remote connection** | The owned session and browsing resources for one saved host, shared by its panes and active file work. | - | Window connection | src/Detours/Remote/RemoteConnectionRegistry.swift |
| **Accepted operation** | A recorded file mutation whose intent, identity and receipts establish what work was authorized and what completed. | - | Transport request | src/Detours/Operations/RemoteOperationCoordinator.swift |
| **Undo execution** | The asynchronous reverse work started by one native Undo or Redo command, with its own completion result. | - | Queue completion | src/Detours/Operations/OperationUndoManager.swift |

### Relationships

- A **Tab** has one **Tab destination** at a time.
- A remote **Tab destination** identifies one host whose **Remote connection** can serve several tabs.
- An **Undo execution** can reverse several **Accepted operations** in one native command.

### Example dialogue

> Developer - Does moving a tab change its destination?
>
> Domain expert - The tab keeps its destination when its pane changes.
>
> Developer - Does a reconnecting tab have a local destination?
>
> Domain expert - It has a remote destination awaiting its connection.
>
> Developer - Is Undo complete when the native command returns?
>
> Domain expert - Its Undo execution completes when all of the reverse work finishes.
