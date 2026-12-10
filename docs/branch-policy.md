# Branch policy
- main: only explicitly approved results.
- baseline-reconstruction: frozen V0; original RTL remains unavailable.
- baseline-original: reserve for original student source if received and authorized.
- experiment/optimization: single active optimization branch, with versioned RTL, tests, synthesis scripts and results index. Use separate commits for new experimental variants. No rewriting previous experimental results.
- Historical branches experiment/short-cycle, experiment/ecp5-timing, experiment/bram-placement, experiment/prefetch, experiment/single-cycle and experiment/pipelined-fetch are ancestors of the new optimization branch and are no longer active development branches. Their refs may be removed without losing those commits. Keep workflow run URLs in RESEARCH_INDEX.md.
- Retain each historical workflow's original branch trigger; current pipelined-fetch workflow now runs on the optimization branch for relevant RTL or test changes and remains manually dispatchable. New experiments may add dedicated workflows on this branch.
