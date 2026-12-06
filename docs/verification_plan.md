# Verification plan — asynchronous FIFO

| ID | Scenario | Checker / evidence |
|---|---|---|
| FIFO-01 | Reset to empty | empty flag and pointer reset checks |
| FIFO-02 | Single write / read | queue scoreboard |
| FIFO-03 | Fill to capacity | full asserted; extra write not accepted |
| FIFO-04 | Drain to empty | output ordering; empty asserted |
| FIFO-05 | Pointer wrap | multi-depth write/read sequences |
| FIFO-06 | Concurrent traffic | independent clocks and scoreboard |
| FIFO-07 | Clock ratio sweep | parameterized clock periods in regression |
| FIFO-08 | Reset while active | reset policy and flush model |
| FIFO-09 | Gray transition | onehot0 pointer-change assertion |
| FIFO-10 | Mutation tests | injected comparator/pointer bugs must fail |

The directed test covers reset, fill, drain, pointer wrap, concurrent traffic and queue ordering. Clock-ratio sweeps, randomized reset stress, coverage collection and mutation runs are planned, not claimed results.
