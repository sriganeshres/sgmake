import std/[os, strutils, tables, times]
import models

proc expandVariables*(s: string, vars: Table[string, string]): string =
    result = ""
    var i = 0
    while i < s.len:
        if i + 1 < s.len and s[i] == '$' and s[i+1] == '(':
            let closeIdx = s.find(')', i + 2)
            if closeIdx == -1:
                result.add s[i .. ^1]
                break
            let key = s[(i + 2) .. (closeIdx - 1)]
            if vars.hasKey(key):
                result.add vars[key]
            i = closeIdx + 1
        else:
            result.add s[i]
            inc i

proc topoSort*(b: Bake): seq[string] =
    var tempMark = initTable[string, bool]()
    var permMark = initTable[string, bool]()
    var result: seq[string]

    proc visit(n: string) =
        if tempMark.getOrDefault(n):
            raise newException(ValueError, "Cycle detected involving task: " & n)
        if not permMark.getOrDefault(n):
            tempMark[n] = true
            for m in b.tasksGraph.getOrDefault(n, @[]):
                if b.tasks.hasKey(m):
                    visit(m)
                tempMark[n] = false
                permMark[n] = true
                result.add n

    for name in b.tasks.keys:
        if not permMark.getOrDefault(name):
            visit(name)
    result

proc needsRebuild*(b: Bake, taskName: string): bool =
    if not b.tasks.hasKey(taskName):
        raise newException(KeyError, "Unknown task: " & taskName)

    let t = b.tasks[taskName]
    let target = t.name

    if not fileExists(target):
        return true

    let targetTime = getLastModificationTime(target).toUnix()

    for dep in t.requires:
        if fileExists(dep):
            let depTime = getLastModificationTime(dep).toUnix()
            if depTime < targetTime:
                return true
        elif b.tasks.hasKey(dep):
            if needsRebuild(b, dep):
                return true
        else:
            return true

    false


proc collectDependencies*(b: Bake, target: string): seq[string] =
    var visited = initTable[string, bool]()
    var order: seq[string]

    proc dfs(name: string) =
        if visited.getOrDefault(name):
            return
        visited[name] = true
        for dep in b.tasksGraph.getOrDefault(name, @[]):
            if b.tasks.hasKey(dep):
                dfs(dep)
        order.add name
    dfs(target)
    result = order