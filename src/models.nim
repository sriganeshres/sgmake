import std/[strformat, tables]

type 
    Task* = object
        requires* : seq[string]
        actions*  : seq[string]
        name*     : string
    Bake* = ref object
        tasksGraph*   : Table[string, seq[string]]
        tasks*        : Table[string, Task]
        variables*    : Table[string, string]
        defaultTarget*: string

proc `$`*(this: Task): string = 
  return fmt("Task {this.name} Requirements: {this.requires} , actions {this.actions}")

proc newBake*(): Bake =
  Bake(
    tasksGraph: initTable[string, seq[string]](),
    tasks: initTable[string, Task](),
    variables: initTable[string, string](),
    defaultTarget: ""
  )