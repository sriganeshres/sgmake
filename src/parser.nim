import std/[strutils, tables, os]
import models, utils

proc loadMakeFile*(b: Bake, filename: string) =
    if not fileExists(filename):
        raise newException(IOError, "Makefile not found: " & filename)

    let lines = readFile(filename).splitLines()

    var currentTask: Task
    var inRule: bool = false

    proc flushCurrent() = 
        if inRule:
            b.tasks[currentTask.name] = currentTask
            b.tasksGraph[currentTask.name] = currentTask.requires
            if b.defaultTarget.len == 0:
                b.defaultTarget = currentTask.name
            inRule = false

    for rawLine in lines:
        let line  = rawLine.strip(leading=false, trailing=true)

        if line.len == 0 or line.startsWith("#"):
            continue

        if rawLine.len > 0 and (rawLine[0] == ' ' or rawLine[0] == '\t'):
            if not inRule:
                raise newException(ValueError, "Action line found outside of a task definition: " & line)
            let cmd = expandVariables(line.strip(), b.variables)
            currentTask.actions.add cmd
            continue
        flushCurrent()

        let eqIdx = line.find('=')
        let colonIdx = line.find(':')

        if eqIdx != -1 and (colonIdx == -1 or eqIdx < colonIdx):
            let varName = line[0 ..< eqIdx].strip()
            let varValue = line[(eqIdx + 1) .. ^1].strip()
            let value = expandVariables(varValue, b.variables)
            b.variables[varName] = value
            continue
        let parts = line.split(':')
        if parts.len == 0:
            continue
        let name = expandVariables(parts[0].strip(), b.variables)
        var deps: seq[string] = @[]
        if parts.len == 2:
            for dep in parts[1].splitWhitespace():
                deps.add expandVariables(dep, b.variables)
        currentTask = Task(
            name: name,
            requires: deps,
            actions: @[]
        )
        inRule = true

    flushCurrent()
    if b.defaultTarget.len == 0 and b.tasks.len > 0:
        for k in b.tasks.keys:
            b.defaultTarget = k
            break

