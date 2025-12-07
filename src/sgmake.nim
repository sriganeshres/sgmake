import std/os
import models, parser, executor

when isMainModule:
    let makefile = "sgmakefile"

    var target = ""
    if paramCount() >= 1:
        target = paramStr(1)

    var b = newBake()

    try:
        loadMakefile(b, makefile)
    except IOError as e:
        stderr.writeLine("Error: ", e.msg)
        quit(1)
    except ValueError as e:
        stderr.writeLine("Parse error: ", e.msg)
        quit(1)

    try:
        build(b, target)
    except ValueError as e:
        stderr.writeLine("Build error: ", e.msg)
        quit(1)
    except KeyError as e:
        stderr.writeLine("Build error: ", e.msg)
        quit(1)
    except OSError as e:
        stderr.writeLine("Command error: ", e.msg)
        quit(1)