import std/[tables, os, strformat]
import models, utils

proc executeTask*(b: Bake, taskName: string) =
    if not b.tasks.hasKey(taskName):
        raise newException(KeyError, "Unknown task: " & taskName)

    if not needsRebuild(b, taskName):
        echo "Task '{taskName}' is up to date."
        return

    let t = b.tasks[taskName]
    for cmd in t.actions:
        echo fmt"[{taskName}] {cmd}"
        let code = execShellCmd(cmd)
        if code != 0:
            raise newException(OSError, fmt"Command failed with code {code} for task {taskName}")

proc build*(b: Bake, target: string) =
    if b.tasks.len == 0:
        echo "No tasks defined."
        return

    var tgt = target
    if tgt.len == 0:
        if b.defaultTarget.len == 0:
            echo "No default target; specify one."
            return
        tgt = b.defaultTarget

    if not b.tasks.hasKey(tgt):
        raise newException(KeyError, "Unknown target: " & tgt)
    discard topoSort(b)
    let needed = collectDependencies(b, tgt)
    for name in needed:
        executeTask(b, name)