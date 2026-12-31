# The names of cities are looked up in one process, which every test waits for in turn, so a
# test with many lines takes as long as the others beside it let it.
ExUnit.start(timeout: 600_000)
